import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/theme/app_colors.dart';
import 'package:tutortime/core/theme/app_radius.dart';
import 'package:tutortime/core/theme/app_spacing.dart';
import 'package:tutortime/core/theme/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('light theme uses Material 3 and light brightness', () {
      final theme = AppTheme.light;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, AppColors.backgroundLight);
    });

    test('dark theme uses Material 3 and dark brightness', () {
      final theme = AppTheme.dark;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, AppColors.backgroundDark);
    });

    test('light theme uses the expected brand and surface colors', () {
      final theme = AppTheme.light;
      expect(theme.colorScheme.primary, AppColors.primary);
      expect(theme.colorScheme.secondary, AppColors.secondary);
      expect(theme.cardTheme.color, AppColors.surfaceLight);
    });

    test('dark theme uses the expected brand and surface colors', () {
      final theme = AppTheme.dark;
      expect(theme.colorScheme.primary, AppColors.primaryLight);
      expect(theme.colorScheme.secondary, AppColors.secondaryLight);
      expect(theme.cardTheme.color, AppColors.surfaceDark);
    });

    test('both themes provide typography styles', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        expect(theme.textTheme.headlineLarge, isNotNull);
        expect(theme.textTheme.bodyMedium, isNotNull);
        expect(theme.textTheme.labelLarge, isNotNull);
      }
    });

    test('light and dark app bars use the correct foreground colors', () {
      expect(AppTheme.light.appBarTheme.foregroundColor, AppColors.textPrimary);
      expect(AppTheme.dark.appBarTheme.foregroundColor, AppColors.textOnDark);
    });

    test('both themes configure focused and error input borders', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final inputTheme = theme.inputDecorationTheme;
        expect(inputTheme.focusedBorder, isA<OutlineInputBorder>());
        expect(inputTheme.errorBorder, isA<OutlineInputBorder>());
        expect(inputTheme.enabledBorder, isA<OutlineInputBorder>());
      }
    });

    test('button theme provides at least 48 by 48 touch targets', () {
      final minimumSize =
          AppTheme.light.elevatedButtonTheme.style!.minimumSize!;
      final size = minimumSize.resolve({})!;
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    test('design tokens contain the expected spacing and radius values', () {
      expect(AppSpacing.md, 16);
      expect(AppSpacing.lg, 24);
      expect(AppRadius.md, 12);
      expect(AppRadius.lg, 16);
    });

    test('theme configures consistent card styling', () {
      final cardTheme = AppTheme.light.cardTheme;
      expect(cardTheme.elevation, 1);
      expect(cardTheme.margin, EdgeInsets.zero);
      expect(cardTheme.shape, isA<RoundedRectangleBorder>());
    });

    test('main text colors have readable contrast against their surfaces', () {
      final lightContrast = _contrastRatio(
        AppColors.textPrimary,
        AppColors.backgroundLight,
      );
      final darkContrast = _contrastRatio(
        AppColors.textOnDark,
        AppColors.surfaceDark,
      );
      expect(lightContrast, greaterThanOrEqualTo(4.5));
      expect(darkContrast, greaterThanOrEqualTo(4.5));
    });
  });
}

double _contrastRatio(Color foreground, Color background) {
  final first = foreground.computeLuminance();
  final second = background.computeLuminance();
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}
