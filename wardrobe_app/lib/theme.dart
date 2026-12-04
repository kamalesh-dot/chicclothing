import 'package:flutter/material.dart';

const kAccent = Color(0xFFE3B565);
const kBg = Color(0xFF121212);
const kSurface = Color(0xFF1A1A1A);
const kCard = Color(0xFF1F1F1F);
const kBorder = Color(0xFF2C2C2C);
const kMuted = Color(0xFF9B9B9B);
const kText = Color(0xFFEDEDED);
const kGreen = Color(0xFF4CAF7A);
const kRed = Color(0xFFE5534B);
const kYellow = Color(0xFFFFCA28);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: kAccent, brightness: Brightness.dark).copyWith(
    primary: kAccent,
    onPrimary: Colors.black,
    secondary: kAccent,
    surface: kSurface,
    onSurface: kText,
    error: kRed,
  );
  const radius = BorderRadius.all(Radius.circular(14));
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: kBg,
    canvasColor: kBg,
    dividerColor: kBorder,
    appBarTheme: const AppBarTheme(
      backgroundColor: kBg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kText),
    ),
    cardTheme: const CardTheme(
      color: kCard,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: kBorder)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: kSurface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: kAccent.withOpacity(0.18),
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? kAccent : kMuted)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
          color: s.contains(WidgetState.selected) ? kAccent : kMuted)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: kAccent, foregroundColor: Colors.black),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: kCard,
      border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: kBorder)),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: kBorder)),
      focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: kAccent)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: kCard,
      selectedColor: kAccent.withOpacity(0.25),
      side: const BorderSide(color: kBorder),
      labelStyle: const TextStyle(color: kText),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    dialogTheme: const DialogTheme(backgroundColor: kSurface, surfaceTintColor: Colors.transparent),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: kSurface, surfaceTintColor: Colors.transparent),
    popupMenuTheme: const PopupMenuThemeData(color: kSurface, surfaceTintColor: Colors.transparent),
    snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating, backgroundColor: kCard, contentTextStyle: TextStyle(color: kText)),
    listTileTheme: const ListTileThemeData(iconColor: kMuted),
    sliderTheme: const SliderThemeData(activeTrackColor: kAccent, thumbColor: kAccent),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: kAccent, linearTrackColor: kBorder),
  );
}

Color scoreColor(double score) {
  if (score >= 85) return kGreen;
  if (score >= 72) return const Color(0xFF9CCC65);
  if (score >= 55) return kYellow;
  return kRed;
}
