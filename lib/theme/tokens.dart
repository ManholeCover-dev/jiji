import 'package:flutter/material.dart';

/// 绩记 · 设计 token
///
/// 母题：档案纸 + 印章。
/// 底色是暖白的纸，文字是墨，强调色只有那一枚朱红印。
class JijiColors {
  JijiColors._();

  // 纸
  static const paper = Color(0xFFFAF8F4);
  static const paperDark = Color(0xFF17161A);

  // 墨
  static const ink = Color(0xFF1C1B19);
  static const inkSoft = Color(0xFF6B6862);
  static const inkFaint = Color(0xFFA8A49C);

  // 朱红：只用于印章 / 关键数值 / 强调操作
  static const vermillion = Color(0xFFB5443A);
  static const vermillionSoft = Color(0x14B5443A);

  // 涨跌：刻意不用红绿。
  // 成绩场景里「红=退步」会加重焦虑，且红色已被印章占用。
  static const rise = Color(0xFF2E9E7E); // 上升：青绿
  static const fall = Color(0xFFD08A2C); // 下降：琥珀
  static const flat = Color(0xFF94918B); // 持平：石墨

  // 结构线
  static const hairline = Color(0xFFEAE5DA);
  static const hairlineDark = Color(0xFF2A282E);
}

/// 间距与圆角。全部走这一套，避免各处随手写数字。
class JijiSpace {
  JijiSpace._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double huge = 48;

  static const double radiusSm = 8;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
}

/// 动效时长。集中管理，方便统一调「整体是快是慢」。
class JijiMotion {
  JijiMotion._();

  static const fast = Duration(milliseconds: 160);
  static const normal = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 420);
  static const seal = Duration(milliseconds: 620);
  static const countUp = Duration(milliseconds: 520);
}

/// 按主题取色。
///
/// 直接写 JijiColors.inkSoft 在暗色下会太暗（墨色压在墨底上），
/// 所有文字色都应该从这里取，而不是直接用常量。
class JijiInk {
  JijiInk._(this.dark);

  factory JijiInk.of(BuildContext context) =>
      JijiInk._(Theme.of(context).brightness == Brightness.dark);

  final bool dark;

  Color get primary => dark ? const Color(0xFFF2EFE8) : JijiColors.ink;
  Color get soft => dark ? const Color(0xFFA8A49C) : JijiColors.inkSoft;
  Color get faint => dark ? const Color(0xFF78756E) : JijiColors.inkFaint;
  Color get hairline =>
      dark ? JijiColors.hairlineDark : JijiColors.hairline;
  Color get card => dark ? const Color(0xFF1F1E23) : const Color(0xFFFFFFFF);
  Color get accent =>
      dark ? const Color(0xFFE0776B) : JijiColors.vermillion;
  Color get accentSoft => dark
      ? JijiColors.vermillion.withValues(alpha: 0.14)
      : JijiColors.vermillionSoft;
}
