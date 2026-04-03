import 'package:flutter/material.dart';

import '../services/language_service.dart';
import 'app_localizations.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageService.localeNotifier,
      builder: (_, locale, child) {
        return PopupMenuButton<Locale>(
          tooltip: t.changeLanguage,
          icon: const Icon(Icons.language),
          onSelected: LanguageService.setLocale,
          itemBuilder: (_) => LanguageService.supportedLocales
              .map(
                (loc) => PopupMenuItem<Locale>(
                  value: loc,
                  child: Row(
                    children: [
                      if (loc.languageCode == locale.languageCode)
                        const Icon(Icons.check, size: 16),
                      if (loc.languageCode == locale.languageCode)
                        const SizedBox(width: 6),
                      Text(_languageName(loc.languageCode, t)),
                    ],
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  String _languageName(String code, AppLocalizations t) {
    switch (code) {
      case 'ru':
        return t.languageRussian;
      case 'tk':
        return t.languageTurkmen;
      case 'en':
      default:
        return t.languageEnglish;
    }
  }
}
