// Shared interface translations and saved UI language; never changes the sample language.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UiLanguage extends ChangeNotifier {
  static final instance = UiLanguage();
  String code = 'en';
  final Map<String, Map<String, dynamic>> _catalog = {};
  String _key(String text) => text
      .replaceAll(RegExp('[‘’]'), "'")
      .replaceAll(RegExp('[–—]'), '-')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
  Future<void> load() async {
    final data =
        jsonDecode(await rootBundle.loadString('shared/translations.json'))
            as Map<String, dynamic>;
    for (final entry in data.entries) {
      _catalog[_key(entry.key)] = Map<String, dynamic>.from(entry.value as Map);
    }
    try {
      final saved = await SharedPreferencesAsync().getString('ui_language');
      if (['en', 'he', 'ar'].contains(saved)) code = saved!;
    } on Exception catch (_) {
      /* Private browsing may block preferences. */
    }
  }

  Future<void> select(String value) async {
    if (!['en', 'he', 'ar'].contains(value) || value == code) return;
    code = value;
    notifyListeners();
    try {
      await SharedPreferencesAsync().setString('ui_language', value);
    } on Exception catch (_) {
      /* Selection still works for this session. */
    }
  }

  String text(String value) {
    if (code == 'en') return value;
    final direct = _catalog[_key(value)]?[code] as String?;
    if (direct != null) return direct;
    if (value.contains('\n')) return value.split('\n').map(text).join('\n');
    final numbered = RegExp(r'^(\d+ / )(.*)$').firstMatch(value);
    if (numbered != null) return '${numbered[1]}${text(numbered[2]!)}';
    return value; // Numbers, proper names, and actual handwriting stay unchanged.
  }

  static UiLanguage of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()!.notifier!;
}

class LanguageScope extends InheritedNotifier<UiLanguage> {
  LanguageScope({super.key, required super.child})
    : super(notifier: UiLanguage.instance);
}

// A normal Text widget that rebuilds from the inherited language selection.
class LText extends StatelessWidget {
  const LText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.textDirection,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  @override
  Widget build(BuildContext context) => Text(
    UiLanguage.of(context).text(data),
    style: style,
    textAlign: textAlign,
    textDirection: textDirection,
    maxLines: maxLines,
    overflow: overflow,
    softWrap: softWrap,
  );
}

class InterfaceLanguagePicker extends StatelessWidget {
  const InterfaceLanguagePicker({super.key});
  @override
  Widget build(BuildContext context) {
    final language = UiLanguage.of(context);
    return Tooltip(
      message: language.text('Interface language'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: language.code,
            onChanged: (value) {
              if (value != null) language.select(value);
            },
            items: const [
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(value: 'he', child: Text('עברית')),
              DropdownMenuItem(value: 'ar', child: Text('العربية')),
            ],
          ),
        ),
      ),
    );
  }
}
