package com.adguard.trusttunnel

import androidx.core.content.FileProvider

/**
 * Dedicated provider class for update packages.
 *
 * The application already uses [FileProvider] through the `adg_share`
 * plugin, and two providers cannot share the same class name in the merged
 * manifest.
 */
class TrustTunnelFileProvider : FileProvider()
