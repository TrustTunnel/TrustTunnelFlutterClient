#pragma once

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif

#include <windows.h>

#include <cstdarg>
#include <cstdio>

namespace vpn_plugin {

/**
 * Minimal Windows-native logging (replaces common/logger.h dependency).
 * OutputDebugStringA sends to the debugger; these messages appear in tools
 * like DebugView or ETW traces.
 *
 * Log messages must never contain sensitive data: paths (which can embed a
 * user name), IP addresses, credentials, or configuration payloads. Log the
 * numeric error code instead of the data it refers to.
 * @param fmt Printf-style format string.
 */
inline void LogError(const char* fmt, ...) {
    char buf[512];
    va_list args;
    va_start(args, fmt);
    int n = vsnprintf(buf, sizeof(buf), fmt, args);
    va_end(args);
    if (n > 0) {
        OutputDebugStringA(buf);
        OutputDebugStringA("\n");
    }
}

} // namespace vpn_plugin
