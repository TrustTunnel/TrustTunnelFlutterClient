#include "locale_names_plugin.h"

#include <windows.h>

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <optional>
#include <string>

namespace locale_names {
namespace {

constexpr char kChannelName[] = "trusttunnel/locale_names";
constexpr char kTagsKey[] = "tags";

std::wstring Utf8ToWide(const std::string& value) {
  if (value.empty()) {
    return std::wstring();
  }

  const int size = MultiByteToWideChar(CP_UTF8, 0, value.c_str(),
                                       static_cast<int>(value.size()), nullptr, 0);
  if (size <= 0) {
    return std::wstring();
  }

  std::wstring result(size, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, value.c_str(), static_cast<int>(value.size()),
                      result.data(), size);
  return result;
}

std::string WideToUtf8(const std::wstring& value) {
  if (value.empty()) {
    return std::string();
  }

  const int size = WideCharToMultiByte(CP_UTF8, 0, value.c_str(),
                                       static_cast<int>(value.size()), nullptr, 0,
                                       nullptr, nullptr);
  if (size <= 0) {
    return std::string();
  }

  std::string result(size, '\0');
  WideCharToMultiByte(CP_UTF8, 0, value.c_str(), static_cast<int>(value.size()),
                      result.data(), size, nullptr, nullptr);
  return result;
}

std::optional<std::string> LanguageName(const std::string& tag) {
  const std::wstring wide_tag = Utf8ToWide(tag);
  if (wide_tag.empty()) {
    return std::nullopt;
  }

  const int length = GetLocaleInfoEx(wide_tag.c_str(),
                                     LOCALE_SNATIVELANGUAGENAME, nullptr, 0);
  if (length <= 1) {
    return std::nullopt;
  }

  std::wstring buffer(static_cast<size_t>(length), L'\0');
  const int written = GetLocaleInfoEx(wide_tag.c_str(),
                                      LOCALE_SNATIVELANGUAGENAME,
                                      buffer.data(), length);
  if (written <= 1) {
    return std::nullopt;
  }

  buffer.resize(static_cast<size_t>(written - 1));
  return WideToUtf8(buffer);
}

}  // namespace

// static
void LocaleNamesPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  auto channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          registrar->messenger(), kChannelName,
          &flutter::StandardMethodCodec::GetInstance());

  auto plugin = std::make_unique<LocaleNamesPlugin>();

  channel->SetMethodCallHandler(
      [plugin_pointer = plugin.get()](const auto& call, auto result) {
        plugin_pointer->HandleMethodCall(call, std::move(result));
      });

  registrar->AddPlugin(std::move(plugin));
}

LocaleNamesPlugin::LocaleNamesPlugin() = default;

LocaleNamesPlugin::~LocaleNamesPlugin() = default;

void LocaleNamesPlugin::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (method_call.method_name() != "getLanguageNames") {
    result->NotImplemented();
    return;
  }

  const auto* arguments =
      std::get_if<flutter::EncodableMap>(method_call.arguments());
  if (arguments == nullptr) {
    result->Error("invalid_arguments", "Arguments are required.", nullptr);
    return;
  }

  const auto tags_iterator =
      arguments->find(flutter::EncodableValue(kTagsKey));
  if (tags_iterator == arguments->end()) {
    result->Error("invalid_arguments", "Argument 'tags' is required.", nullptr);
    return;
  }

  const auto* tags = std::get_if<flutter::EncodableList>(&tags_iterator->second);
  if (tags == nullptr) {
    result->Error("invalid_arguments", "Argument 'tags' must be a list.", nullptr);
    return;
  }

  flutter::EncodableMap names;
  for (const auto& tag_value : *tags) {
    const auto* tag = std::get_if<std::string>(&tag_value);
    if (tag == nullptr) {
      continue;
    }

    if (auto name = LanguageName(*tag)) {
      names[flutter::EncodableValue(*tag)] = flutter::EncodableValue(*name);
    }
  }

  result->Success(flutter::EncodableValue(names));
}

}  // namespace locale_names
