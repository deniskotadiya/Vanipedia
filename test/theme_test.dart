import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanipedia_app/theme.dart';

void main() {
  test('AppThemes defines distinct light, dark, and sepia palettes', () {
    final light = AppThemes.light();
    final dark = AppThemes.dark();
    final sepia = AppThemes.sepia();

    expect(light.colorScheme.brightness, Brightness.light);
    expect(dark.colorScheme.brightness, Brightness.dark);
    expect(sepia.scaffoldBackgroundColor, const Color(0xFFF3E8D2));
    expect(light.colorScheme.primary, const Color(0xFFC25922));
    expect(light.scaffoldBackgroundColor, const Color(0xFFFBF7F0));
    expect(dark.scaffoldBackgroundColor, const Color(0xFF161210));
  });
}
