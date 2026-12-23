# locale_names

Internal Flutter plugin that returns language names from the operating system.

The package provides:

- native language names for arbitrary language tags
- one `trusttunnel/locale_names` method channel shared by all platforms
- native Windows names through `GetLocaleInfoEx`

## Supported platforms

| Platform | Status |
| --- | --- |
| Android | Supported |
| iOS | Supported |
| macOS | Supported |
| Windows | Supported |
| Linux | Not implemented |
| Web | Not implemented |

## Usage

```dart
import 'package:locale_names/locale_names.dart';

final names = await const LocaleNames().getLanguageNames(['uk', 'fr']);
// {'uk': 'українська', 'fr': 'français'}
```

## Notes

- Names are returned exactly as the platform reports them, for example `français` or `українська`;
  callers are responsible for capitalization.
- Tags without a platform name are omitted from the result.
- On platforms without an implementation, `getLanguageNames` throws a `MissingPluginException`.
