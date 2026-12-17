#include <gtest/gtest.h>
#include <gmock/gmock.h>

#include <atomic>
#include <chrono>
#include <functional>
#include <future>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#include "background_worker.h"
#include "vpn_plugin.h"
#include "mocks/trusttunnel_stub_state.h"

namespace vpn_plugin {
namespace test {

// ---------------------------------------------------------------------------
// BackgroundWorker tests
// ---------------------------------------------------------------------------

TEST(BackgroundWorkerTest, PostExecutesTask) {
    BackgroundWorker worker;
    std::atomic<bool> executed{false};
    EXPECT_TRUE(worker.Post([&]() { executed = true; }));
    worker.ShutdownAndWait();
    EXPECT_TRUE(executed);
}

TEST(BackgroundWorkerTest, ShutdownAndWaitBlocksUntilTasksComplete) {
    BackgroundWorker worker;
    std::atomic<int> counter{0};
    EXPECT_TRUE(worker.Post([&]() { counter++; }));
    worker.ShutdownAndWait();
    EXPECT_EQ(counter, 1);
    // ShutdownAndWait is idempotent.
    worker.ShutdownAndWait();
    EXPECT_EQ(counter, 1);
}

TEST(BackgroundWorkerTest, MultiplePostsAreAllExecuted) {
    BackgroundWorker worker;
    std::atomic<int> counter{0};
    constexpr int kCount = 10;
    for (int i = 0; i < kCount; ++i) {
        EXPECT_TRUE(worker.Post([&]() { counter++; }));
    }
    worker.ShutdownAndWait();
    EXPECT_EQ(counter, kCount);
}

TEST(BackgroundWorkerTest, ShutdownAndWaitDropsQueuedTasksAndRunsFinalizer) {
    struct State {
        std::promise<void> started;
        std::promise<void> release;
        std::atomic<int> running_tasks_done{0};
        std::atomic<int> queued_tasks_run{0};
        std::atomic<bool> finalizer_ran{false};
    };

    auto state = std::make_shared<State>();
    std::future<void> started_future = state->started.get_future();
    std::shared_future<void> release_future =
            state->release.get_future().share();
    BackgroundWorker worker;

    EXPECT_TRUE(worker.Post([state, release_future]() {
        state->started.set_value();
        release_future.wait();
        state->running_tasks_done++;
    }));
    if (started_future.wait_for(std::chrono::seconds(5)) !=
        std::future_status::ready) {
        state->release.set_value();
        worker.ShutdownNow();
        FAIL() << "The background task did not start";
    }

    // These tasks are queued behind the running one and must be dropped.
    EXPECT_TRUE(worker.Post([state]() { state->queued_tasks_run++; }));
    EXPECT_TRUE(worker.Post([state]() { state->queued_tasks_run++; }));

    std::promise<void> shutdown_done;
    std::future<void> shutdown_future = shutdown_done.get_future();
    std::thread shutdown_thread([&worker, &shutdown_done, state]() {
        worker.ShutdownAndWait([state]() { state->finalizer_ran = true; });
        shutdown_done.set_value();
    });

    // Post() returning false proves that the worker has already stopped
    // accepting tasks and dropped the queue. Only then is it safe to release
    // the running task; otherwise it could pick up a queued task first.
    bool stopped = false;
    const auto stop_deadline =
            std::chrono::steady_clock::now() + std::chrono::seconds(5);
    while (!stopped && std::chrono::steady_clock::now() < stop_deadline) {
        stopped = !worker.Post([state]() { state->queued_tasks_run++; });
        if (!stopped) {
            std::this_thread::sleep_for(std::chrono::milliseconds(1));
        }
    }
    if (!stopped) {
        // Let the shutdown finish before failing so the thread can be joined.
        state->release.set_value();
        shutdown_thread.join();
        FAIL() << "ShutdownAndWait did not stop accepting tasks";
    }

    // The running task still prevents ShutdownAndWait() from returning.
    EXPECT_EQ(shutdown_future.wait_for(std::chrono::milliseconds(100)),
              std::future_status::timeout);

    state->release.set_value();
    const bool shutdown_finished =
            shutdown_future.wait_for(std::chrono::seconds(5)) ==
            std::future_status::ready;
    shutdown_thread.join();

    EXPECT_EQ(state->running_tasks_done.load(), 1);
    EXPECT_EQ(state->queued_tasks_run.load(), 0);
    EXPECT_TRUE(state->finalizer_ran.load());
    EXPECT_TRUE(shutdown_finished);
}

TEST(BackgroundWorkerTest, ShutdownNowDoesNotWaitForRunningTask) {
    struct State {
        std::promise<void> started;
        std::promise<void> release;
        std::promise<void> finished;
    };

    auto state = std::make_shared<State>();
    std::future<void> started_future = state->started.get_future();
    std::shared_future<void> release_future =
            state->release.get_future().share();
    std::future<void> finished_future = state->finished.get_future();
    auto worker = std::make_unique<BackgroundWorker>();

    EXPECT_TRUE(worker->Post([state, release_future]() {
        state->started.set_value();
        release_future.wait();
        state->finished.set_value();
    }));
    if (started_future.wait_for(std::chrono::seconds(5)) !=
        std::future_status::ready) {
        state->release.set_value();
        worker->ShutdownNow();
        FAIL() << "The background task did not start";
    }

    std::promise<void> shutdown_done;
    std::future<void> shutdown_future = shutdown_done.get_future();
    std::thread shutdown_thread([&worker, &shutdown_done]() {
        worker->ShutdownNow();
        shutdown_done.set_value();
    });
    const bool shutdown_finished =
            shutdown_future.wait_for(std::chrono::seconds(2)) ==
            std::future_status::ready;
    EXPECT_TRUE(shutdown_finished);

    if (shutdown_finished) {
        // The worker object can go away while the task is still blocked.
        shutdown_thread.join();
        worker.reset();
        state->release.set_value();
    } else {
        // Let ShutdownNow() return so its thread can be joined, then fail.
        state->release.set_value();
        shutdown_thread.join();
        worker.reset();
    }

    ASSERT_EQ(finished_future.wait_for(std::chrono::seconds(5)),
              std::future_status::ready);
}

TEST(BackgroundWorkerTest, ShutdownAndWaitAfterShutdownNowStillWaits) {
    struct State {
        std::promise<void> started;
        std::promise<void> release;
        std::atomic<bool> finalizer_ran{false};
    };

    auto state = std::make_shared<State>();
    std::future<void> started_future = state->started.get_future();
    std::shared_future<void> release_future =
            state->release.get_future().share();
    BackgroundWorker worker;

    EXPECT_TRUE(worker.Post([state, release_future]() {
        state->started.set_value();
        release_future.wait();
    }));
    if (started_future.wait_for(std::chrono::seconds(5)) !=
        std::future_status::ready) {
        state->release.set_value();
        worker.ShutdownNow();
        FAIL() << "The background task did not start";
    }

    worker.ShutdownNow();

    std::promise<void> shutdown_done;
    std::future<void> shutdown_future = shutdown_done.get_future();
    std::thread shutdown_thread([&worker, &shutdown_done, state]() {
        worker.ShutdownAndWait([state]() { state->finalizer_ran = true; });
        shutdown_done.set_value();
    });

    // The task released by ShutdownNow() is still running, so
    // ShutdownAndWait() must block and must not run the finalizer yet.
    EXPECT_EQ(shutdown_future.wait_for(std::chrono::milliseconds(100)),
              std::future_status::timeout);
    EXPECT_FALSE(state->finalizer_ran.load());

    state->release.set_value();
    const bool shutdown_finished =
            shutdown_future.wait_for(std::chrono::seconds(5)) ==
            std::future_status::ready;
    shutdown_thread.join();

    EXPECT_TRUE(shutdown_finished);
    EXPECT_TRUE(state->finalizer_ran.load());
}

TEST(BackgroundWorkerTest, TasksExecuteInOrder) {
    BackgroundWorker worker;
    std::vector<int> order;
    std::mutex m;
    for (int i = 0; i < 5; ++i) {
        EXPECT_TRUE(worker.Post([&m, &order, i]() {
            std::lock_guard<std::mutex> lock(m);
            order.push_back(i);
        }));
    }
    EXPECT_TRUE(worker.Post([&m, &order]() {
        std::lock_guard<std::mutex> lock(m);
        order.push_back(99);
    }));
    worker.ShutdownAndWait();
    std::lock_guard<std::mutex> lock(m);
    ASSERT_EQ(order.size(), 6u);
    for (int i = 0; i < 5; ++i) {
        EXPECT_EQ(order[i], i);
    }
    EXPECT_EQ(order[5], 99);
}

TEST(BackgroundWorkerTest, PostAfterShutdownAndWaitIsRejected) {
    BackgroundWorker worker;
    worker.ShutdownAndWait();
    EXPECT_FALSE(worker.Post([]() {}));
}

TEST(BackgroundWorkerTest, RunsAtMostMaxConcurrencyTasks) {
    constexpr unsigned int kMaxConcurrency = 4;
    BackgroundWorker worker(kMaxConcurrency);
    std::promise<void> gate_promise;
    std::shared_future<void> gate = gate_promise.get_future().share();
    std::atomic<int> started{0};
    std::atomic<int> finished{0};
    std::atomic<int> fifth_started{0};

    const auto wait_until = [](const std::function<bool()>& predicate) {
        const auto deadline =
                std::chrono::steady_clock::now() + std::chrono::seconds(5);
        while (!predicate() && std::chrono::steady_clock::now() < deadline) {
            std::this_thread::sleep_for(std::chrono::milliseconds(10));
        }
        return predicate();
    };

    for (unsigned int i = 0; i < kMaxConcurrency; ++i) {
        EXPECT_TRUE(worker.Post([&]() {
            started++;
            gate.wait();
            finished++;
        }));
    }

    if (!wait_until([&]() {
            return started.load() == static_cast<int>(kMaxConcurrency);
        })) {
        // Release the blocked tasks before failing so nothing outlives the
        // test's locals.
        gate_promise.set_value();
        worker.ShutdownAndWait();
        FAIL() << "The worker did not start the expected number of tasks";
    }

    EXPECT_TRUE(worker.Post([&]() {
        fifth_started++;
        gate.wait();
        finished++;
    }));

    std::this_thread::sleep_for(std::chrono::milliseconds(100));
    EXPECT_EQ(fifth_started.load(), 0);

    gate_promise.set_value();
    EXPECT_TRUE(wait_until([&]() {
        return finished.load() == static_cast<int>(kMaxConcurrency) + 1;
    }));
    worker.ShutdownAndWait();
}

// ---------------------------------------------------------------------------
// VpnEventStreamHandler tests — event queuing is the plugin's own logic
// ---------------------------------------------------------------------------

class MockEventSink : public flutter::EventSink<flutter::EncodableValue> {
public:
    MOCK_METHOD(void, SuccessInternal,
                (const flutter::EncodableValue* event), (override));
    MOCK_METHOD(void, ErrorInternal,
                (const std::string& error_code,
                 const std::string& error_message,
                 const flutter::EncodableValue* error_details), (override));
    MOCK_METHOD(void, EndOfStreamInternal, (), (override));
};

TEST(VpnEventStreamHandlerTest, SendEventQueuesWhenNoSink) {
    VpnEventStreamHandler handler;
    handler.SendEvent(flutter::EncodableValue("hello"));
    handler.SendEvent(flutter::EncodableValue("world"));

    auto sink = std::make_unique<MockEventSink>();
    EXPECT_CALL(*sink, SuccessInternal(testing::NotNull())).Times(2);
    handler.OnListen(nullptr, std::move(sink));
}

TEST(VpnEventStreamHandlerTest, ReListenDeliversQueuedEvents) {
    VpnEventStreamHandler handler;

    auto sink1 = std::make_unique<MockEventSink>();
    EXPECT_CALL(*sink1, SuccessInternal(testing::_)).Times(0);
    handler.OnListen(nullptr, std::move(sink1));
    handler.OnCancel(nullptr);

    handler.SendEvent(flutter::EncodableValue(100));

    auto sink2 = std::make_unique<MockEventSink>();
    EXPECT_CALL(*sink2, SuccessInternal(testing::NotNull())).Times(1);
    handler.OnListen(nullptr, std::move(sink2));
}

// ---------------------------------------------------------------------------
// DeepLinkImpl tests — decode/encode against the trusttunnel stubs
// ---------------------------------------------------------------------------

class DeepLinkImplTest : public testing::Test {
protected:
    void SetUp() override {
        TrusttunnelStubState::Instance().Reset();
    }

