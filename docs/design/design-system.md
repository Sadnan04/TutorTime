# TutorTime Design System

## 1. Design direction

TutorTime uses a modern academic visual style designed for a friendly, trustworthy peer-learning experience.

- Primary color: Blue (`#2457C5`) for important actions and navigation.
- Secondary color: Teal (`#0D9488`) for supporting actions and accents.
- Light surfaces: Clean white and soft blue-gray backgrounds.
- Dark surfaces: Deep navy backgrounds with readable light text.
- Components: Rounded corners, subtle borders, consistent spacing, and clear hierarchy.

## 2. Color tokens

All application colors are centralized in `lib/core/theme/app_colors.dart`.

| Token | Hex | Purpose |
|---|---|---|
| primary | `#2457C5` | Main brand color |
| primaryDark | `#173B8C` | Dark primary shade |
| primaryLight | `#91B4FF` | Light primary shade |
| secondary | `#0D9488` | Supporting brand color |
| secondaryDark | `#08756C` | Dark secondary shade |
| secondaryLight | `#65D6C8` | Light secondary shade |
| accent | `#14B8A6` | Accent highlight |
| backgroundLight | `#F6F8FC` | Light page background |
| surfaceLight | `#FFFFFF` | Light cards and surfaces |
| backgroundDark | `#101827` | Dark page background |
| surfaceDark | `#1B2638` | Dark cards and surfaces |
| textPrimary | `#172033` | Primary text |
| textSecondary | `#64748B` | Secondary text |
| textOnPrimary | `#FFFFFF` | Text on primary backgrounds |
| textOnDark | `#FFFFFF` | Text on dark surfaces |
| textDisabled | `#94A3B8` | Disabled text |
| success | `#16845B` | Success feedback |
| warning | `#D97706` | Warning feedback |
| error | `#DC2626` | Error feedback |
| info | `#2563EB` | Informational feedback |
| disabled | `#94A3B8` | Disabled component background |
| border | `#E2E8F0` | Light-theme borders |
| borderDark | `#334155` | Dark-theme borders |

Use `Theme.of(context).colorScheme` for component colors whenever possible. Avoid hardcoding colors in feature screens.

## 3. Typography

Typography is centralized in `lib/core/theme/app_typography.dart`.

| Style | Size | Weight |
|---|---:|---|
| displayLarge | 32 | Bold |
| headlineLarge | 28 | Bold |
| headlineMedium | 24 | Semi-bold |
| titleLarge | 20 | Semi-bold |
| titleMedium | 16 | Semi-bold |
| bodyLarge | 16 | Regular |
| bodyMedium | 14 | Regular |
| bodySmall | 12 | Regular |
| labelLarge | 14 | Semi-bold |
| labelMedium | 12 | Semi-bold |

Use the closest semantic `TextTheme` style instead of defining arbitrary text sizes.

## 4. Spacing

Spacing tokens are defined in `lib/core/theme/app_spacing.dart`.

| Token | Value |
|---|---:|
| xxs | 4 |
| xs | 8 |
| sm | 12 |
| md | 16 |
| lg | 24 |
| xl | 32 |
| xxl | 48 |
| section | 40 |

Values are logical pixels. Use these tokens for padding, margins, and gaps.

## 5. Corner radius

Radius tokens are defined in `lib/core/theme/app_radius.dart`.

| Token | Value |
|---|---:|
| xs | 4 |
| sm | 8 |
| md | 12 |
| lg | 16 |
| xl | 24 |
| pill | 999 |

## 6. Elevation

Elevation tokens are defined in `lib/core/theme/app_elevation.dart`.

| Token | Value |
|---|---:|
| none | 0 |
| low | 1 |
| medium | 2 |
| high | 4 |

## 7. Theme configuration

`lib/core/theme/app_theme.dart` provides:

- `AppTheme.light` for light mode.
- `AppTheme.dark` for dark mode.
- Material 3 enabled in both themes.
- Shared typography, card, button, input, and divider styling.

The application currently uses `ThemeMode.system`, following the device appearance setting.

Example:

```dart
MaterialApp(
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: ThemeMode.system,
)
```

## 8. Reusable widgets

Reusable components live in `lib/core/widgets/`.

| Component | Responsibility |
|---|---|
| `AppButton` | Primary, secondary, text, and destructive actions; supports loading and disabled states. |
| `AppTextField` | Consistent labeled input, hints, helper text, validation, and password visibility. |
| `AppCard` | Consistent card surface, padding, and optional tap interaction. |
| `AppSectionHeader` | Section title, optional subtitle, and trailing content. |
| `AppLoadingIndicator` | Loading feedback with optional message and accessible label. |
| `AppEmptyState` | Empty-content message with optional action. |
| `AppErrorState` | Error message with optional retry action. |

### AppButton example

```dart
AppButton(
  label: 'Book session',
  onPressed: () {},
  variant: AppButtonVariant.primary,
)
```

### AppTextField example

```dart
AppTextField(
  label: 'Email address',
  hintText: 'Enter your email',
  isRequired: true,
  keyboardType: TextInputType.emailAddress,
)
```

### AppCard example

```dart
AppCard(
  child: Text('Tutor profile'),
  onTap: () {},
)
```

### Empty and error states

```dart
AppEmptyState(
  title: 'No bookings yet',
  message: 'Your upcoming sessions will appear here.',
  actionLabel: 'Find tutors',
  onAction: () {},
)

AppErrorState(
  message: 'Unable to load tutors.',
  onRetry: () {},
)
```

## 9. Accessibility and responsive design

- Maintain readable text contrast in light and dark themes.
- Interactive controls should provide a comfortable touch target of at least 48 logical pixels where practical.
- Provide meaningful labels for inputs and accessible descriptions for loading and error states.
- Required input fields expose their required status to assistive technology.
- Display validation errors clearly and associate them with their relevant fields.
- Do not communicate success, warning, or error using color alone.
- Allow text to wrap and layouts to adapt to available screen width.
- Avoid fixed screen widths for content that should adapt to different devices.
- Test important screens using larger text settings and both theme modes.

## 10. Implementation rules

1. Import shared tokens rather than creating duplicate design constants.
2. Prefer `Theme.of(context)` and `Theme.of(context).colorScheme`.
3. Use reusable widgets for common interface patterns.
4. Keep feature-specific UI inside its own feature area.
5. Keep business logic out of presentation widgets.
6. Add widget tests for reusable component behavior.
7. Verify changes with `dart format .`, `flutter analyze`, and `flutter test`.

## 11. Current scope

This design system is the foundation for TutorTime's future student and tutor interfaces. It does not implement authentication, navigation, booking workflows, providers, repositories, or Firebase integration.
