package com.adguard.locale_names

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import java.util.Locale

/** Returns language names reported by Android. */
class LocaleNamesPlugin :
    FlutterPlugin,
    MethodCallHandler {
    private lateinit var channel: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, CHANNEL_NAME)
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(
        call: MethodCall,
        result: Result
    ) {
        when (call.method) {
            "getLanguageNames" -> {
                val tags = call.argument<List<String>>("tags")
                if (tags == null) {
                    result.error("invalid_arguments", "Argument 'tags' is required.", null)
                    return
                }

                val names = HashMap<String, String>(tags.size)
                for (tag in tags) {
                    languageName(tag)?.let { names[tag] = it }
                }
                result.success(names)
            }

            else -> result.notImplemented()
        }
    }

    private fun languageName(tag: String): String? {
        val locale = Locale.forLanguageTag(tag)
        val language = locale.language
        if (language.isEmpty() || language == "und") {
            return null
        }

        val name = locale.getDisplayLanguage(locale)

        return name.takeIf { it.isNotEmpty() && it != language }
    }

    companion object {
        private const val CHANNEL_NAME = "trusttunnel/locale_names"
    }
}
