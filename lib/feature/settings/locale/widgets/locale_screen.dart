import 'package:flutter/material.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/locale_type.dart';
import 'package:trusttunnel/feature/settings/locale/extensions/locale_type_display_name_extension.dart';
import 'package:trusttunnel/feature/settings/locale/widgets/scope/locale_scope.dart';
import 'package:trusttunnel/feature/settings/locale/widgets/scope/locale_scope_controller.dart';
import 'package:trusttunnel/widgets/common/custom_radio_list_tile.dart';
import 'package:trusttunnel/widgets/custom_app_bar.dart';
import 'package:trusttunnel/widgets/scaffold_wrapper.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final localeScope = LocaleScope.of(context);

    return ScaffoldWrapper(
      child: Scaffold(
        appBar: CustomAppBar(
          title: context.ln.language,
          centerTitle: true,
          leadingIconType: AppBarLeadingIconType.back,
        ),
        body: ListView.builder(
          itemCount: localeScope.locales.length,
          itemBuilder: (context, index) {
            final locale = localeScope.locales[index];
            final isUnsupportedSystemLocale = locale == LocaleType.system && !localeScope.isSystemLocaleSupported;

            return CustomRadioListTile<LocaleType>.titleWidget(
              titleWidget: Text(
                locale.toDisplayName(context, systemLocaleName: localeScope.systemLocaleName),
                locale: locale != LocaleType.system ? locale.value : null,
              ),
              value: locale,
              subTitle: isUnsupportedSystemLocale ? context.ln.systemLanguageUnsupportedDescription : null,
              groupValue: localeScope.pickedLocale,
              onChanged: (value) => _onLocaleChanged(localeScope, value),
            );
          },
        ),
      ),
    );
  }

  void _onLocaleChanged(LocaleScopeController localeScope, LocaleType? localeType) {
    if (localeType == null || localeType == localeScope.pickedLocale) {
      return;
    }

    localeScope.setLocale(localeType);
  }
}
