import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keys of an ARB file that carry a message (not '@' metadata).
Map<String, String> messages(String path) {
  final raw = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final e in raw.entries)
      if (!e.key.startsWith('@') && e.value is String) e.key: e.value as String,
  };
}

/// Real ICU arguments only: `{name}` and the head of `{name, plural,`.
/// Case bodies such as `one{Marked {n} day}` must not count as arguments,
/// otherwise the English word after `one{` looks like a placeholder.
final _placeholder = RegExp(r'\{(\w+)\}|\{(\w+),\s*\w+\s*,');

Set<String> placeholdersOf(String s) => {
      for (final m in _placeholder.allMatches(s)) (m.group(1) ?? m.group(2))!,
    };

void main() {
  const enPath = 'lib/l10n/app_en.arb';
  const ruPath = 'lib/l10n/app_ru.arb';

  late Map<String, String> en;
  late Map<String, String> ru;

  setUpAll(() {
    en = messages(enPath);
    ru = messages(ruPath);
  });

  test('en and ru define exactly the same message keys', () {
    expect(en.keys.toSet().difference(ru.keys.toSet()), isEmpty,
        reason: 'missing in ru');
    expect(ru.keys.toSet().difference(en.keys.toSet()), isEmpty,
        reason: 'missing in en');
  });

  test('no message is empty', () {
    for (final m in [en, ru]) {
      m.forEach((k, v) => expect(v.trim(), isNotEmpty, reason: k));
    }
  });

  test('placeholders used in en match those used in ru for each key', () {
    for (final k in en.keys) {
      if (!ru.containsKey(k)) continue;
      expect(placeholdersOf(ru[k]!), placeholdersOf(en[k]!), reason: k);
    }
  });

  test('ru plural messages cover one, few, many and other', () {
    final pluralKey = RegExp(r'\{\w+,\s*plural,');
    for (final e in ru.entries) {
      if (!pluralKey.hasMatch(e.value)) continue;
      for (final form in ['one', 'few', 'many', 'other']) {
        expect(RegExp('\\b$form\\s*\\{').hasMatch(e.value), isTrue,
            reason: '${e.key} lacks plural form "$form"');
      }
    }
  });

  test('en plural messages cover one and other', () {
    final pluralKey = RegExp(r'\{\w+,\s*plural,');
    for (final e in en.entries) {
      if (!pluralKey.hasMatch(e.value)) continue;
      expect(RegExp(r'\bone\s*\{').hasMatch(e.value), isTrue, reason: e.key);
      expect(RegExp(r'\bother\s*\{').hasMatch(e.value), isTrue, reason: e.key);
    }
  });

  test('ru does not reuse English text for ordinary messages (heuristic)', () {
    final cyrillic = RegExp('[Ѐ-ӿ]');
    final suspicious = <String>[];
    en.forEach((k, v) {
      final r = ru[k];
      if (r == null) return;
      // Brand name and emoji-only labels are legitimately identical.
      final letters = v.replaceAll(RegExp(r'[^A-Za-z]'), '');
      if (letters.length >= 8 && r == v && !cyrillic.hasMatch(r)) {
        suspicious.add(k);
      }
    });
    expect(suspicious, isEmpty,
        reason: 'ru values identical to en without Cyrillic');
  });
}
