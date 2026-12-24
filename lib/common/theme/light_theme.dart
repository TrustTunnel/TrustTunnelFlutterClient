import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/assets/font_families.dart';
import 'package:trusttunnel/common/extensions/theme_extensions.dart';
import 'package:trusttunnel/widgets/custom_icon.dart';

class LightTheme {
  static const _accent = Color(0xFF3972AA);
  static const _accentHover = Color(0xFF336699);
  static const _accentPressed = Color(0xFF2D5986);
  static const _accentDisabled = Color(0x664F8AC4);

  static const _accentAdditional = Color(0xFF4F8AC4);

  static const _blend = Color(0x334F8AC4);
  static const _blendHover = Color(0x4D4F8AC4);
  static const _blendPressed = Color(0x664F8AC4);
  static const _attention = Color(0xFFF08400);
  static const _attentionHover = Color(0xFFE07400);
  static const _attentionPressed = Color(0xFFC76300);
  static const _attentionDisabled = Color(0x80FFA424);
  static const _error = Color(0xFFF44725);
  static const _errorHover = Color(0xFFE7320D);
  static const _errorPressed = Color(0xFFD02C0B);
  static const _errorDisabled = Color(0x80F56447);
  static const _background = Color(0xFFFFFFFF);
  static const _backgroundHover = Color(0xFFF6F7F9);
  static const _backgroundPressed = Color(0xFFE6EAEF);

  static const _neutralBlend = Color(0x1A30353B);

  static const _backgroundAdditional = Color(0xFFF6F7F9);
  static const _backgroundElevated = Color(0xFFFFFFFF);
  static const _backgroundSystem = Color(0xFFE6EAEF);
  static const _backgroundSystemHover = Color(0xFFD1D8E0);
  static const _backgroundSystemPressed = Color(0xFFBFC8D4);
  static const _neutralLight = Color(0xFF9AA8B8);
  static const _neutralLightHover = Color(0xFF8997A9);
  static const _neutralLightPressed = Color(0xFF74869C);
  static const _neutralLightDisabled = Color(0x3330353B);
  static const _neutralDark = Color(0xFF74869C);
  static const _neutralDarkHover = Color(0xFF5C6E84);
  static const _neutralDarkPressed = Color(0xFF465567);
  static const _neutralDarkDisabled = Color(0x4D30353B);
  static const _neutralBlack = Color(0xFF333E4C);
  static const _neutralBlackHover = Color(0xFF242D38);
  static const _neutralBlackPressed = Color(0xFF1A2028);
  static const _neutralBlackDisabled = Color(0x6630353B);
  static const _specialStaticWhite = Color(0xFFFFFFFF);
  static const _specialStaticWhiteHover = Color(0xFFF6F7F9);
  static const _specialStaticWhitePressed = Color(0xFFE6EAEF);
  static const _specialStaticWhiteDisabled = Color(0x80FFFFFF);
  static const _dumInputDecorationIdleColor = Color(0xFF73859D);

  // System colors
  static const _transparent = Colors.transparent;

  static const _macOSSystemTitleBarBackground = Color(0xFFFFFFFF);
  static const _macOSSystemTitleBarTitle = Color(0xFF3D3D3D);

  static const _windowsSystemTitleBarBackground = Color(0xFFE6EAEF);
  static const _windowsSystemTitleBarTitle = Color(0xFF3D3D3D);
  static const _windowsSystemTitleBarCloseButtonBackgroundHover = Color(0xFFE81123);
  static const _windowsSystemTitleBarCloseButtonBackgroundPressed = Color(0xFFC50F1F);
  static const _windowsSystemTitleBarCloseButtonForeground = Color(0xFFFFFFFF);
  static const _windowsSystemTitleBarTitleInactive = Color(0x993D3D3D);
  static const _windowsSystemTitleBarButtonBackgroundHover = Color(0x14000000);
  static const _windowsSystemTitleBarButtonBackgroundPressed = Color(0x29000000);

