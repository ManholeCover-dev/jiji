import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 朱红印章。
///
/// 母题来自中国成绩单上的红章。用 [CustomPainter] 手绘不规则的方形外框，
/// 每条边带极轻微的手抖偏移，避免做出「印刷体方框」那种廉价感。
///
/// [progress] 0→1 驱动「盖章」动效：从放大 + 模糊收敛到清晰。
class SealStamp extends StatelessWidget {
  const SealStamp({
    super.key,
    this.size = 72,
    this.text = '绩记',
    this.color = JijiColors.vermillion,
    this.progress = 1,
    this.rotation = -0.09,
  });

  final double size;
  final String text;
  final Color color;

  /// 0 = 尚未落下，1 = 完全印上。
  final double progress;

  /// 轻微倾斜，模拟手盖章的角度。
  final double rotation;

  @override
  Widget build(BuildContext context) {
    final t = progress.clamp(0.0, 1.0);
    final scale = 1.4 - 0.4 * Curves.easeOutBack.transform(t);
    final blur = (1 - t) * 6;
    final opacity = t;

    return Transform.rotate(
      angle: rotation * (1 - t) + rotation,
      child: Transform.scale(
        scale: scale,
        child: Opacity(
          opacity: opacity,
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: SizedBox(
              width: size,
              height: size,
              child: CustomPaint(
                painter: _SealPainter(color: color),
                child: Center(
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: color,
                      fontSize: size * 0.30,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                      letterSpacing: size * 0.02,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SealPainter extends CustomPainter {
  _SealPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(20250101); // 固定种子，每次画出来一致
    final w = size.width;
    final h = size.height;
    final inset = w * 0.04;
    final jitter = w * 0.012;

    double j() => (rnd.nextDouble() - 0.5) * jitter;

    // 外框：四角带轻微圆角，每条边中间塌一点点，模拟手工刻印。
    final path = Path()
      ..moveTo(inset + w * 0.10, inset + j())
      ..quadraticBezierTo(w / 2, inset - jitter * 1.4, w - inset - w * 0.10,
          inset + j())
      ..quadraticBezierTo(w - inset + j(), h / 2, w - inset - w * 0.10,
          h - inset + j())
      ..quadraticBezierTo(w / 2, h - inset + jitter * 1.4, inset + w * 0.10,
          h - inset - j())
      ..quadraticBezierTo(inset + j(), h / 2, inset + w * 0.10, inset + j())
      ..close();

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, fill);

    // 内框细线
    final inner = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.13, h * 0.13, w * 0.74, h * 0.74),
        Radius.circular(w * 0.015),
      ));
    canvas.drawPath(
      inner,
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.012,
    );

    // 印泥的不均匀：散布一些极淡的斑点
    final speck = Paint()..color = color.withValues(alpha: 0.10);
    for (var i = 0; i < 46; i++) {
      final x = inset + rnd.nextDouble() * (w - inset * 2);
      final y = inset + rnd.nextDouble() * (h - inset * 2);
      canvas.drawCircle(Offset(x, y), rnd.nextDouble() * w * 0.008, speck);
    }
  }

  @override
  bool shouldRepaint(covariant _SealPainter old) => old.color != color;
}

/// 带「盖章」入场动画的印章。用于保存成功、首次启动。
class AnimatedSeal extends StatefulWidget {
  const AnimatedSeal({
    super.key,
    this.size = 72,
    this.text = '绩记',
    this.autoPlay = true,
    this.duration = JijiMotion.seal,
  });

  final double size;
  final String text;
  final bool autoPlay;
  final Duration duration;

  @override
  State<AnimatedSeal> createState() => _AnimatedSealState();
}

class _AnimatedSealState extends State<AnimatedSeal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void initState() {
    super.initState();
    if (widget.autoPlay) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => SealStamp(
        size: widget.size,
        text: widget.text,
        progress: _c.value,
      ),
    );
  }
}
