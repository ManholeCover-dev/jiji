/// 指标计算。
///
/// 核心主张：学生真正的困惑不是「我这次少了 13 分」，而是
/// 「这次卷子难，全班都掉了，我到底是退步还是相对进步？」
/// 所以主刻度必须是「位次/百分位」，不是裸分。
///
/// 全工程的分数比较都从这里取，不要在图里现算。
library;

import 'dart:math' as math;

import 'models.dart';
/// 百分位（0–1，越大越好）。用中位秩法，避免第 1 名算出 1.0 导致无法比较。
double? percentile({int? rank, int? size}) {
  if (rank == null || size == null || size <= 1) return null;
  if (rank < 1) return null;
  final clamped = math.min(rank, size);
  return 1 - (clamped - 0.5) / size;
}

/// 可比性等级。UI 上必须显示，这是诚实，也是信任感的来源。
enum Comparability {
  high('高', '有年级排名'),
  medium('中', '有班级排名或均分'),
  low('低', '仅有个人分数');

  const Comparability(this.label, this.hint);
  final String label;
  final String hint;

  static Comparability of(Exam exam) {
    var hasGrade = false;
    var hasAny = false;
    var hasAvg = false;
    for (final r in exam.ranks.values) {
      if (r.gradeRank != null) hasGrade = true;
      if (r.classRank != null || r.gradeRank != null) hasAny = true;
      if (r.classAvg != null) hasAvg = true;
    }
    if (hasGrade && exam.gradeSize != null) return Comparability.high;
    if (hasAny || hasAvg) return Comparability.medium;
    return Comparability.low;
  }
}

/// 单科的百分位。
///
/// 优先用年级排名，其次班级排名。都没有就返回 null——
/// 不猜，猜出来的数字比没有更糟。
double? subjectPercentile({
  required Exam exam,
  required String subject,
}) {
  final r = exam.ranks[subject];
  if (r == null) return null;

  final g = percentile(rank: r.gradeRank, size: exam.gradeSize);
  if (g != null) return g;

  return percentile(rank: r.classRank, size: exam.classSize);
}

/// 总分 / 总百分位。
///
/// 只有「所有科目都有同一套排名口径」时才有意义，否则返回 null。
/// 这里取各科百分位的平均作为近似——比把不同满分的科目裸分相加要正当得多。
double? overallPercentile(Exam exam) {
  final values = <double>[];
  for (final s in exam.subjects) {
    final p = subjectPercentile(exam: exam, subject: s.name);
    if (p != null) values.add(p);
  }
  if (values.isEmpty) return null;
  return values.reduce((a, b) => a + b) / values.length;
}

/// 学科优势度 = 该科百分位 − 总分百分位。
///
/// 为什么必须这么做：语文和数学满分可以不同、难度可以不同，裸分没法横向比。
/// 只有把每科换算成「在全年级的相对位置」，才能回答「我哪科强」。
/// 正数 = 优势科，负数 = 拖后腿。
double? strengthDelta({
  required Exam exam,
  required String subject,
  double threshold = 0.05,
}) {
  final sp = subjectPercentile(exam: exam, subject: subject);
  final op = overallPercentile(exam);
  if (sp == null || op == null) return null;
  return sp - op;
}

enum StrengthBand { strength, neutral, weakness }

StrengthBand bandOf(double? delta, {double threshold = 0.05}) {
  if (delta == null) return StrengthBand.neutral;
  if (delta >= threshold) return StrengthBand.strength;
  if (delta <= -threshold) return StrengthBand.weakness;
  return StrengthBand.neutral;
}

/// 稳定性 = 近 [window] 次该科百分位的标准差。
/// 越小越稳。样本不足 2 个返回 null。
double? stability({
  required List<Exam> history,
  required String subject,
  int window = 4,
}) {
  final values = <double>[];
  for (final e in history) {
    final p = subjectPercentile(exam: e, subject: subject);
    if (p != null) values.add(p);
  }
  if (values.length < 2) return null;

  final recent = values.length <= window
      ? values
      : values.sublist(values.length - window);

  final mean = recent.reduce((a, b) => a + b) / recent.length;
  final variance =
      recent.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) /
          recent.length;
  return math.sqrt(variance);
}

