#pragma once

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif

#include <windows.h>

#include <functional>
#include <memory>

namespace vpn_plugin {

/**
 * Task executor backed by a private Windows thread pool.
 *
 * Tasks are held in a FIFO queue and run by up to |max_concurrency| workers:
 * a single worker executes them one at a time in submission order, a larger
 * pool may run several concurrently.
 *
 * ShutdownAndWait() drops queued tasks, waits for running ones and then runs a
 * finalizer, so tasks may capture the owner. ShutdownNow() releases the pool
 * without waiting: tasks posted to such a worker must be self-contained. The
 * destructor uses ShutdownNow().
 */
class BackgroundWorker {
public:
    /**
     * @param max_concurrency Maximum number of tasks that may run at once.
     *        Values below 1 are treated as 1.
     */
    explicit BackgroundWorker(unsigned int max_concurrency = 1);
    ~BackgroundWorker();

    BackgroundWorker(const BackgroundWorker&) = delete;
    BackgroundWorker& operator=(const BackgroundWorker&) = delete;

    /**
     * Enqueue a task for asynchronous execution.
     * @return true if the task was enqueued, false if the worker is stopped or
     *         the work item could not be created.
     */
    bool Post(std::function<void()> task);

    /**
     * Stop accepting tasks, drop queued ones, wait for running tasks and then
     * run |finalizer|. Nothing runs when |finalizer| executes, so both may
     * capture the owner.
     *
     * Safe to call repeatedly and after ShutdownNow(); must not be called from
     * a task running on this worker.
     */
    void ShutdownAndWait(std::function<void()> finalizer = {});

    /**
     * Stop accepting tasks, drop queued ones and release the pool without
     * waiting for running callbacks. Tasks that may outlive the worker must not
     * capture the owner.
     */
    void ShutdownNow();

private:
    struct State;
    struct WorkContext;

    static void CALLBACK OnWork(
            PTP_CALLBACK_INSTANCE instance,
            void* context,
            PTP_WORK work);

    /**
     * Release the callback environment and the pool.
     * Caller must hold m_state->mutex.
     */
    void ReleasePoolLocked();

    std::shared_ptr<State> m_state;
    PTP_POOL m_pool = nullptr;
    TP_CALLBACK_ENVIRON m_callback_env = {};
    bool m_callback_env_initialized = false;
};

} // namespace vpn_plugin
