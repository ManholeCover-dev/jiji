import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 趋势折线（自绘）。
///
/// 不用 ECharts/Syncfusion —— 手绘才能做出这两个细节：
/// 1. 描边从右到左生长（stroke-dashoffset 那套思路，在 Flutter 里用 PathMetric）
/// 2. 背景画 ±1σ 的「正常波动带」
class TrendLine extends StatelessWidget {
  const TrendLine({
    super.key,
    required this.values,
    this.height = 64,
    this.color = JijiColors.vermillion,
    this.showBand = true,
    this.animate = true,
  });

  /// 0–1 之间的百分位序列，时间正序。
  final List<double?> values;
  final double height;
  final Color color;
  final bool showBand;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0 : 1, end: 1),
      duration: animate ? JijiMotion.slow : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (_, t, __) => RepaintBoundary(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _TrendPainter(
              values: values,
              color: color,
              showBand: showBand,
              progress: t,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.values,
    required this.color,
    required this.showBand,
    required this.progress,
  });

  final List<double?> values;
  final Color color;
  final bool showBand;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = <Offset>[];
    final n = values.length;
    if (n == 0) return;

    const padX = 6.0;
    final padY = size.height * 0.16;
    final w = size.width - padX * 2;
    final h = size.height - padY * 2;

    // 纵轴自适应到数据实际范围。
    // 若固定按 0–1 全量程画，30%→38% 这种真实进步会被压成一条直线，
    // 视觉上等于告诉学生"你没变化"——那是误导。
    final nums = values.whereType<double>().toList();
    double lo = 0, hi = 1;
    if (nums.length >= 2) {
      var mn = nums.reduce(math.min);
      var mx = nums.reduce(math.max);
      final span = mx - mn;
      // 变化极小时给一个最小窗口，避免把噪声放大成剧烈波动。
      final minWindow = 0.06;
      if (span < minWindow) {
        final mid = (mn + mx) / 2;
        mn = mid - minWindow / 2;
        mx = mid + minWindow / 2;
      } else {
        final pad = span * 0.25;
        mn -= pad;
        mx += pad;
      }
      lo = mn.clamp(0.0, 1.0);
      hi = mx.clamp(0.0, 1.0);
    }
    final range = (hi - lo) == 0 ? 1.0 : hi - lo;

    double yFor(double v) {
      final t = ((v - lo) / range).clamp(0.0, 1.0);
      return padY + h * (1 - t);
    }

    // 百分位越高越好，所以 y 要翻转。
    for (var i = 0; i < n; i++) {
      final v = values[i];
      if (v == null) continue;
      final x = n == 1 ? size.width / 2 : padX + w * (i / (n - 1));
      pts.add(Offset(x, yFor(v)));
    }
    if (pts.isEmpty) return;

    // 正常波动带
    if (showBand && nums.length >= 2) {
      final mean = nums.reduce((a, b) => a + b) / nums.length;
      final sd = math.sqrt(
        nums.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) /
            nums.length,
      );
      final band = sd.clamp(0.015, 0.12);

      final top = yFor(mean + band);
      final bottom = yFor(mean - band);

      canvas.drawRect(
        Rect.fromLTRB(0, top, size.width, bottom),
        Paint()..color = JijiColors.inkFaint.withValues(alpha: 0.055),
      );
    }

    // 折线
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final prev = pts[i - 1];
      final cur = pts[i];
      final cx = (prev.dx + cur.dx) / 2;
      path.cubicTo(cx, prev.dy, cx, cur.dy, cur.dx, cur.dy);
    }

    // 描边生长
    for (final metric in path.computeMetrics()) {
      final drawn = metric.extractPath(0, metric.length * progress);
      canvas.drawPath(
        drawn,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // 末端光点
    if (pts.length >= 1 && progress > 0.15) {
      final last = pts.last;
      canvas.drawCircle(
        last,
        4.2,
        Paint()..color = color.withValues(alpha: 0.18),
      );
      canvas.drawCircle(last, 2.4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.progress != progress ||
      old.values != values ||
      old.color != color;
}

/// 学科热力格。一格一场考试。
class HeatCell extends StatelessWidget {
  const HeatCell({super.key, required this.value, this.size = 14});

  /// 0–1；null 表示缺考。
  final double? value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final v = value;
    if (v == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: Border.all(
              color: JijiColors.inkFaint.withValues(alpha: 0.25), width: 1),
          borderRadius: BorderRadius.circular(3),
        ),
      );
    }
    // 低 → 琥珀淡，中 → 墨淡，高 → 青绿
    final color = Color.lerp(
      JijiColors.fall.withValues(alpha: 0.75),
      JijiColors.rise.withValues(alpha: 0.85),
      v.clamp(0.0, 1.0),
    )!;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
