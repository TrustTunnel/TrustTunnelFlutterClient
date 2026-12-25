// Copyright 2027 TrustTunnel contributors. All rights reserved.
// Use of this source code is governed by a BSD-style license.

#include "vpn_plugin.h"

#include <shellapi.h>
#include <ShlObj.h>

#include <filesystem>
#include <memory>
#include <utility>

#include "logging.h"
#include "trusttunnel/trusttunnel.h"
#include "trusttunnel/trusttunnel_deeplink.h"
#include "trusttunnel/trusttunnel_service.h"
#include "trusttunnel/trusttunnel_subscription.h"

namespace vpn_plugin {

// ---------------------------------------------------------------------------
// Path helpers
// ---------------------------------------------------------------------------

/**
 * Return the directory containing the running executable.
 * Uses dynamic allocation to avoid MAX_PATH truncation.
 * @return Parent directory of the executable, or empty path on failure.
 */
static std::filesystem::path GetExeDir() {
    std::wstring exe_path;
    DWORD buf_size = MAX_PATH;
    do {
        exe_path.resize(buf_size);
        DWORD len = GetModuleFileNameW(nullptr, exe_path.data(), buf_size);
        if (len == 0) {
            LogError("GetModuleFileNameW failed (error: %lu)", GetLastError());
            return {};
        }
        if (len < buf_size) {
            exe_path.resize(len);
            break;
        }
        buf_size *= 2;
    } while (true);
    return std::filesystem::path(exe_path).parent_path();
}

/**
 * Return the runtime data directory shared by the app and the service:
 * %ProgramData%\TrustTunnel.
 *
 * The unelevated app creates the directory itself; the SYSTEM service writes
 * its log family into the same directory, so log export and clear cover both
 * families. There is no executable-directory fallback: production installs
 * live under Program Files, which is not writable, and a failure-dependent
 * second location would desync the client from the service, which keeps
 * writing to the path it was given at install time.
 * @return Writable path that exists on return, or an empty path if the
 *         directory cannot be located or created; callers report
 *         RuntimeDataUnavailableError in that case.
 */
static std::filesystem::path GetWritableAppDataPath() {
    PWSTR program_data = nullptr;
    if (FAILED(SHGetKnownFolderPath(
            FOLDERID_ProgramData, 0, nullptr, &program_data))) {
        LogError("SHGetKnownFolderPath(FOLDERID_ProgramData) failed (error: %lu)",
                 GetLastError());
        return {};
    }

    std::filesystem::path p =
            std::filesystem::path(program_data) / L"TrustTunnel";
    CoTaskMemFree(program_data);

    std::error_code ec;
    std::filesystem::create_directories(p, ec);
    if (ec) {
        LogError("Failed to create the runtime data directory (error: %d)",
                 ec.value());
        return {};
    }
    return p;
}

static FlutterError RuntimeDataUnavailableError() {
    return FlutterError(
            "runtime-data-unavailable",
            "Unable to access the TrustTunnel shared data directory.");
}

// ---------------------------------------------------------------------------
// trusttunnel C Callbacks
// ---------------------------------------------------------------------------

static void s_notify_state_changed(void* arg, int state) {
    auto* plugin = static_cast<VpnPlugin*>(arg);
    plugin->NotifyStateChanged(state);
}

static void s_notify_connection_info(void* arg, const char* json) {
    auto* plugin = static_cast<VpnPlugin*>(arg);
    if (json != nullptr) {
        plugin->NotifyConnectionInfo(std::string(json));
    }
}

// ---------------------------------------------------------------------------
// VpnEventStreamHandler
// ---------------------------------------------------------------------------

void VpnEventStreamHandler::SendEvent(
        const flutter::EncodableValue& event) {
    std::lock_guard<std::mutex> lock(m_mutex);
    if (m_sink) {
        m_sink->Success(event);
    } else {
        m_event_queue.push(event);
    }
}

std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>>
VpnEventStreamHandler::OnListenInternal(
        const flutter::EncodableValue* /*arguments*/,
        std::unique_ptr<flutter::EventSink<flutter::EncodableValue>>&& events) {
    std::lock_guard<std::mutex> lock(m_mutex);
    m_sink = std::move(events);
    while (!m_event_queue.empty()) {
        m_sink->Success(m_event_queue.front());
        m_event_queue.pop();
    }
    return nullptr;
}

std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>>
VpnEventStreamHandler::OnCancelInternal(
        const flutter::EncodableValue* /*arguments*/) {
    std::lock_guard<std::mutex> lock(m_mutex);
    m_sink.reset();
    return nullptr;
}

// ---------------------------------------------------------------------------
// DeepLinkImpl
// ---------------------------------------------------------------------------

ErrorOr<std::string> DeepLinkImpl::Decode(const std::string& uri) {
    char* result = trusttunnel_decode_deeplink(uri.c_str());
    if (result == nullptr) {
        return ErrorOr<std::string>(FlutterError(
                "deep-link-decode-failed",
                "Failed to decode the deep-link URI."));
    }
    std::string value{result};
    trusttunnel_free_deeplink_string(result);
    return ErrorOr<std::string>(std::move(value));
}

ErrorOr<std::string> DeepLinkImpl::Encode(const std::string& endpoint_toml) {
    char* result = trusttunnel_encode_deeplink(endpoint_toml.c_str());
    if (result == nullptr) {
        return ErrorOr<std::string>(FlutterError(
                "deep-link-encode-failed",
                "Failed to encode the endpoint configuration into a deep-link URI."));
    }
    std::string value{result};
    trusttunnel_free_deeplink_string(result);
    return ErrorOr<std::string>(std::move(value));
}

// ---------------------------------------------------------------------------
// SubscriptionImpl
// ---------------------------------------------------------------------------

namespace {

constexpr unsigned int kMaxConcurrentFetches = 4;
constexpr const char* kInternalErrorCode = "internal_error";
constexpr const char* kExecutorRejectedMessage =
        "Subscription fetch was rejected by the plugin worker.";

struct SubscriptionTask {
    std::string endpoint_toml;
    std::function<void(ErrorOr<std::string> reply)> result;
};

void RunSubscriptionTask(SubscriptionTask* task) {
    trusttunnel_subscription_error* error = nullptr;
    char* raw = trusttunnel_fetch_and_apply_subscription(
            task->endpoint_toml.c_str(), &error);
    if (raw == nullptr) {
        // Forward the adapter's stable error code and diagnostic message to Flutter.
        const char* code = trusttunnel_get_subscription_error_code(error);
        const char* message = trusttunnel_get_subscription_error_message(error);
        task->result(ErrorOr<std::string>(FlutterError(
                code != nullptr ? code : kInternalErrorCode,
                message != nullptr ? message : "Unknown subscription fetch error.")));
        trusttunnel_free_subscription_error(error);
        return;
    }
    std::string value{raw};
    trusttunnel_free_subscription_string(raw);
    task->result(ErrorOr<std::string>(std::move(value)));
}

} // namespace

SubscriptionImpl::SubscriptionImpl() : m_worker(kMaxConcurrentFetches) {}

void SubscriptionImpl::FetchAndApply(
        const std::string& endpoint_toml,
        std::function<void(ErrorOr<std::string> reply)> result) {
    auto task = std::make_shared<SubscriptionTask>();
    task->endpoint_toml = endpoint_toml;
    task->result = std::move(result);

    bool posted = m_worker.Post([task]() { RunSubscriptionTask(task.get()); });
    if (!posted) {
        task->result(ErrorOr<std::string>(FlutterError(
                kInternalErrorCode, kExecutorRejectedMessage)));
    }
}

// ---------------------------------------------------------------------------
// VpnPlugin
// ---------------------------------------------------------------------------

void VpnPlugin::RegisterWithRegistrar(
        flutter::PluginRegistrarWindows* registrar) {
    auto plugin = std::make_unique<VpnPlugin>(registrar);

    // Register IVpnManager with Pigeon generated handler
    IVpnManager::SetUp(registrar->messenger(), plugin.get());

    // Register IDeepLink with Pigeon generated handler. The implementation is
    // owned by the plugin so that it outlives the messenger registration.
    IDeepLink::SetUp(registrar->messenger(), &plugin->m_deep_link_impl);

    // Register ISubscription with Pigeon generated handler. The implementation
    // is owned by the plugin so that it outlives the messenger registration.
    ISubscription::SetUp(registrar->messenger(), &plugin->m_subscription_impl);

    registrar->AddPlugin(std::move(plugin));
}

VpnPlugin::VpnPlugin(flutter::PluginRegistrarWindows* registrar)
    : m_registrar(registrar),
      m_service_name(L"TrustTunnelVPN") {
    // Runtime data lives in %ProgramData%\TrustTunnel, shared with the service.
    std::filesystem::path app_data = GetWritableAppDataPath();
    if (!app_data.empty()) {
        m_ring_buffer_path = app_data / L"vpn_query_log.ring";
        m_logs_dir = app_data / L"logs";

        // Install the client-process file log sink before anything logs.
        // Remembered by trusttunnel so export/clear can also reach the service
        // log family, which the service process writes into the same directory.
        trusttunnel_log_init(m_logs_dir.wstring().c_str());
    }

    // Setup Event Channel for State
    auto state_handler = std::make_unique<VpnEventStreamHandler>();
    m_state_handler = state_handler.get();
    m_state_channel =
            std::make_unique<flutter::EventChannel<flutter::EncodableValue>>(
                    registrar->messenger(), "vpn_plugin_event_channel",
                    &flutter::StandardMethodCodec::GetInstance());
    m_state_channel->SetStreamHandler(std::move(state_handler));

    // Setup Event Channel for Query Log
    auto query_log_handler = std::make_unique<VpnEventStreamHandler>();
    m_query_log_handler = query_log_handler.get();
    m_query_log_channel =
            std::make_unique<flutter::EventChannel<flutter::EncodableValue>>(
                    registrar->messenger(),
                    "vpn_plugin_event_channel_query_log",
                    &flutter::StandardMethodCodec::GetInstance());
    m_query_log_channel->SetStreamHandler(std::move(query_log_handler));

    // Attach to the background service and replay persisted connection info.
    m_worker.Post([this]() {
        AttachService();
        if (!m_ring_buffer_path.empty()) {
            std::wstring ring_buffer_path = m_ring_buffer_path.wstring();
            trusttunnel_service_read_all_connection_info(
                    ring_buffer_path.c_str(), s_notify_connection_info, this);
        }
    });
}

VpnPlugin::~VpnPlugin() {
    // Drop service operations that have not started, wait for the operation
    // that is already running, then tear down the pipe IO synchronously.
    m_worker.ShutdownAndWait([]() { trusttunnel_service_detach(); });
}

int32_t VpnPlugin::RunElevatedHelper(const std::wstring& params) {
    std::filesystem::path exe_dir = GetExeDir();
    std::wstring helper_exe = (exe_dir / L"trusttunnel_service_installer.exe").wstring();

    SHELLEXECUTEINFOW sei = {};
    sei.cbSize = sizeof(sei);
    sei.fMask = SEE_MASK_NOCLOSEPROCESS;
    sei.lpVerb = L"runas";
    sei.lpFile = helper_exe.c_str();
    sei.lpParameters = params.c_str();
    sei.nShow = SW_HIDE;

    if (!ShellExecuteExW(&sei)) {
        DWORD err = GetLastError();
        if (err == ERROR_CANCELLED) {
            return TRUSTTUNNEL_SVC_ERR_ACCESS;
        }
        return TRUSTTUNNEL_SVC_ERR_OTHER;
    }

    DWORD wait_result =
            WaitForSingleObject(sei.hProcess, SERVICE_INSTALL_TIMEOUT_MS);
    if (wait_result == WAIT_TIMEOUT) {
        CloseHandle(sei.hProcess);
        return TRUSTTUNNEL_SVC_ERR_TIMED_OUT;
    }
    DWORD exit_code = 0;
    GetExitCodeProcess(sei.hProcess, &exit_code);
    CloseHandle(sei.hProcess);

    return static_cast<int32_t>(exit_code);
}

#ifdef VPN_SELF_INSTALL
int32_t VpnPlugin::InstallService() {
    std::filesystem::path exe_dir = GetExeDir();
    std::wstring service_exe = (exe_dir / L"trusttunnel_service.exe").wstring();
    // The directory where both the client and the service write their
    // rotating log families ("client" and "service" respectively).
    std::wstring logs_dir = m_logs_dir.wstring();
    std::wstring ring_buffer_path_w =
            std::filesystem::path(m_ring_buffer_path).wstring();

    // Build the command-line arguments for trusttunnel_service_installer.exe:
    //   install <image_path> <logs_dir> <pipe_name|empty> <name>
    //           <display_name> <description> <ring_buffer_path>
    // An empty pipe name makes the service generate a fresh random name on
    // every start and publish it for trusttunnel_service_attach() to discover.
    std::wstring params = L"install";
    params += L" \"" + service_exe + L"\"";
    params += L" \"" + logs_dir + L"\"";
    params += L" \"\"";
    params += L" \"" + m_service_name + L"\"";
    params += L" \"TrustTunnel VPN Service\"";
    params += L" \"Provides VPN connectivity for the TrustTunnel client.\"";
    params += L" \"" + ring_buffer_path_w + L"\"";

    return RunElevatedHelper(params);
}

int32_t VpnPlugin::UninstallService() {
    std::wstring params = L"uninstall \"" + m_service_name + L"\"";
    return RunElevatedHelper(params);
}
#endif

int32_t VpnPlugin::AttachService() {
    // A null pipe name makes the adapter discover the name the running service
    // published to the registry, so no pipe name is hardcoded here.
    return trusttunnel_service_attach(
            m_service_name.c_str(), nullptr,
            s_notify_state_changed, this, s_notify_connection_info, this);
}

int32_t VpnPlugin::StartService(
        const std::string& config, bool fall_into_recovery) {
    return trusttunnel_service_start(config.c_str(), fall_into_recovery);
}

std::optional<FlutterError> VpnPlugin::Start(
        const std::string& config, bool fall_into_recovery) {
    if (m_ring_buffer_path.empty()) {
        return RuntimeDataUnavailableError();
    }

    m_worker.Post([this, config = config, fall_into_recovery]() {
        int32_t start_result = StartService(config, fall_into_recovery);

        if (start_result == TRUSTTUNNEL_SVC_ERR_NO_SUCH_SERVICE) {
#ifdef VPN_SELF_INSTALL
            int32_t install_result = InstallService();
            if (install_result != 0) {
                LogError("Failed to install VPN service (error code: %d)",
                         install_result);
                return;
            }

            start_result = StartService(config, fall_into_recovery);
#else
            // Production builds never self-install: the installer provisions
            // the service. The user sees a failed connection and finds the
            // reason in the logs.
            LogError("VPN service is not installed; reinstall the application "
                     "(error code: %d)", start_result);
            return;
#endif
        }

        if (start_result != 0) {
            LogError("Failed to start VPN service (error code: %d)",
                     start_result);
            return;
        }
    });

    return std::nullopt;
}

std::optional<FlutterError> VpnPlugin::Stop() {
    m_worker.Post([this]() {
        trusttunnel_service_stop();
    });

    return std::nullopt;
}

void VpnPlugin::HasVpnProfile(std::function<void(ErrorOr<bool>)> result) {
    result(ErrorOr<bool>(FlutterError("unsupported_platform", "VPN profile queries require iOS or macOS")));
}

std::optional<FlutterError> VpnPlugin::UpdateConfiguration(
        const std::string* /*config*/) {
    // No-op on Windows
    return std::nullopt;
}

ErrorOr<VpnManagerState> VpnPlugin::GetCurrentState() {
    return ErrorOr<VpnManagerState>(m_current_state);
}

void VpnPlugin::NotifyStateChanged(int state) {
    m_dispatcher.RunOnUIThread([this, state]() {
        VpnManagerState converted_state =
                static_cast<VpnManagerState>(state);
        m_current_state = converted_state;
        if (m_state_handler) {
            m_state_handler->SendEvent(
                    flutter::EncodableValue(
                            static_cast<int64_t>(converted_state)));
        }
    });
}

void VpnPlugin::NotifyConnectionInfo(const std::string& json) {
    m_dispatcher.RunOnUIThread([this, json]() {
        if (m_query_log_handler) {
            m_query_log_handler->SendEvent(
                    flutter::EncodableValue(json));
        }
    });
}

ErrorOr<flutter::EncodableList> VpnPlugin::ExportLogs() {
    if (m_logs_dir.empty()) {
        return ErrorOr<flutter::EncodableList>(RuntimeDataUnavailableError());
    }

    // Unique temp export dir per call; the caller owns cleanup.
    std::filesystem::path export_dir =
            std::filesystem::temp_directory_path() /
            (L"trusttunnel_windows_logs_" +
             std::to_wstring(GetTickCount64()));

    flutter::EncodableList result;
    trusttunnel_log_export(
            export_dir.wstring().c_str(),
            [](void* arg, const wchar_t* path) {
                // Dart strings are marshaled as UTF-8; transcode the
                // native wide path.
                std::u8string u8 = std::filesystem::path(path).u8string();
                static_cast<flutter::EncodableList*>(arg)->push_back(
                        flutter::EncodableValue(
                                std::string(u8.begin(), u8.end())));
            },
            &result);
    return ErrorOr<flutter::EncodableList>(result);
}

std::optional<FlutterError> VpnPlugin::ClearLogs() {
    if (m_logs_dir.empty()) {
        return RuntimeDataUnavailableError();
    }

    trusttunnel_log_clear();
    return std::nullopt;
}

} // namespace vpn_plugin
