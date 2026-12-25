#pragma once

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif

#include <flutter/event_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>

#include <filesystem>
#include <functional>
#include <memory>
#include <mutex>
#include <optional>
#include <queue>
#include <string>

#include "background_worker.h"
#include "runner/platform_api.g.h"
#include "ui_thread_dispatcher.h"

namespace vpn_plugin {

class VpnEventStreamHandler
    : public flutter::StreamHandler<flutter::EncodableValue> {
public:
    VpnEventStreamHandler() = default;
    virtual ~VpnEventStreamHandler() = default;

    /**
     * Send an event to the Flutter side via the event channel.
     * If no listener is active, the event is queued and delivered on the next listen.
     * @param event The event value to send.
     */
    void SendEvent(const flutter::EncodableValue& event);

protected:
    std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>>
    OnListenInternal(
            const flutter::EncodableValue* arguments,
            std::unique_ptr<flutter::EventSink<flutter::EncodableValue>>&& events)
            override;

    std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>>
    OnCancelInternal(const flutter::EncodableValue* arguments) override;

private:
    std::mutex m_mutex;
    std::unique_ptr<flutter::EventSink<flutter::EncodableValue>> m_sink;
    std::queue<flutter::EncodableValue> m_event_queue;
};

/**
 * Implementation of the Pigeon ISubscription host API.
 *
 * Fetches run on a bounded BackgroundWorker, which keeps the platform UI
 * thread responsive and allows several subscriptions to be refreshed
 * concurrently. On plugin shutdown queued fetches are dropped and running
 * fetches are not waited for: their results are discarded with the engine.
 */
class SubscriptionImpl : public ISubscription {
public:
    SubscriptionImpl();
    ~SubscriptionImpl() override = default;

    /**
     * Fetch the subscription document from the URL stored in the
     * `[endpoint.subscription]` table and merge it back into the endpoint.
     *
     * The request runs asynchronously on the subscription worker; |result| is
     * invoked from a worker thread when the request completes.
     *
     * @param endpoint_toml An `[endpoint]` TOML section holding the
     *        subscription URL.
     * @param result Callback receiving the updated `[endpoint]` TOML section,
     *        or an error if the subscription cannot be fetched or applied.
     */
    void FetchAndApply(
            const std::string& endpoint_toml,
            std::function<void(ErrorOr<std::string> reply)> result) override;

private:
    BackgroundWorker m_worker;
};

/**
 * Implementation of the Pigeon IDeepLink host API.
 */
class DeepLinkImpl : public IDeepLink {
public:
    /**
     * Decode a `tt://` deep-link URI into an `[endpoint]` TOML section.
     * @param uri The `tt://...` deep-link URI to decode.
     * @return The TOML section, or an error if the URI is invalid.
     */
    ErrorOr<std::string> Decode(const std::string& uri) override;

    /**
     * Encode an `[endpoint]` TOML section into a `tt://` deep-link URI.
     * @param endpoint_toml A TOML section in the layout Decode produces.
     * @return The `tt://...` deep-link URI, or an error if the TOML is invalid.
     */
    ErrorOr<std::string> Encode(const std::string& endpoint_toml) override;
};

class VpnPlugin : public flutter::Plugin, public IVpnManager {
public:
    /**
     * Register this plugin with the Flutter engine.
     * @param registrar The plugin registrar provided by Flutter.
     */
    static void RegisterWithRegistrar(
            flutter::PluginRegistrarWindows* registrar);

    VpnPlugin(flutter::PluginRegistrarWindows* registrar);
    ~VpnPlugin() override;

    VpnPlugin(const VpnPlugin&) = delete;
    VpnPlugin& operator=(const VpnPlugin&) = delete;

