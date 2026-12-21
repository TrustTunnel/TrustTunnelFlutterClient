package com.adguard.trusttunnel.vpn_plugin

import com.adguard.trusttunnel.Subscription
import com.adguard.trusttunnel.SubscriptionException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException

/**
 * Implementation of the Pigeon ISubscription host API.
 *
 * Subscription fetches perform blocking network I/O, so they are executed on a
 * dedicated bounded thread pool. This keeps the platform UI thread responsive
 * and allows several subscriptions to be refreshed concurrently.
 */
class SubscriptionImpl : ISubscription {
    private val executor: ExecutorService = Executors.newFixedThreadPool(
        MAX_CONCURRENT_FETCHES,
    ) { runnable ->
        Thread(runnable, "vpn-subscription").apply { isDaemon = true }
    }

    override fun fetchAndApply(endpointToml: String, callback: (Result<String>) -> Unit) {
        try {
            executor.execute {
                try {
                    callback(Result.success(Subscription.fetchAndApply(endpointToml)))
                } catch (e: SubscriptionException) {
                    // Forward the adapter's stable error code and diagnostic message to Flutter.
                    callback(Result.failure(FlutterError(e.code, e.message)))
                } catch (e: Exception) {
                    callback(
                        Result.failure(
                            FlutterError(INTERNAL_ERROR_CODE, e.message ?: UNKNOWN_ERROR_MESSAGE),
                        ),
                    )
                }
            }
        } catch (e: RejectedExecutionException) {
            callback(Result.failure(FlutterError(INTERNAL_ERROR_CODE, EXECUTOR_REJECTED_MESSAGE)))
        }
    }

    /** Stops the worker threads. Called when the plugin is detached from the engine. */
    fun dispose() {
        executor.shutdownNow()
    }

    private companion object {
        const val MAX_CONCURRENT_FETCHES = 4
        const val INTERNAL_ERROR_CODE = "internal_error"
        const val EXECUTOR_REJECTED_MESSAGE = "Subscription fetch was rejected by the plugin executor."
        const val UNKNOWN_ERROR_MESSAGE = "Unknown subscription fetch error."
    }
}