/// 一个科目在两场考试之间的变化。用于「正常波动带」。
class SubjectTrend {
  const SubjectTrend({
    required this.subject,
    required this.current,
    required this.previous,
    required this.delta,
    required this.isWithinNoise,
  });

  final String subject;
  final double? current;
  final double? previous;
  final double? delta;

  /// 落在 ±1 个标准差内 = 正常波动，不要渲染成断崖。
  final bool isWithinNoise;
}

List<SubjectTrend> buildTrends({
  required Exam current,
  required Exam? previous,
  required List<Exam> history,
}) {
  return current.subjects.map((s) {
    final cur = subjectPercentile(exam: current, subject: s.name);
    final prev = previous == null
        ? null
        : subjectPercentile(exam: previous, subject: s.name);

    final sd = stability(history: history, subject: s.name);
    final delta = (cur != null && prev != null) ? cur - prev : null;

    // 噪声带下限 3 个百分点：只有两次考试时算出的标准差会极小，
    // 若不做下限，任何微小变化都会被误判成大幅波动。
    final band = math.max(sd ?? 0.03, 0.03);
    final within = delta == null ? false : delta.abs() <= band;

    return SubjectTrend(
      subject: s.name,
      current: cur,
      previous: prev,
      delta: delta,
      isWithinNoise: within,
    );
  }).toList();
}

/// 「本次诊断」的一句话结论。
class Diagnosis {
  const Diagnosis({
    required this.headline,
    required this.detail,
    required this.focusSubject,
    required this.keepSubject,
  });

  final String headline;
  final String detail;

  /// 优先投入的科目（弱且稳）。
  final String? focusSubject;

  /// 可以少投入的科目（强且稳）。
  final String? keepSubject;

  static Diagnosis? build({
    required Exam exam,
    required List<Exam> history,
  }) {
    final rows = <_DiagRow>[];
    for (final s in exam.subjects) {
      final p = subjectPercentile(exam: exam, subject: s.name);
      final sd = stability(history: history, subject: s.name);
      if (p == null) continue;
      rows.add(_DiagRow(s.name, p, sd ?? 0));
    }
    // 没有任何位置数据时，不产出诊断——不知道就说不知道。
    if (rows.isEmpty) return null;

    final mean = rows.map((r) => r.p).reduce((a, b) => a + b) / rows.length;
    final weak = rows.where((r) => r.p < mean).toList()
      ..sort((a, b) => a.p.compareTo(b.p));
    final strong = rows.where((r) => r.p >= mean).toList()
      ..sort((a, b) => b.p.compareTo(a.p));

    final focus = weak.isEmpty ? null : weak.first;
    final keep = strong.isEmpty ? null : strong.first;

    final buffer = StringBuffer();
    if (overallPercentile(exam) != null) {
      buffer.write('整体处在年级前 '
          '${((1 - overallPercentile(exam)!) * 100).round()}%');
    }
    if (focus != null) {
      buffer.write('，${focus.name}是当前最该投入的科目');
      if (focus.sd < 0.05) {
        buffer.write('，而且成绩稳定，说明是真实短板而非偶然');
      } else {
        buffer.write('，但波动较大，先找原因再补');
      }
    }
    buffer.write('。');

    return Diagnosis(
      headline: rows.length >= 3 ? _headlineFor(rows, mean) : '数据还不够多',
      detail: buffer.toString(),
      focusSubject: focus?.name,
      keepSubject: keep?.name,
    );
  }

  static String _headlineFor(List<_DiagRow> rows, double mean) {
    final spread = rows.map((r) => r.p).reduce(math.max) -
        rows.map((r) => r.p).reduce(math.min);
    if (spread > 0.35) return '学科差异明显';
    if (spread > 0.18) return '学科不太均衡';
    return '各科比较均衡';
  }
}

class _DiagRow {
  _DiagRow(this.name, this.p, this.sd);
  final String name;
  final double p;
  final double sd;
}
