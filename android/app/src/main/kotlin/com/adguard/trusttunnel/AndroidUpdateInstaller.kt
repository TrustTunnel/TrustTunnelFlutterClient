package com.adguard.trusttunnel

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import kotlin.concurrent.thread

/**
 * Handles the `trusttunnel/android_update` method channel.
 *
 * The system package installer owns the installation: it verifies the APK
 * signature, replaces the application and terminates this process. Therefore
 * this class never reports an installation result back to Dart.
 */
class AndroidUpdateInstaller(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL_NAME = "trusttunnel/android_update"

        private const val APK_MIME_TYPE = "application/vnd.android.package-archive"
        private const val FILE_PROVIDER_AUTHORITY_SUFFIX = ".updates"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "launchInstaller" -> launchInstaller(call, result)
            "getInstallSource" -> result.success(readInstallSource())
            else -> result.notImplemented()
        }
    }

    private fun launchInstaller(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        val size = call.argument<Number>("size")?.toLong()
        val sha256 = call.argument<String>("sha256")

        if (path == null || size == null || sha256 == null) {
            result.error("damaged-file", "Invalid installer arguments", null)
            return
        }

        // Hashing a large APK must not block the platform main thread.
        thread(name = "trusttunnel-apk-verification") {
            val verificationError = verifyInstallerFile(path, size, sha256)

            activity.runOnUiThread {
                if (verificationError != null) {
                    result.error("damaged-file", verificationError, null)
                } else {
                    startSystemInstaller(path, result)
                }
            }
        }
    }

    private fun verifyInstallerFile(path: String, size: Long, sha256: String): String? {
        val file = File(path)

        if (!file.isFile) {
            return "Installer file is missing"
        }

        if (file.length() != size) {
            return "Installer file size mismatch"
        }

        val digest = MessageDigest.getInstance("SHA-256")

        file.inputStream().use { input ->
            val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                digest.update(buffer, 0, read)
            }
        }

        val actualSha256 = digest.digest().joinToString("") { "%02x".format(it) }

        return if (actualSha256 == sha256.lowercase()) null else "Installer file hash mismatch"
    }

    private fun startSystemInstaller(path: String, result: MethodChannel.Result) {
        try {
            if (!activity.packageManager.canRequestPackageInstalls()) {
                openUnknownAppSourcesSettings()
                result.error("permission-denied", "Installing unknown apps is not allowed", null)
                return
            }

            val installerUri: Uri = FileProvider.getUriForFile(
                activity,
                activity.packageName + FILE_PROVIDER_AUTHORITY_SUFFIX,
                File(path),
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(installerUri, APK_MIME_TYPE)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }

            // A successful installation terminates the process, so nothing may
            // rely on work that happens after this call.
            activity.startActivity(intent)
            result.success(null)
        } catch (error: ActivityNotFoundException) {
            result.error("installer-launch", "Unable to open the system package installer", error.message)
        } catch (error: Exception) {
            result.error("installer-launch", "Unable to launch the system package installer", error.message)
        }
    }

    private fun openUnknownAppSourcesSettings() {
        try {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${activity.packageName}"),
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            activity.startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            // The permission error is still reported, so the user can retry
            // after granting access from the system settings.
        }
    }

    private fun readInstallSource(): String? = try {
        val packageManager = activity.packageManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            packageManager.getInstallSourceInfo(activity.packageName).installingPackageName
        } else {
            @Suppress("DEPRECATION")
            packageManager.getInstallerPackageName(activity.packageName)
        }
    } catch (_: PackageManager.NameNotFoundException) {
        null
    }
}
