# locale_names

Internal Flutter plugin that returns language names from the operating system.

Supported platforms: Android, iOS, macOS, Windows.

Names are returned exactly as the platform reports them, for example
`français` or `українська`; callers are responsible for capitalization.

## Usage

```dart
final names = await const LocaleNames().getLanguageNames(['uk', 'fr']);
// {'uk': 'українська', 'fr': 'français'}
```
