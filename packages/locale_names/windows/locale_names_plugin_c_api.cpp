#include "include/locale_names/locale_names_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "locale_names_plugin.h"

void LocaleNamesPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  locale_names::LocaleNamesPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
