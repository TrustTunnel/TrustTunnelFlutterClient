package com.adguard.trusttunnel.vpn_plugin

import com.adguard.trusttunnel.Subscription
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
                val result = Subscription.fetchAndApply(endpointToml)
                if (result != null) {
                    callback(Result.success(result))
                } else {
                    callback(Result.failure(FlutterError(ERROR_CODE, ERROR_MESSAGE)))
                }
            }
        } catch (e: RejectedExecutionException) {
            callback(Result.failure(FlutterError(ERROR_CODE, ERROR_MESSAGE)))
        }
    }

    /** Stops the worker threads. Called when the plugin is detached from the engine. */
    fun dispose() {
        executor.shutdownNow()
    }

    private companion object {
        const val MAX_CONCURRENT_FETCHES = 4
        const val ERROR_CODE = "subscription-fetch-failed"
        const val ERROR_MESSAGE = "Failed to fetch and apply the subscription."
    }
}
