import 'package:flutter/material.dart';
import 'package:logger/logger.dart';

class LanguageNotifier with ChangeNotifier {
  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  void changeLanguage(Locale newLocale) {
    Logger().i('Changing language to ${newLocale.languageCode}');
    _locale = newLocale;
    notifyListeners();
  }
}
