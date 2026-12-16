#include "background_worker.h"

#include <condition_variable>
#include <deque>
#include <memory>
#include <mutex>
#include <utility>

#include "logging.h"

namespace vpn_plugin {

namespace {

// Address used to identify this plugin DLL when the thread pool pins it as the
// callback module.
const wchar_t kModuleAnchor[] = L"";

} // namespace

// State shared with the thread-pool callbacks. They hold a shared reference so
// they can finish after the worker is destroyed by ShutdownNow().
struct BackgroundWorker::State {
    std::mutex mutex;
    std::condition_variable cv;
    std::deque<std::function<void()>> queue;
    unsigned int max_concurrency = 1;
    unsigned int active = 0;
    bool stopping = false;
};

// Per-callback context, owned and freed by the callback before it runs tasks.
struct BackgroundWorker::WorkContext {
    std::shared_ptr<State> state;
};

BackgroundWorker::BackgroundWorker(unsigned int max_concurrency)
    : m_state(std::make_shared<State>()) {
    m_state->max_concurrency = max_concurrency > 0 ? max_concurrency : 1;

    m_pool = CreateThreadpool(nullptr);
    if (m_pool == nullptr) {
        LogError("Failed to create the background worker thread pool (error: %lu)",
                 GetLastError());
        return;
    }

    SetThreadpoolThreadMaximum(m_pool, m_state->max_concurrency);
    if (!SetThreadpoolThreadMinimum(m_pool, 1)) {
        LogError(
                "Failed to configure the background worker thread pool "
                "(error: %lu)",
                GetLastError());
    }

    InitializeThreadpoolEnvironment(&m_callback_env);
    SetThreadpoolCallbackPool(&m_callback_env, m_pool);
    // Callbacks may block, so tell the pool they may not return quickly; it
    // uses that to decide when to create additional threads.
    SetThreadpoolCallbackRunsLong(&m_callback_env);

    // Keep this DLL loaded while callbacks are outstanding, so work that
    // outlives the worker cannot call into an unloaded module.
    HMODULE module = nullptr;
    if (GetModuleHandleExW(
                GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS,
                kModuleAnchor, &module)) {
        SetThreadpoolCallbackLibrary(&m_callback_env, module);
    } else {
        LogError(
                "Failed to pin the background worker callback module "
                "(error: %lu)",
                GetLastError());
    }

    m_callback_env_initialized = true;
}

BackgroundWorker::~BackgroundWorker() {
    // Do not wait for running callbacks: tasks may be arbitrarily long and
    // must not delay teardown. Callers that need the running task to finish
    // call ShutdownAndWait().
    ShutdownNow();
}

void BackgroundWorker::ReleasePoolLocked() {
    if (m_callback_env_initialized) {
        DestroyThreadpoolEnvironment(&m_callback_env);
        m_callback_env_initialized = false;
    }
    if (m_pool != nullptr) {
        CloseThreadpool(m_pool);
        m_pool = nullptr;
    }
}

bool BackgroundWorker::Post(std::function<void()> task) {
    std::lock_guard<std::mutex> lock(m_state->mutex);
    if (m_state->stopping || m_pool == nullptr) {
        return false;
    }

    if (m_state->active >= m_state->max_concurrency) {
        m_state->queue.push_back(std::move(task));
        return true;
    }

    // Reserve the slot and create the work item before publishing the task: a
    // failure then rejects the task instead of leaving it queued without a
    // worker.
    auto context = std::make_unique<WorkContext>();
    context->state = m_state;

    m_state->queue.push_back(std::move(task));
    PTP_WORK work = CreateThreadpoolWork(
            &BackgroundWorker::OnWork, context.get(), &m_callback_env);
    if (work == nullptr) {
        m_state->queue.pop_back();
        LogError("Failed to create a background worker task (error: %lu)",
                 GetLastError());
        return false;
    }

    m_state->active++;
    context.release(); // Ownership transfers to the work callback.
    SubmitThreadpoolWork(work);
    return true;
}

void BackgroundWorker::ShutdownAndWait(std::function<void()> finalizer) {
    {
        // Always wait, even if a shutdown already started: |finalizer| must
        // never observe a running task. ReleasePoolLocked() is idempotent.
        std::unique_lock<std::mutex> lock(m_state->mutex);
        m_state->stopping = true;
        m_state->queue.clear();
        m_state->cv.wait(lock, [this]() { return m_state->active == 0; });
        ReleasePoolLocked();
    }

    if (finalizer) {
        finalizer();
    }
}

void BackgroundWorker::ShutdownNow() {
    std::lock_guard<std::mutex> lock(m_state->mutex);
    if (m_state->stopping) {
        return;
    }

    m_state->stopping = true;
    m_state->queue.clear();
    ReleasePoolLocked();
}

void CALLBACK BackgroundWorker::OnWork(
        PTP_CALLBACK_INSTANCE /*instance*/,
        void* context,
        PTP_WORK work) {
    std::shared_ptr<State> state;
    {
        std::unique_ptr<WorkContext> work_context(
                static_cast<WorkContext*>(context));
        state = work_context->state;
    }

    for (;;) {
        std::function<void()> task;
        {
            std::unique_lock<std::mutex> lock(state->mutex);
            if (state->stopping || state->queue.empty()) {
                // Release the slot under the same lock that checked the queue,
                // so a concurrent Post() cannot leave a task without a worker.
                state->active--;
                state->cv.notify_all();
                break;
            }
            task = std::move(state->queue.front());
            state->queue.pop_front();
        }

        task();
    }

    // No task is running here, which is the guarantee ShutdownAndWait() gives
    // its finalizer.
    CloseThreadpoolWork(work);
}

} // namespace vpn_plugin
