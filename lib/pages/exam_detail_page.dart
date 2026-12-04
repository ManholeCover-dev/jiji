import 'package:flutter/material.dart';

import '../data/metrics.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/numbers.dart';
import 'entry_page.dart';

/// 单次考试详情：逐科对比 + 诊断。
class ExamDetailPage extends StatelessWidget {
  const ExamDetailPage({super.key, required this.exam, required this.state});

  final Exam exam;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final history = state.historyBefore(exam);
    final prev = history.isEmpty ? null : history.last;
    final comp = Comparability.of(exam);
    final overall = overallPercentile(exam);

    final trends = buildTrends(
      current: exam,
      previous: prev,
      history: [...history, exam],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(exam.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final updated = await Navigator.of(context).push<Exam>(
                MaterialPageRoute(
                  builder: (_) => EntryPage(
                    subjects: exam.subjects,
                    existing: exam,
                    profileName: state.profile.name,
                  ),
                ),
              );
              if (updated != null) {
                await state.upsertExam(updated);
                if (context.mounted) Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            JijiSpace.lg, JijiSpace.sm, JijiSpace.lg, JijiSpace.huge),
          children: [
            Row(
              children: [
                Text(
                  '${exam.date.year}.${exam.date.month}.${exam.date.day} · ${exam.kind.label}',
                  style: const TextStyle(
                      fontSize: 12, color: JijiColors.inkFaint),
                ),
                const Spacer(),
                ComparabilityTag(label: comp.label, hint: comp.hint),
              ],
            ),
            const SizedBox(height: JijiSpace.lg),

            if (overall != null)
              _bigStat(context,
                  label: '年级位次', value: (1 - overall) * 100, unit: '%', prefix: '前'),
            const SizedBox(height: JijiSpace.md),
            _scoreTable(context, trends, prev),

            if (prev != null) ...[
              const SizedBox(height: JijiSpace.xl),
              const Text('与上次相比',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: JijiColors.inkSoft)),
              const SizedBox(height: JijiSpace.sm),
              _compareCard(trends),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bigStat(BuildContext context,
      {required String label,
      required double value,
      required String unit,
      String prefix = ''}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1.2,
                color: JijiColors.inkFaint,
                fontWeight: FontWeight.w600)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            if (prefix.isNotEmpty)
              Text(prefix,
                  style: const TextStyle(
                      fontSize: 15, color: JijiColors.inkSoft)),
            CountUpNumber(
              value: value,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w600,
                letterSpacing: -1.2,
                height: 1.0,
              ),
            ),
            Text(unit,
                style: const TextStyle(
                    fontSize: 16, color: JijiColors.inkSoft)),
          ],
        ),
      ],
    );
  }

  Widget _scoreTable(
      BuildContext context, List<SubjectTrend> trends, Exam? prev) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1F1E23) : Colors.white,
        borderRadius: BorderRadius.circular(JijiSpace.radiusLg),
        border: Border.all(
            color: dark ? JijiColors.hairlineDark : JijiColors.hairline),
      ),
      child: Column(
        children: [
          for (var i = 0; i < exam.subjects.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: JijiSpace.md, endIndent: JijiSpace.md),
            _scoreRow(context, exam.subjects[i], trends.firstWhere(
                (t) => t.subject == exam.subjects[i].name)),
          ],
        ],
      ),
    );
  }

  Widget _scoreRow(BuildContext context, SubjectSpec spec, SubjectTrend trend) {
    final score = exam.scores[spec.name];
    final rank = exam.ranks[spec.name];

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: JijiSpace.md, vertical: JijiSpace.md),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(spec.name,
                    style: const TextStyle(
                        fontSize: 14.5, fontWeight: FontWeight.w500)),
                if (rank?.gradeRank != null)
                  Text('年排 ${rank!.gradeRank}',
                      style: const TextStyle(
                          fontSize: 10.5, color: JijiColors.inkFaint)),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              score == null ? '缺考' : score.toStringAsFixed(
                  score == score.roundToDouble() ? 0 : 1),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: score == null
                    ? JijiColors.inkFaint
                    : Theme.of(context).textTheme.bodyMedium?.color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: JijiSpace.md),
          SizedBox(
            width: 62,
            child: Align(
              alignment: Alignment.centerRight,
              child: trend.isWithinNoise && trend.delta != null
                  ? const NoiseTag()
                  : DeltaPill(
                      delta: trend.delta == null
                          ? null
                          : trend.delta! * 100,
                      suffix: 'pp',
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _compareCard(List<SubjectTrend> trends) {
    final changed = trends.where((t) => t.delta != null && !t.isWithinNoise).toList()
      ..sort((a, b) => b.delta!.compareTo(a.delta!));

    if (changed.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(JijiSpace.lg),
        decoration: BoxDecoration(
          color: JijiColors.inkFaint.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
        ),
        child: const Text(
          '各科变化都在正常波动范围内，这是一次平稳的考试。',
          style: TextStyle(fontSize: 13, color: JijiColors.inkSoft, height: 1.6),
        ),
      );
    }

    final best = changed.first;
    final worst = changed.last;

    return Container(
      padding: const EdgeInsets.all(JijiSpace.lg),
      decoration: BoxDecoration(
        color: JijiColors.inkFaint.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (best.delta! > 0)
            Text(
              '${best.subject}提升最明显（${(best.delta! * 100).toStringAsFixed(0)} 个百分点）',
              style: const TextStyle(
                  fontSize: 13.5, height: 1.6, fontWeight: FontWeight.w500),
            ),
          if (best.delta! > 0 && worst.delta! < 0) const SizedBox(height: 4),
          if (worst.delta! < 0)
            Text(
              '${worst.subject}下滑最多（${(worst.delta! * 100).toStringAsFixed(0)} 个百分点）',
              style: const TextStyle(fontSize: 13.5, height: 1.6),
            ),
          const SizedBox(height: JijiSpace.sm),
          const Text(
            '百分位变化为 pp（百分点），不受卷面难度影响。',
            style: TextStyle(fontSize: 11, color: JijiColors.inkFaint),
          ),
        ],
      ),
    );
  }
}
