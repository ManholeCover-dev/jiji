import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 滚动的数字。
///
/// 必须开 tabular figures，否则数字在动画过程中会左右抖动，
/// 一眼就能看出廉价感。
class CountUpNumber extends StatefulWidget {
  const CountUpNumber({
    super.key,
    required this.value,
    this.decimals = 0,
    this.style,
    this.duration = JijiMotion.countUp,
    this.suffix = '',
    this.prefix = '',
  });

  final double value;
  final int decimals;
  final TextStyle? style;
  final Duration duration;
  final String suffix;
  final String prefix;

  @override
  State<CountUpNumber> createState() => _CountUpNumberState();
}

class _CountUpNumberState extends State<CountUpNumber>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _anim;
  double _from = 0;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _anim = CurvedAnimation(parent: _c, curve: Curves.easeOutExpo);
    _run(from: 0);
  }

  void _run({required double from}) {
    _from = from;
    _c
      ..reset()
      ..forward();
  }

  @override
  void didUpdateWidget(covariant CountUpNumber old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _run(from: old.value);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _fmt(double v) {
    if (widget.decimals > 0) {
      return v.toStringAsFixed(widget.decimals);
    }
    // 整数时避免显示 "-0"
    final r = v.round();
    return r == 0 ? '0' : '$r';
  }

  @override
  Widget build(BuildContext context) {
    final base = (widget.style ??
            Theme.of(context).textTheme.displayMedium ??
            const TextStyle())
        .copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        final v = _from + (widget.value - _from) * _anim.value;
        return Text('${widget.prefix}${_fmt(v)}${widget.suffix}',
            style: base);
      },
    );
  }
}

/// 细小的状态胶囊：「提升 / 下降 / 持平」。
///
/// 刻意不用红绿——成绩场景里"红=退步"会加重焦虑，
/// 而且红色已经被印章占用了。
class DeltaPill extends StatelessWidget {
  const DeltaPill({
    super.key,
    required this.delta,
    this.suffix = '',
    this.showZero = true,
  });

  final double? delta;
  final String suffix;
  final bool showZero;

  @override
  Widget build(BuildContext context) {
    final d = delta;
    if (d == null) return const SizedBox.shrink();

    final (color, icon, text) = switch (d) {
      > 0 => (JijiColors.rise, Icons.arrow_upward_rounded, '+${_fmt(d)}'),
      < 0 => (JijiColors.fall, Icons.arrow_downward_rounded, _fmt(d)),
      _ => (JijiColors.flat, Icons.remove_rounded, '0'),
    };

    if (d == 0 && !showZero) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 2),
          Text(
            '$text$suffix',
            style: TextStyle(
              fontSize: 11.5,
              color: color,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(double v) {
    final a = v.abs();
    return a >= 10 ? a.toStringAsFixed(0) : a.toStringAsFixed(1);
  }
}

/// 「正常波动」标签。
///
/// 这是产品价值观的体现：落在噪声带内的变化，
/// 不要渲染成断崖。
class NoiseTag extends StatelessWidget {
  const NoiseTag({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: JijiColors.inkFaint.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        '正常波动',
        style: TextStyle(fontSize: 10.5, color: JijiColors.inkFaint),
      ),
    );
  }
}

/// 可比性标签。诚实是信任感的来源。
class ComparabilityTag extends StatelessWidget {
  const ComparabilityTag({super.key, required this.label, this.hint});

  final String label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: hint ?? '',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.signal_cellular_alt_rounded,
              size: 11, color: JijiColors.inkFaint.withValues(alpha: 0.9)),
          const SizedBox(width: 3),
          Text(
            '可比性 $label',
            style: const TextStyle(fontSize: 10.5, color: JijiColors.inkFaint),
          ),
        ],
      ),
    );
  }
}