    // IVpnManager implementation
    /**
     * Start the VPN service with the given configuration.
     * If the service is not installed and the plugin is built with
     * VPN_SELF_INSTALL (dev builds), it will be installed first; otherwise the
     * failure is logged and the app stays disconnected.
     * @param config The VPN configuration string.
     * @param fall_into_recovery If true, failures during the initial connection
     *        establishment enter the recovery algorithm instead of retrying a
     *        fixed number of times.
     * @return Error if the operation cannot be initiated, nullopt otherwise.
     */
    std::optional<FlutterError> Start(
            const std::string& config,
            bool fall_into_recovery) override;

    /**
     * Stop the VPN service.
     * @return Error if the operation cannot be initiated, nullopt otherwise.
     */
    std::optional<FlutterError> Stop() override;

    void HasVpnProfile(std::function<void(ErrorOr<bool>)> result) override;

    /**
     * Update the VPN configuration.
     * No-op on Windows: configuration is passed via Start().
     * @param config The new configuration (unused).
     * @return Always nullopt.
     */
    std::optional<FlutterError> UpdateConfiguration(
            const std::string* config) override;

    /**
     * Get the current VPN manager state.
     * @return The current state.
     */
    ErrorOr<VpnManagerState> GetCurrentState() override;

    /**
     * Export the collected VPN log families to files on disk.
     * Copies the client and service log families into a unique temp
     * directory and returns the absolute paths of the copied files.
     * @return List of absolute UTF-8 paths of the exported log files.
     */
    ErrorOr<flutter::EncodableList> ExportLogs() override;

    /**
     * Clear all the VPN log families written to disk.
     * Safe to be called during a running VPN.
     * @return Always nullopt.
     */
    std::optional<FlutterError> ClearLogs() override;

    /**
     * Handle state change notification from trusttunnel.
     * @param state The new state value (cast to VpnManagerState).
     */
    void NotifyStateChanged(int state);

    /**
     * Handle connection info notification from trusttunnel.
     * @param json The connection info as a JSON string.
     */
    void NotifyConnectionInfo(const std::string& json);

private:
    static constexpr DWORD SERVICE_INSTALL_TIMEOUT_MS = 30000;

    /**
     * Launch the service installer helper elevated and wait for it.
     * @param params Command-line arguments for trusttunnel_service_installer.exe.
     * @return The helper's exit code, or a negative TrusttunnelServiceError on failure.
     */
    int32_t RunElevatedHelper(const std::wstring& params);

#ifdef VPN_SELF_INSTALL
    /**
     * Install the VPN service via the elevated helper.
     * Compiled only into dev builds: production provisioning is the
     * installer's job.
     * @return 0 on success, error code otherwise.
     */
    int32_t InstallService();

    /**
     * Uninstall the VPN service via the elevated helper.
     * @return 0 on success, error code otherwise.
     */
    int32_t UninstallService();
#endif

    /**
     * Attach to the running VPN background service.
     * @return 0 on success, error code otherwise.
     */
    int32_t AttachService();

    /**
     * Start the VPN background service with the given configuration.
     * @param config The VPN configuration string.
     * @param fall_into_recovery If true, failures during the initial connection
     *        establishment enter the recovery algorithm instead of retrying a
     *        fixed number of times.
     * @return 0 on success, error code otherwise.
     */
    int32_t StartService(
            const std::string& config,
            bool fall_into_recovery);

    flutter::PluginRegistrarWindows* m_registrar;
    UIThreadDispatcher m_dispatcher;
    BackgroundWorker m_worker;
    DeepLinkImpl m_deep_link_impl;
    SubscriptionImpl m_subscription_impl;

    std::unique_ptr<flutter::EventChannel<flutter::EncodableValue>>
            m_state_channel;
    std::unique_ptr<flutter::EventChannel<flutter::EncodableValue>>
            m_query_log_channel;

    VpnEventStreamHandler* m_state_handler = nullptr;
    VpnEventStreamHandler* m_query_log_handler = nullptr;

    std::wstring m_service_name;
    std::filesystem::path m_ring_buffer_path;
    std::filesystem::path m_logs_dir;

    VpnManagerState m_current_state = VpnManagerState::kDisconnected;
};

} // namespace vpn_plugin
