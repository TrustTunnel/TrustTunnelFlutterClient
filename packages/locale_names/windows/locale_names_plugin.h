#ifndef FLUTTER_PLUGIN_LOCALE_NAMES_PLUGIN_H_
#define FLUTTER_PLUGIN_LOCALE_NAMES_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>

#include <memory>

namespace locale_names {

class LocaleNamesPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);

  LocaleNamesPlugin();

  ~LocaleNamesPlugin() override;

  LocaleNamesPlugin(const LocaleNamesPlugin&) = delete;
  LocaleNamesPlugin& operator=(const LocaleNamesPlugin&) = delete;

  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue>& method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
};

}  // namespace locale_names

#endif  // FLUTTER_PLUGIN_LOCALE_NAMES_PLUGIN_H_