  // Legacy colors
  static const _primary1 = Color(0xFF67B279);
  static const _primary2 = Color(0xFF5B9F6B);
  static const _primary3 = Color(0xFF4E8C5D);
  static const _primary4 = Color(0xFFA2D0AD);
  static const _blend1 = Color(0xFFD9ECDE);
  static const _blend2 = Color(0xFFBEDFC6);
  static const _blend3 = Color(0xFFA2D0AD);
  static const _orange1 = Color(0xFFD58500);
  static const _orange2 = Color(0xFFC77901);
  static const _orange3 = Color(0xFFB76C01);
  static const _orange4 = Color(0xFFE5B460);
  static const _red1 = Color(0xFFE9653A);
  static const _red2 = Color(0xFFE75727);
  static const _red3 = Color(0xFFDC4918);
  static const _red4 = Color(0xFFEF9071);
  static const _background1 = Color(0xFFFFFFFF);
  static const _background2 = Color(0xFFF6F6F6);
  static const _background3 = Color(0xFFE4E4E4);
  static const _gray1 = Color(0xFFA4A4A4);
  static const _gray2 = Color(0xFF7F7F7F);
  static const _gray3 = Color(0xFF5B5B5B);
  static const _gray4 = Color(0xFFE4E4E4);
  static const _contrast1 = Color(0xFF3D3D3D);
  static const _contrast2 = Color(0xFF5B5B5B);
  static const _contrast3 = Color(0xFF7F7F7F);
  static const _contrast4 = Color(0xFFA4A4A4);
  static const _staticBlack1 = Color(0xFF0A0A0A);
  static const _staticBlack2 = Color(0xFF1F1F1F);
  static const _staticBlack3 = Color(0xFF3D3D3D);
  static const _staticWhite = Color(0xFFF6F6F6);
  static const _purple1 = Color(0xFFA870B2);
  static const _purple2 = Color(0xFF9F61AA);
  static const _purple3 = Color(0xFF92549C);
  static const _purple4 = Color(0xFFC096C7);

  // New colors (Colors and styles Library)
  static const _accentMainDefault = Color(0xFF3972AA);

  late final appSystemUiOverlayStyle = const SystemUiOverlayStyle(
    statusBarColor: _background,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemStatusBarContrastEnforced: false,
  );

  late final _scrollbarTheme = ScrollbarThemeData(
    thumbVisibility: WidgetStateProperty.all<bool>(true),
    thumbColor: WidgetStateProperty.all<Color>(
      _neutralLight.withValues(
        alpha: 0.5,
      ),
    ),
    mainAxisMargin: 12,
    crossAxisMargin: 4,
    thickness: const WidgetStatePropertyAll(4),
    radius: const Radius.circular(100),
  );

  late final _customColors = const CustomColors(
    accent: _accent,
    accentHover: _accentHover,
    accentPressed: _accentPressed,
    accentDisabled: _accentDisabled,
    blend: _blend,
    blendHover: _blendHover,
    blendPressed: _blendPressed,
    attention: _attention,
    attentionHover: _attentionHover,
    attentionPressed: _attentionPressed,
    attentionDisabled: _attentionDisabled,
    error: _error,
    errorHover: _errorHover,
    errorPressed: _errorPressed,
    errorDisabled: _errorDisabled,
    background: _background,
    backgroundAdditional: _backgroundAdditional,
    backgroundElevated: _backgroundElevated,
    backgroundSystem: _backgroundSystem,
    backgroundSystemHover: _backgroundSystemHover,
    backgroundSystemPressed: _backgroundSystemPressed,
    neutralLight: _neutralLight,
    neutralLightHover: _neutralLightHover,
    neutralLightPressed: _neutralLightPressed,
    neutralLightDisabled: _neutralLightDisabled,
    neutralBlack: _neutralBlack,
    neutralBlackHover: _neutralBlackHover,
    neutralBlackPressed: _neutralBlackPressed,
    neutralBlackDisabled: _neutralBlackDisabled,
    neutralDark: _neutralDark,
    neutralDarkHover: _neutralDarkHover,
    neutralDarkPressed: _neutralDarkPressed,
    neutralDarkDisabled: _neutralDarkDisabled,
    specialStaticWhite: _specialStaticWhite,
    specialStaticWhiteHover: _specialStaticWhiteHover,
    specialStaticWhitePressed: _specialStaticWhitePressed,
    specialStaticWhiteDisabled: _specialStaticWhiteDisabled,
    transparent: _transparent,
    macOSSystemTitleBarBackground: _macOSSystemTitleBarBackground,
    macOSSystemTitleBarTitle: _macOSSystemTitleBarTitle,
    windowsSystemTitleBarBackground: _windowsSystemTitleBarBackground,
    windowsSystemTitleBarTitle: _windowsSystemTitleBarTitle,
    windowsSystemTitleBarTitleInactive: _windowsSystemTitleBarTitleInactive,
    windowsSystemTitleBarButtonBackgroundHover: _windowsSystemTitleBarButtonBackgroundHover,
    windowsSystemTitleBarButtonBackgroundPressed: _windowsSystemTitleBarButtonBackgroundPressed,
    windowsSystemTitleBarCloseButtonBackgroundHover: _windowsSystemTitleBarCloseButtonBackgroundHover,
    windowsSystemTitleBarCloseButtonBackgroundPressed: _windowsSystemTitleBarCloseButtonBackgroundPressed,
    windowsSystemTitleBarCloseButtonForeground: _windowsSystemTitleBarCloseButtonForeground,
    primary1: _primary1,
    primary2: _primary2,
    primary3: _primary3,
    primary4: _primary4,
    blend1: _blend1,
    blend2: _blend2,
    blend3: _blend3,
    orange1: _orange1,
    orange2: _orange2,
    orange3: _orange3,
    orange4: _orange4,
    red1: _red1,
    red2: _red2,
    red3: _red3,
    red4: _red4,
    background1: _background1,
    background2: _background2,
    background3: _background3,
    gray1: _gray1,
    gray2: _gray2,
    gray3: _gray3,
    gray4: _gray4,
    contrast1: _contrast1,
    contrast2: _contrast2,
    contrast3: _contrast3,
    contrast4: _contrast4,
    staticBlack1: _staticBlack1,
    staticBlack2: _staticBlack2,
    staticBlack3: _staticBlack3,
    staticWhite: _staticWhite,
    purple1: _purple1,
    purple2: _purple2,
    purple3: _purple3,
    purple4: _purple4,
    accentMainDefault: _accentMainDefault,
  );