    DeepLinkImpl deep_link_impl_;
};

TEST_F(DeepLinkImplTest, DecodeReturnsNativeResult) {
    auto& stub = TrusttunnelStubState::Instance();
    stub.decode_result = "[endpoint]\nname = \"Example VPN\"";

    auto result = deep_link_impl_.Decode("tt://add?example");

    ASSERT_FALSE(result.has_error());
    EXPECT_EQ(result.value(), stub.decode_result);
    EXPECT_EQ(stub.decode_call_count, 1);
    EXPECT_EQ(stub.last_decode_uri, "tt://add?example");
}

TEST_F(DeepLinkImplTest, DecodeFailureReturnsError) {
    auto result = deep_link_impl_.Decode("not-a-tt-link");

    ASSERT_TRUE(result.has_error());
    EXPECT_EQ(result.error().code(), "deep-link-decode-failed");
    EXPECT_EQ(TrusttunnelStubState::Instance().decode_call_count, 1);
}

TEST_F(DeepLinkImplTest, EncodeReturnsNativeResult) {
    auto& stub = TrusttunnelStubState::Instance();
    stub.encode_result = "tt://add?example";
    const std::string endpoint_toml = "[endpoint]\nname = \"Example VPN\"";

    auto result = deep_link_impl_.Encode(endpoint_toml);

    ASSERT_FALSE(result.has_error());
    EXPECT_EQ(result.value(), stub.encode_result);
    EXPECT_EQ(stub.encode_call_count, 1);
    EXPECT_EQ(stub.last_encode_toml, endpoint_toml);
}

TEST_F(DeepLinkImplTest, EncodeFailureReturnsError) {
    auto result = deep_link_impl_.Encode("not a valid toml");

    ASSERT_TRUE(result.has_error());
    EXPECT_EQ(result.error().code(), "deep-link-encode-failed");
    EXPECT_EQ(TrusttunnelStubState::Instance().encode_call_count, 1);
}

// ---------------------------------------------------------------------------
// SubscriptionImpl tests — fetch/apply against the trusttunnel stubs
// ---------------------------------------------------------------------------

class SubscriptionImplTest : public testing::Test {
protected:
    void SetUp() override {
        TrusttunnelStubState::Instance().Reset();
    }

