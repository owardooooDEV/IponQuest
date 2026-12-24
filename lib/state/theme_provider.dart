import 'package:material_ui/material_ui.dart';

import '../data/repositories/finance_repository.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._repository, {ThemeMode initialMode = ThemeMode.dark})
      : _themeMode = initialMode;

  static const _themeKey = 'theme_mode';

  final FinanceRepository _repository;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  Future<void> load() async {
    final saved = await _repository.getSetting(_themeKey);
    if (saved == 'light') {
      _themeMode = ThemeMode.light;
    } else if (saved == 'dark') {
      _themeMode = ThemeMode.dark;
    } else if (saved == 'system') {
      _themeMode = ThemeMode.system;
    }
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _repository.setSetting(_themeKey, value);
  }

  Future<void> toggleLightDark(Brightness currentBrightness) {
    final nextMode = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    return setThemeMode(nextMode);
  }
}
