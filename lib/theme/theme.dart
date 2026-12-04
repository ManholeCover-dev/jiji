import 'package:flutter/material.dart';

import 'tokens.dart';

/// 主题构建。亮色 / 暗色各一套，共享同一份字体与动效语义。
ThemeData buildJijiTheme({required bool dark}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: JijiColors.vermillion,
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(
    surface: dark ? JijiColors.paperDark : JijiColors.paper,
    primary: JijiColors.vermillion,
    onPrimary: Colors.white,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? JijiColors.paperDark : JijiColors.paper,
    fontFamily: null, // 中文走系统字，保证小体积与字形正确
  );

  final ink = dark ? const Color(0xFFF2EFE8) : JijiColors.ink;
  final inkSoft = dark ? const Color(0xFFA29E96) : JijiColors.inkSoft;
  final hairline =
      dark ? JijiColors.hairlineDark : JijiColors.hairline;

  return base.copyWith(
    textTheme: base.textTheme
        .apply(bodyColor: ink, displayColor: ink)
        .copyWith(
          displayLarge: TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.6,
            color: ink,
            fontFeatures: const [FontFeature.tabularFigures()],
            height: 1.05,
          ),
          displayMedium: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.0,
            color: ink,
            fontFeatures: const [FontFeature.tabularFigures()],
            height: 1.1,
          ),
          titleLarge: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
            color: ink,
          ),
          titleMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
          bodyMedium: TextStyle(fontSize: 15, color: ink, height: 1.5),
          bodySmall: TextStyle(fontSize: 13, color: inkSoft, height: 1.45),
          labelSmall: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.6,
            color: inkSoft,
          ),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? JijiColors.paperDark : JijiColors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      iconTheme: IconThemeData(color: ink, size: 22),
    ),
    dividerTheme: DividerThemeData(color: hairline, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1F1E23) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: JijiSpace.lg,
        vertical: JijiSpace.lg,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
        borderSide: BorderSide(color: hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
        borderSide: BorderSide(color: hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
        borderSide: const BorderSide(color: JijiColors.vermillion, width: 1.6),
      ),
      hintStyle: TextStyle(color: inkSoft.withValues(alpha: 0.7)),
    ),
    splashFactory: InkSparkle.splashFactory,
  );
}