    SubscriptionImpl subscription_impl_;
};

TEST_F(SubscriptionImplTest, FetchAndApplyReturnsNativeResult) {
    auto& stub = TrusttunnelStubState::Instance();
    stub.subscription_result = "[endpoint]\nhostname = \"vpn.example.com\"";
    const std::string endpoint_toml =
            "[endpoint]\nhostname = \"old.example.com\"\n"
            "[subscription]\nurl = \"https://example.com/sub\"";

    auto promise = std::make_shared<std::promise<ErrorOr<std::string>>>();
    auto future = promise->get_future();
    subscription_impl_.FetchAndApply(
            endpoint_toml,
            [promise](ErrorOr<std::string> reply) {
                promise->set_value(std::move(reply));
            });

    ASSERT_EQ(future.wait_for(std::chrono::seconds(5)),
              std::future_status::ready);
    auto result = future.get();
    ASSERT_FALSE(result.has_error());
    EXPECT_EQ(result.value(), stub.subscription_result);
    EXPECT_EQ(stub.subscription_call_count, 1);
    EXPECT_EQ(stub.last_subscription_endpoint_toml, endpoint_toml);
}

TEST_F(SubscriptionImplTest, FetchAndApplyFailureReturnsError) {
    auto promise = std::make_shared<std::promise<ErrorOr<std::string>>>();
    auto future = promise->get_future();
    subscription_impl_.FetchAndApply(
            "[endpoint]",
            [promise](ErrorOr<std::string> reply) {
                promise->set_value(std::move(reply));
            });

    ASSERT_EQ(future.wait_for(std::chrono::seconds(5)),
              std::future_status::ready);
    auto result = future.get();
    ASSERT_TRUE(result.has_error());
    EXPECT_EQ(result.error().code(), "subscription-fetch-failed");
    EXPECT_EQ(TrusttunnelStubState::Instance().subscription_call_count, 1);
}

}  // namespace test
}  // namespace vpn_plugin
