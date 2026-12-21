#pragma once

/**
 * Stub state for the trusttunnel C functions.
 *
 * Defined in test/mocks/trusttunnel_stubs.cpp. Tests include this header to
 * inspect and control the stub behaviour (e.g. set return values, check
 * call counts).
 */

#include <cstdint>
#include <string>

struct TrusttunnelStubState {
    // trusttunnel_service_attach
    int32_t attach_return_value = 0;
    int attach_call_count = 0;
    std::wstring last_attach_service_name;
    std::wstring last_attach_pipe_name;
    void* last_attach_state_cb = nullptr;
    void* last_attach_state_cb_arg = nullptr;
    void* last_attach_info_cb = nullptr;
    void* last_attach_info_cb_arg = nullptr;

    // trusttunnel_service_start
    int32_t start_return_value = 0;
    int start_call_count = 0;
    std::string last_start_config;
    bool last_start_fall_into_recovery = false;

    // trusttunnel_service_stop
    int32_t stop_return_value = 0;
    int stop_call_count = 0;

    // trusttunnel_service_detach
    int detach_call_count = 0;

    // trusttunnel_service_read_all_connection_info
    int read_all_info_call_count = 0;
    std::wstring last_read_all_info_path;

    // trusttunnel_log_init
    int log_init_call_count = 0;
    std::wstring last_log_init_dir;

    // trusttunnel_log_export
    int log_export_call_count = 0;
    std::wstring last_log_export_dir;

    // trusttunnel_log_clear
    int log_clear_call_count = 0;

    // trusttunnel_decode_deeplink
    // An empty decode_result makes the call fail (NULL), like the native API.
    int decode_call_count = 0;
    std::string last_decode_uri;
    std::string decode_result;

    // trusttunnel_encode_deeplink
    // An empty encode_result makes the call fail (NULL), like the native API.
    int encode_call_count = 0;
    std::string last_encode_toml;
    std::string encode_result;

    // trusttunnel_fetch_and_apply_subscription
    // An empty subscription_result makes the call fail (NULL), like the native
    // API. On failure, subscription_error_code/message are reported through
    // *out_error the way the native API reports adapter errors.
    int subscription_call_count = 0;
    std::string last_subscription_endpoint_toml;
    std::string subscription_result;
    std::string subscription_error_code = "subscription-fetch-failed";
    std::string subscription_error_message =
            "Failed to fetch and apply the subscription.";

    // Reset all state to defaults.
    void Reset();

    // Global singleton that tests can inspect.
    static TrusttunnelStubState& Instance();
};
