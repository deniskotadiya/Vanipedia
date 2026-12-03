import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeChoice { system, light, dark, sepia }

class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs) {
    final i = _prefs.getInt(_kTheme) ?? 0;
    _choice = (i >= 0 && i < AppThemeChoice.values.length)
        ? AppThemeChoice.values[i]
        : AppThemeChoice.system;
    _fontScale = (_prefs.getDouble(_kFont) ?? 1.0).clamp(0.8, 1.8);
  }

  static const _kTheme = 'theme_choice';
  static const _kFont = 'font_scale';

  final SharedPreferences _prefs;
  late AppThemeChoice _choice;
  late double _fontScale;

  AppThemeChoice get choice => _choice;
  double get fontScale => _fontScale;

  Future<void> setChoice(AppThemeChoice c) async {
    _choice = c;
    notifyListeners();
    await _prefs.setInt(_kTheme, c.index);
  }

  Future<void> setFontScale(double v) async {
    _fontScale = v.clamp(0.8, 1.8);
    notifyListeners();
    await _prefs.setDouble(_kFont, _fontScale);
  }
}