  late final _colorScheme = ColorScheme.fromSeed(
    seedColor: _accent,
  );

  late final _checkboxThemeData = CheckboxThemeData(
    fillColor: WidgetStateProperty.resolveWith(
      (states) {
        if (states.contains(WidgetState.selected) && !states.contains(WidgetState.disabled)) return _accent;
        if (states.contains(WidgetState.selected) && states.contains(WidgetState.disabled)) return _accentDisabled;

        return null;
      },
    ),
    checkColor: WidgetStateProperty.all(_specialStaticWhite),
    side: WidgetStateBorderSide.resolveWith(
      (states) {
        if (!states.contains(WidgetState.selected) && !states.contains(WidgetState.disabled)) {
          return const BorderSide(width: 2, color: _neutralLight);
        }
        if (!states.contains(WidgetState.selected) && states.contains(WidgetState.disabled)) {
          return const BorderSide(width: 2, color: _neutralLightDisabled);
        }

        return null;
      },
    ),
    overlayColor: WidgetStateProperty.resolveWith(
      (states) {
        if (states.contains(WidgetState.pressed)) return _accentPressed.withValues(alpha: 0.2);

        if (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)) return _backgroundSystem;

        return _transparent;
      },
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(2.0),
    ),
  );

  late final _iconButtonThemeData = IconButtonThemeData(
    style: ButtonStyle(
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadiusGeometry.all(
            Radius.circular(
              4.0,
            ),
          ),
        ),
      ),
      foregroundColor: const WidgetStatePropertyAll(
        _specialStaticWhite,
      ),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) {
          if (states.contains(WidgetState.pressed) || states.contains(WidgetState.focused)) return _backgroundHover;
          if (states.contains(WidgetState.hovered)) return _backgroundPressed;

          return null;
        },
      ),
      mouseCursor: WidgetStateProperty.resolveWith(
        (states) {
          if (states.contains(WidgetState.disabled)) return SystemMouseCursors.basic;

          return null;
        },
      ),
      padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
      iconSize: const WidgetStatePropertyAll(24),
    ),
  );

  late final _radioThemeData = RadioThemeData(
    fillColor: WidgetStateProperty.resolveWith(
      (states) {
        if (states.contains(WidgetState.disabled)) return _neutralBlack.withValues(alpha: 0.38);
        if (states.contains(WidgetState.selected)) return _accent;

        return _neutralBlack;
      },
    ),
    overlayColor: WidgetStateProperty.resolveWith(
      (states) {
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused) ||
            states.contains(WidgetState.pressed))
          return _backgroundSystem;

        return _transparent;
      },
    ),
  );

  late final _floatingActionButtonThemeData = FloatingActionButtonThemeData(
    backgroundColor: _accent,
    extendedTextStyle: _textTheme.labelLarge?.copyWith(color: _specialStaticWhite),
    foregroundColor: _specialStaticWhite,
    iconSize: 24,
    extendedSizeConstraints: const BoxConstraints(minHeight: 56),
    smallSizeConstraints: const BoxConstraints(minHeight: 40, minWidth: 40),
    sizeConstraints: const BoxConstraints(minHeight: 56, minWidth: 56),
    largeSizeConstraints: const BoxConstraints(minHeight: 96, minWidth: 96),
    focusColor: _accentHover,
    hoverColor: _accentHover,
    splashColor: _accentPressed,
    hoverElevation: 4,
    elevation: 3,
    focusElevation: 3,
    disabledElevation: 3,
    highlightElevation: 3,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
  );

  late final _switchThemeData = SwitchThemeData(
    trackColor: WidgetStateProperty.resolveWith(
      (states) {
        if (states.contains(WidgetState.selected)) return _accentMainDefault;

        return _background2;
      },
    ),
    thumbColor: WidgetStateProperty.resolveWith(
      (states) {
        if (states.contains(WidgetState.selected)) return _staticWhite;
        if (states.contains(WidgetState.disabled)) return _contrast4;

        return _contrast1;
      },
    ),
    overlayColor: const WidgetStatePropertyAll(_transparent),
    trackOutlineWidth: WidgetStateProperty.resolveWith(
      (states) {
        if (!states.contains(WidgetState.selected)) return 2;

        return 0;
      },
    ),
    trackOutlineColor: WidgetStateProperty.resolveWith(
      (states) {
        if (states.contains(WidgetState.selected)) return null;

        if (states.contains(WidgetState.disabled)) return _gray1;

        return _contrast1;
      },
    ),
  );

  late final _snackBarThemeData = SnackBarThemeData(
    backgroundColor: _neutralBlack,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(4),
    ),
    behavior: SnackBarBehavior.floating,
    elevation: 3,
    contentTextStyle: _textTheme.bodyMedium?.copyWith(color: _specialStaticWhite),
    actionTextColor: _accentAdditional,
    closeIconColor: _specialStaticWhite,
  );

  late final _badgeThemeData = BadgeThemeData(
    textColor: _specialStaticWhite,
    textStyle: _textTheme.labelSmall,
    backgroundColor: _error,
    smallSize: 6,
    largeSize: 16,
    padding: const EdgeInsets.symmetric(horizontal: 4),
  );

  late final _windowsCaptionButtonStyle = ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.pressed)) {
        return _windowsSystemTitleBarButtonBackgroundPressed;
      }
      if (states.contains(WidgetState.hovered)) {
        return _windowsSystemTitleBarButtonBackgroundHover;
      }

      return _transparent;
    }),
    foregroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) {
        return _windowsSystemTitleBarTitleInactive;
      }

      return _windowsSystemTitleBarTitle;
    }),
  );

  late final _customWindowsCaptionButtonTheme = CustomWindowsCaptionButtonTheme(
    regular: _windowsCaptionButtonStyle,
    close: _windowsCaptionButtonStyle.copyWith(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return _windowsSystemTitleBarCloseButtonBackgroundPressed;
        }
        if (states.contains(WidgetState.hovered)) {
          return _windowsSystemTitleBarCloseButtonBackgroundHover;
        }

        return _transparent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) {
          return _windowsSystemTitleBarCloseButtonForeground;
        }

        return _windowsCaptionButtonStyle.foregroundColor?.resolve(states);
      }),
    ),
    focusBorderColor: _windowsSystemTitleBarTitle,
  );

  late final _customFilledButtonTheme = CustomFilledButtonTheme(
    danger: FilledButtonThemeData(
      style: _filledButtonTheme.style?.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) {
            if (states.contains(WidgetState.disabled)) return _error.withValues(alpha: 0.5);

            return _error;
          },
        ),
        overlayColor: WidgetStateProperty.resolveWith(
          (states) {
            if (states.contains(WidgetState.pressed)) return _errorPressed;
            if (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)) return _errorHover;

            return null;
          },
        ),
      ),
    ),
    attention: FilledButtonThemeData(
      style: _filledButtonTheme.style?.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) {
            if (states.contains(WidgetState.disabled)) return _attention.withValues(alpha: 0.5);

            return _attention;
          },
        ),
        overlayColor: WidgetStateProperty.resolveWith(
          (states) {
            if (states.contains(WidgetState.pressed)) return _attentionPressed;
            if (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)) return _attentionHover;

            return null;
          },
        ),
      ),
    ),
    iconButton: FilledButtonThemeData(
      style: _filledButtonTheme.style?.copyWith(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.only(top: 10, bottom: 10, left: 16, right: 24),
        ),
      ),
    ),
  );

  late final _customElevatedButtonTheme = CustomElevatedButtonTheme(
    iconButton: ElevatedButtonThemeData(
      style: _filledButtonTheme.style?.copyWith(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.only(top: 10, bottom: 10, left: 16, right: 24),
        ),
      ),
    ),
  );

  late final _customOutlinedButtonTheme = CustomOutlinedButtonTheme(
    iconButton: OutlinedButtonThemeData(
      style: _outlinedButtonThemeData.style?.copyWith(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.only(top: 10, bottom: 10, left: 16, right: 24),
        ),
      ),
    ),
  );

  late final _customTextButtonTheme = CustomTextButtonTheme(
    danger: TextButtonThemeData(
      style: _textButtonThemeData.style?.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) {
            if (states.contains(WidgetState.disabled)) return _errorDisabled.withValues(alpha: 0.5);

            return _error;
          },
        ),
      ),
    ),
    attention: TextButtonThemeData(
      style: _textButtonThemeData.style?.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) {
            if (states.contains(WidgetState.disabled)) return _attentionDisabled.withValues(alpha: 0.5);

            return _attention;
          },
        ),
      ),
    ),
    success: TextButtonThemeData(
      style: _textButtonThemeData.style?.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) {
            if (states.contains(WidgetState.disabled)) return _accentDisabled.withValues(alpha: 0.5);

            return _accent;
          },
        ),
      ),
    ),
    iconButton: _textButtonThemeData,
  );

  late final _elevatedButtonTheme = ElevatedButtonThemeData(
    style: _filledButtonTheme.style,
  );

  late final _filledButtonTheme = FilledButtonThemeData(
    style: ButtonStyle(
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(100),
        ),
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) {
          if (states.contains(WidgetState.disabled)) return _accentDisabled.withValues(alpha: 0.4);

          return _accent;
        },
      ),
      foregroundColor: const WidgetStatePropertyAll(_specialStaticWhite),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) {
          if (states.contains(WidgetState.pressed)) return _accentPressed;
          if (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)) return _accentHover;

          return null;
        },
      ),
      textStyle: WidgetStatePropertyAll(_textTheme.labelLarge),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      ),
      iconSize: const WidgetStatePropertyAll(18),
      minimumSize: WidgetStatePropertyAll(
        Size(_buttonTheme.minWidth, _buttonTheme.height),
      ),
      visualDensity: VisualDensity.standard,
    ),
  );

  late final _outlinedButtonThemeData = OutlinedButtonThemeData(
    style: _filledButtonTheme.style?.copyWith(
      backgroundColor: const WidgetStatePropertyAll(_transparent),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) {
          if (states.contains(WidgetState.disabled)) return _neutralLight;

          return _neutralBlack;
        },
      ),
      shape: WidgetStateProperty.resolveWith(
        (states) {
          final Color borderColor;

          if (states.contains(WidgetState.disabled)) {
            borderColor = _neutralLight;
          } else {
            borderColor = _neutralBlack;
          }

          return StadiumBorder(
            side: BorderSide(
              color: borderColor,
            ),
          );
        },
      ),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) {
          if (states.contains(WidgetState.pressed)) return _backgroundPressed;
          if (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)) return _backgroundHover;

          return null;
        },
      ),
    ),
  );

  late final _textButtonThemeData = TextButtonThemeData(
    style: _filledButtonTheme.style?.copyWith(
      backgroundColor: const WidgetStatePropertyAll(_transparent),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) {
          if (states.contains(WidgetState.disabled)) return _neutralLight;

          return _neutralBlack;
        },
      ),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) {
          if (states.contains(WidgetState.pressed)) return _backgroundPressed;
          if (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)) return _backgroundHover;

          return _transparent;
        },
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      textStyle: WidgetStatePropertyAll(
        _textTheme.labelLarge,
      ),
    ),
  );

  late final _appBarTheme = AppBarTheme(
    backgroundColor: _transparent,
    surfaceTintColor: _transparent,
    shadowColor: _transparent,
    systemOverlayStyle: appSystemUiOverlayStyle,
    elevation: 0,
    scrolledUnderElevation: 0,
    titleTextStyle: _textTheme.titleLarge,
    centerTitle: true,
    foregroundColor: _neutralBlack,
  );

  late final _navigationBarThemeData = const NavigationBarThemeData(
    backgroundColor: _backgroundSystem,
    indicatorColor: _blendHover,
  );

  late final _popupMenuThemeData = PopupMenuThemeData(
    color: _background,
    position: PopupMenuPosition.under,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(4.0),
    ),
    surfaceTintColor: _background,

    elevation: 2,
    textStyle: _textTheme.bodyLarge?.copyWith(
      color: _neutralBlack,
    ),
  );

  late final _menuButtonThemeData = MenuButtonThemeData(
    style: _textButtonThemeData.style?.copyWith(
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
      ),
      textStyle: WidgetStatePropertyAll(_textTheme.bodyLarge),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) {
          if (states.contains(WidgetState.disabled)) return _transparent;
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused) ||
              states.contains(WidgetState.selected))
            return _backgroundSystemHover;
          if (states.contains(WidgetState.pressed)) return _backgroundSystemPressed;

          return null;
        },
      ),
    ),
  );

  late final _menuBarThemeData = const MenuBarThemeData(
    style: MenuStyle(
      backgroundColor: WidgetStatePropertyAll(_background),
      surfaceTintColor: WidgetStatePropertyAll(_transparent),
    ),
  );

  late final _dropdownMenuThemeData = DropdownMenuThemeData(
    textStyle: _textTheme.bodyLarge,
    inputDecorationTheme: _inputDecorationTheme,
    menuStyle: const MenuStyle(
      backgroundColor: WidgetStatePropertyAll(_background),
      surfaceTintColor: WidgetStatePropertyAll(_transparent),
      visualDensity: VisualDensity.standard,
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(vertical: 8),
      ),
    ),
  );

  late final _menuThemeData = const MenuThemeData(
    style: MenuStyle(
      backgroundColor: WidgetStatePropertyAll(_background),
      surfaceTintColor: WidgetStatePropertyAll(_transparent),
    ),
  );

  late final _progressIndicatorThemeData = ProgressIndicatorThemeData(
    color: _accent,
    circularTrackColor: _blend.withValues(alpha: 0.2),
    linearTrackColor: _blend.withValues(alpha: 0.2),
    linearMinHeight: 4,
  );

  /// The style of text fields and dropdown fields.
  ///
  /// Flutter paints floating labels at 75% of their configured size ([InputDecoration.floatingLabelStyle]).
  /// This theme compensates for that scale so the labels match `bodySmall` (in custom floatingLabelStyle).
  late final _inputDecorationTheme = InputDecorationTheme(
    filled: true,
    disabledBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: _neutralDarkDisabled.withValues(
          alpha: 0.3,
        ),
      ),
    ),
    errorBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: _error),
    ),
    enabledBorder: const OutlineInputBorder(
      borderSide: BorderSide(
        color: _dumInputDecorationIdleColor,
      ),
    ),
    focusedBorder: const OutlineInputBorder(
      borderSide: BorderSide(
        color: _neutralDark,
        width: 3,
      ),
    ),
    focusedErrorBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: _error, width: 3),
    ),
    outlineBorder: const BorderSide(
      color: _dumInputDecorationIdleColor,
    ),
    border: const OutlineInputBorder(
      borderSide: BorderSide(
        color: _dumInputDecorationIdleColor,
      ),
    ),
    floatingLabelStyle: WidgetStateTextStyle.resolveWith(
      (states) {
        const floatingLabelScale = 0.75;
        final bodySmallTextStyle = _textTheme.bodySmall!;
        final textStyle = bodySmallTextStyle.copyWith(
          fontSize: bodySmallTextStyle.fontSize! / floatingLabelScale,
          letterSpacing: bodySmallTextStyle.letterSpacing! / floatingLabelScale,
        );

        if (states.contains(WidgetState.disabled)) {
          return textStyle.copyWith(color: _neutralBlackDisabled.withValues(alpha: 0.4));
        }

        if (states.contains(WidgetState.error)) {
          return textStyle.copyWith(color: _error);
        }

        return textStyle;
      },
    ),
    labelStyle: WidgetStateTextStyle.resolveWith(
      (states) {
        if (states.contains(WidgetState.disabled)) {
          return _textTheme.bodySmall!.copyWith(color: _neutralBlackDisabled.withValues(alpha: 0.3));
        }

        if (states.contains(WidgetState.error)) {
          return _textTheme.bodySmall!.copyWith(color: _error);
        }

        return _textTheme.bodySmall!;
      },
    ),
    alignLabelWithHint: true,
    hoverColor: _backgroundSystem,
    fillColor: _transparent,
    iconColor: _neutralBlack,

    prefixIconColor: WidgetStateColor.resolveWith(
      (states) {
        if (states.contains(WidgetState.disabled)) {
          return _neutralBlackDisabled;
        }

        return _neutralBlack;
      },
    ),
    suffixIconColor: WidgetStateColor.resolveWith(
      (states) {
        if (states.contains(WidgetState.disabled)) {
          return _neutralBlackDisabled;
        }

        if (states.contains(WidgetState.error)) {
          return _error;
        }

        return _neutralBlack;
      },
    ),
    errorStyle: _textTheme.bodySmall?.copyWith(color: _error),
    hintStyle: WidgetStateTextStyle.resolveWith(
      (states) {
        final Color textColor;
        if (states.contains(WidgetState.disabled)) {
          textColor = _neutralDarkDisabled.withValues(alpha: 0.4);
        } else {
          textColor = _dumInputDecorationIdleColor;
        }

        return _textTheme.bodyLarge!.copyWith(color: textColor);
      },
    ),
    helperStyle: WidgetStateTextStyle.resolveWith(
      (states) {
        if (states.contains(WidgetState.disabled)) {
          return _textTheme.bodySmall!.copyWith(color: _neutralBlackDisabled.withValues(alpha: 0.3));
        }

        if (states.contains(WidgetState.error)) {
          return _textTheme.bodySmall!.copyWith(color: _error);
        }

        return _textTheme.bodySmall!;
      },
    ),
    counterStyle: WidgetStateTextStyle.resolveWith((states) => _textTheme.bodySmall!),
    contentPadding: const EdgeInsets.only(top: 16, bottom: 16, left: 16),
    floatingLabelBehavior: FloatingLabelBehavior.always,
    focusColor: _transparent,
  );

  late final _textSelectionTheme = TextSelectionThemeData(
    cursorColor: WidgetStateColor.resolveWith(
      (states) {
        if (states.contains(WidgetState.error)) {
          return _error;
        }

        return _neutralBlack;
      },
    ),
    selectionColor: _blend,
    selectionHandleColor: _accent,
  );

  late final _dividerThemeData = const DividerThemeData(
    color: _neutralBlend,
    space: 1,
  );

  late final _iconThemeData = const IconThemeData(
    size: 24,
    color: _neutralBlack,
  );

  late final _navigationRailThemeData = NavigationRailThemeData(
    indicatorColor: _blend.withValues(alpha: 0.2),
    unselectedLabelTextStyle: _textTheme.labelMedium,
    selectedLabelTextStyle: _textTheme.labelMedium,
    backgroundColor: _backgroundSystem,
  );

  late final _actionIconThemeData = ActionIconThemeData(
    closeButtonIconBuilder: (context) => CustomIcon.medium(
      icon: AssetIcons.close,
      color: _neutralBlack,
    ),
    backButtonIconBuilder: (context) => CustomIcon.medium(
      icon: AssetIcons.arrowBack,
      color: _neutralBlack,
    ),
  );

  late final _listTileThemeData = ListTileThemeData(
    contentPadding: const EdgeInsets.all(16),
    titleTextStyle: _textTheme.titleSmall,
    subtitleTextStyle: _textTheme.bodyMedium?.copyWith(color: _neutralLight),
  );

  late final _customDropdownMenuTheme = CustomDropdownMenuTheme(
    enabled: _dropdownMenuThemeData,
    disabled: _dropdownMenuThemeData.copyWith(
      textStyle: _dropdownMenuThemeData.textStyle?.copyWith(
        color: _neutralBlackDisabled.withValues(alpha: 0.4),
      ),
    ),
  );

  late final _tabBarTheme = TabBarThemeData(
    labelColor: _accent,
    unselectedLabelColor: _neutralBlack,
    indicatorColor: _accent,
    labelPadding: const EdgeInsets.symmetric(
      vertical: 12,
      horizontal: 16,
    ),
    labelStyle: _textTheme.titleSmall,
  );

  late final _dialogTheme = DialogThemeData(
    // TODO: investigate why this color is used and if it's correct
    barrierColor: Colors.black54,
    backgroundColor: _background,
    surfaceTintColor: _transparent,
    titleTextStyle: _textTheme.headlineSmall,
    contentTextStyle: _textTheme.bodyMedium,
    iconColor: _accent,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(28.0),
      ),
    ),
  );

  final _textTheme = const TextTheme(
    displayLarge: TextStyle(
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 57,
      letterSpacing: -0.25,
      height: 1.12,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    displayMedium: TextStyle(
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 45,
      height: 1.15,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    displaySmall: TextStyle(
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 36,
      height: 1.22,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    headlineLarge: TextStyle(
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 32,
      height: 1.25,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    headlineMedium: TextStyle(
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 28,
      height: 1.28,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    headlineSmall: TextStyle(
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 24,
      height: 1.33,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    titleLarge: TextStyle(
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 22,
      height: 1.27,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    titleMedium: TextStyle(
      fontWeight: FontWeight.w500,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 16,
      letterSpacing: 0.15,
      height: 1.5,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    titleSmall: TextStyle(
      fontWeight: FontWeight.w500,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 14,
      letterSpacing: 0.1,
      height: 1.42,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    labelLarge: TextStyle(
      fontWeight: FontWeight.w500,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 14,
      letterSpacing: 0.1,
      height: 1.42,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    labelMedium: TextStyle(
      fontWeight: FontWeight.w500,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 12,
      letterSpacing: 0.5,
      height: 1.33,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    labelSmall: TextStyle(
      fontWeight: FontWeight.w500,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 11,
      letterSpacing: 0.5,
      height: 1.45,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    bodyLarge: TextStyle(
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 16,
      letterSpacing: 0.5,
      height: 1.5,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    bodyMedium: TextStyle(
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 14,
      letterSpacing: 0.25,
      height: 1.42,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
    bodySmall: TextStyle(
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      color: _neutralBlack,
      fontSize: 12,
      letterSpacing: 0.4,
      height: 1.33,
      fontFamily: FontFamilies.roboto,
      leadingDistribution: TextLeadingDistribution.even,
    ),
  );

  final _buttonTheme = const ButtonThemeData(
    minWidth: 70,
    height: 40,
  );

  final _customFilledIconButtonTheme = CustomFilledIconButtonTheme(
    iconButton: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(_specialStaticWhite),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) {
            if (states.contains(WidgetState.selected)) {
              return _accent;
            }

            return _neutralDark;
          },
        ),
      ),
    ),
    iconButtonInProgress: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: const WidgetStatePropertyAll(_specialStaticWhite),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) {
            if (states.contains(WidgetState.selected)) {
              return _accent;
            }

            return _neutralDark;
          },
        ),
      ),
    ),
  );

  final _customMissSpelledTextTheme = const CustomMissSpelledTextTheme(
    missSpelledStyle: TextStyle(
      decorationColor: _error,
      decoration: TextDecoration.underline,
      decorationStyle: TextDecorationStyle.wavy,
      decorationThickness: 2,
    ),
  );

  ThemeData get data => ThemeData(
    // GENERAL CONFIGURATION
    useMaterial3: true,
    extensions: [
      _customColors,
      _customWindowsCaptionButtonTheme,
      _customFilledButtonTheme,
      _customElevatedButtonTheme,
      _customOutlinedButtonTheme,
      _customTextButtonTheme,
      _customDropdownMenuTheme,
      _customFilledIconButtonTheme,
      _customMissSpelledTextTheme,
    ],

    // COLOR
    scaffoldBackgroundColor: _background,
    brightness: Brightness.light,
    primaryColor: _accent,
    colorScheme: _colorScheme,
    hoverColor: _transparent,
    focusColor: _transparent,

    // TYPOGRAPHY & ICONOGRAPHY
    textTheme: _textTheme,
    fontFamily: FontFamilies.roboto,
    iconTheme: _iconThemeData,
    textSelectionTheme: _textSelectionTheme,

    // COMPONENT THEMES
    checkboxTheme: _checkboxThemeData,
    iconButtonTheme: _iconButtonThemeData,
    radioTheme: _radioThemeData,
    floatingActionButtonTheme: _floatingActionButtonThemeData,
    switchTheme: _switchThemeData,
    snackBarTheme: _snackBarThemeData,
    badgeTheme: _badgeThemeData,
    elevatedButtonTheme: _elevatedButtonTheme,
    filledButtonTheme: _filledButtonTheme,
    outlinedButtonTheme: _outlinedButtonThemeData,
    textButtonTheme: _textButtonThemeData,
    dialogTheme: _dialogTheme,
    menuButtonTheme: _menuButtonThemeData,
    menuBarTheme: _menuBarThemeData,
    dropdownMenuTheme: _dropdownMenuThemeData,
    menuTheme: _menuThemeData,
    popupMenuTheme: _popupMenuThemeData,
    navigationBarTheme: _navigationBarThemeData,
    appBarTheme: _appBarTheme,
    progressIndicatorTheme: _progressIndicatorThemeData,
    inputDecorationTheme: _inputDecorationTheme,
    dividerTheme: _dividerThemeData,
    navigationRailTheme: _navigationRailThemeData,
    actionIconTheme: _actionIconThemeData,
    listTileTheme: _listTileThemeData,
    buttonTheme: _buttonTheme,
    tabBarTheme: _tabBarTheme,

    scrollbarTheme: _scrollbarTheme,
  );
}
