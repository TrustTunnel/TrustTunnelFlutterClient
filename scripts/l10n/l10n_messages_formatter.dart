import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:args/args.dart';
import 'package:yaml/yaml.dart';

void main(List<String> args) {
  final parser = ArgParser()
    ..addMultiOption(
      'locale',
      abbr: 'l',
      help: 'Comma-separated list of locale codes (e.g. en,ru,zh_CN)',
      valueHelp: 'localeCode',
    );
  late ArgResults parsed;
  try {
    parsed = parser.parse(args);
  } on FormatException catch (e) {
    stderr.writeln('Error: ${e.message}');
  }

  final l10nFile = File('l10n.yaml');
  if (!l10nFile.existsSync()) {
    stderr.writeln('Error: l10n.yaml not found in project root.');
    exit(1);
  }

  late YamlMap config;
  try {
    config = loadYaml(l10nFile.readAsStringSync()) as YamlMap;
  } catch (e) {
    stderr.writeln('Error: Failed to parse l10n.yaml - ${e.toString()}');
    exit(1);
  }

  final outputDir = config['output-dir'] as String?;

  final localesList = parsed['locale'] as List<String>?;
  if (localesList == null || localesList.isEmpty) {
    stderr.writeln('Error: --locale must be provided with at least one code.');
    exit(1);
  }

  final regex = RegExp(r'Intl\.plural\(.*\)');

  const baseName = 'messages';

  for (final locale in localesList) {
    final filePath = '$outputDir/intl/${baseName}_$locale.dart';
    final file = File(filePath);
    if (!file.existsSync()) {
      stderr.writeln('Warning: Localization file for locale "$locale" not found at $filePath. Skipping $locale.');
      continue;
    }
    final fileContent = file.readAsStringSync();

    final parseResult = parseString(content: fileContent, throwIfDiagnostics: false);
    final unit = parseResult.unit;

    final classNodes = unit.declarations.whereType<ClassDeclaration>().toList();
    if (classNodes.isEmpty) {
      stderr.writeln('Error: No class declarations found in $filePath. Skipping $locale.');
      continue;
    }

    final methodsToPatch = <MethodDeclaration>[];
    for (final classNode in classNodes) {
      for (final member in classNode.body.members) {
        if (member is MethodDeclaration && member.isStatic && !member.isGetter) {
          final hasPlural = regex.firstMatch(member.body.toString()) != null;

          if (hasPlural) {
            methodsToPatch.add(member);
          }
        }
      }
    }

    methodsToPatch.sort((a, b) => a.offset.compareTo(b.offset));

    final buffer = StringBuffer();
    var lastOffset = 0;

    for (final method in methodsToPatch) {
      final start = method.body.offset;
      final end = method.end;

      buffer.write(fileContent.substring(lastOffset, start));

      var body = method.body.toString();
      final plural = regex.firstMatch(body)!.group(0)!;
      final counterRegex = RegExp(r'\([a-zA-Z0-9]*');
      final counter = counterRegex.firstMatch(plural)?.group(0)?.substring(1);
      if (counter == null) {
        continue;
      }

      final bracePattern = RegExp(r'\$\{(' + counter + r')\}');

      body = body.replaceAllMapped(bracePattern, (m) {
        final n = m.group(1)!;
        return '\${NumberFormat.decimalPattern("$locale").format($n)}';
      });

      buffer.write(body);

      lastOffset = end;
    }
    buffer.write(fileContent.substring(lastOffset));
    var finalCode = buffer.toString();

    if (!finalCode.contains("import 'package:intl/intl.dart';")) {
      final importPattern = RegExp(r'^(import .+?flutter_localizations.+?;)', multiLine: true);
      if (importPattern.hasMatch(finalCode)) {
        finalCode = finalCode.replaceFirstMapped(
          importPattern,
          (m) => '${m.group(0)}\nimport \'package:intl/intl.dart\';',
        );
      } else {
        finalCode = "import 'package:intl/intl.dart';\n$finalCode";
      }
    }

    try {
      file.writeAsStringSync(finalCode);

      stdout.writeln(
        '  Success: Patched $filePath for $locale – numeric parameters now use NumberFormat.decimalPattern.',
      );
    } catch (e) {
      stderr.writeln('  Error: Failed to write patched file $filePath - ${e.toString()}');
    }
  }

  stdout.writeln('Done.');
}
