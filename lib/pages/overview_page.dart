import 'package:flutter/material.dart';

import '../data/metrics.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/charts.dart';
import '../widgets/numbers.dart';
import '../widgets/seal.dart';
import 'entry_page.dart';
import 'exam_detail_page.dart';

/// 总览：最近一次考试 + 六科状态 + 关键结论。
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final latest = state.latestExam;
    final theme = Theme.of(context);

    if (latest == null) {
      return _EmptyOverview(state: state);
    }

    final prev = state.previousOfLatest;
    final history = state.historyBefore(latest);
    final overall = overallPercentile(latest);
    final diagnosis = Diagnosis.build(exam: latest, history: [...history, latest]);
    final comp = Comparability.of(latest);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          JijiSpace.lg, JijiSpace.sm, JijiSpace.lg, 100),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('最近一次',
                      style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.4,
                          color: JijiColors.inkFaint,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(latest.name, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 2),
                  Text(
                    '${latest.date.year}.${latest.date.month}.${latest.date.day} · ${latest.kind.label}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              ComparabilityTag(label: comp.label, hint: comp.hint),
            ],
          ),
          const SizedBox(height: JijiSpace.xl),

          _TotalCard(exam: latest, overall: overall, prev: prev, history: history),

          if (diagnosis != null) ...[
            const SizedBox(height: JijiSpace.lg),
            _DiagnosisCard(diagnosis: diagnosis),
          ],

          const SizedBox(height: JijiSpace.xl),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('各科状态',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: JijiColors.inkSoft)),
              Text('按优势度排序',
                  style: TextStyle(
                      fontSize: 11,
                      color: JijiColors.inkFaint.withValues(alpha: 0.9))),
            ],
          ),
          const SizedBox(height: JijiSpace.md),
          ..._subjectCards(latest, history),
        ],
      ),
    );
  }

  List<Widget> _subjectCards(Exam exam, List<Exam> history) {
    final rows = <_SubjectRow>[];
    for (final s in exam.subjects) {
      final p = subjectPercentile(exam: exam, subject: s.name);
      final d = strengthDelta(exam: exam, subject: s.name);
      final sd = stability(history: [...history, exam], subject: s.name);
      rows.add(_SubjectRow(s.name, p, d, sd, s.fullMark, exam.scores[s.name]));
    }
    rows.sort((a, b) => (b.delta ?? 0).compareTo(a.delta ?? 0));

    return [
      for (final r in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: JijiSpace.sm),
          child: _SubjectStatusCard(row: r),
        ),
    ];
  }
}

class _SubjectRow {
  _SubjectRow(
    this.name,
    this.percentile,
    this.delta,
    this.sd,
    this.fullMark,
    this.score,
  );

  final String name;
  final double? percentile;
  final double? delta;
  final double? sd;
  final int fullMark;
  final double? score;
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.exam,
    required this.overall,
    required this.prev,
    required this.history,
  });

  final Exam exam;
  final double? overall;
  final Exam? prev;
  final List<Exam> history;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final prevOverall =
        prev == null ? null : overallPercentile(prev!);

    final delta = (overall != null && prevOverall != null)
        ? (overall! - prevOverall) * 100
        : null;

    return Container(
      padding: const EdgeInsets.all(JijiSpace.lg),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1F1E23) : Colors.white,
        borderRadius: BorderRadius.circular(JijiSpace.radiusLg),
        border: Border.all(
            color: dark ? JijiColors.hairlineDark : JijiColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (overall != null) ...[
                Text(
                  '前',
                  style: TextStyle(
                      fontSize: 13,
                      color: JijiColors.inkSoft,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 4),
                CountUpNumber(
                  value: (1 - overall!) * 100,
                  style: const TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -1.5,
                    height: 1.0,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Text(
                    '%',
                    style: TextStyle(
                        fontSize: 17,
                        color: JijiColors.inkSoft,
                        fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(width: JijiSpace.sm),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: DeltaPill(delta: delta, suffix: '%'),
                ),
              ] else ...[
                Text(
                  '总分',
                  style: TextStyle(fontSize: 13, color: JijiColors.inkSoft),
                ),
                const SizedBox(width: JijiSpace.sm),
                CountUpNumber(
                  value: exam.totalScore,
                  style: const TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -1.5,
                    height: 1.0,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: JijiSpace.xs),
          Text(
            overall != null
                ? '总分 ${exam.totalScore.toStringAsFixed(0)} / ${exam.totalFullMark.toStringAsFixed(0)}'
                : '共 ${exam.filledCount} 科 · 满分 ${exam.totalFullMark.toStringAsFixed(0)}',
            style: const TextStyle(fontSize: 12, color: JijiColors.inkFaint),
          ),
          if (overall != null) ...[
            const SizedBox(height: JijiSpace.md),
            TrendLine(
              values: [
                for (final e in [...history, exam])
                  overallPercentile(e),
              ],
              height: 56,
            ),
          ],
        ],
      ),
    );
  }
}

class _DiagnosisCard extends StatelessWidget {
  const _DiagnosisCard({required this.diagnosis});
  final Diagnosis diagnosis;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // 暗色下卡片底色变深，正文必须跟着换，否则会变成"墨字压墨底"。
    final bodyColor = dark ? const Color(0xFFEDE9E1) : JijiColors.ink;
    final accent =
        dark ? const Color(0xFFE0776B) : JijiColors.vermillion;

    return Container(
      padding: const EdgeInsets.all(JijiSpace.lg),
      decoration: BoxDecoration(
        color: dark
            ? JijiColors.vermillion.withValues(alpha: 0.12)
            : JijiColors.vermillionSoft,
        borderRadius: BorderRadius.circular(JijiSpace.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_rounded, size: 15, color: accent),
              const SizedBox(width: 6),
              Text(
                diagnosis.headline,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: JijiSpace.sm),
          Text(
            diagnosis.detail,
            style: TextStyle(
                fontSize: 13.5, height: 1.6, color: bodyColor),
          ),
        ],
      ),
    );
  }
}

class _SubjectStatusCard extends StatelessWidget {
  const _SubjectStatusCard({required this.row});
  final _SubjectRow row;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    // 没有位置数据时不给强弱判断——那是编造结论。
    // 改为按得分率展示，并明确说明依据。
    if (row.percentile == null) {
      final rate = (row.score == null || row.fullMark <= 0)
          ? null
          : row.score! / row.fullMark;
      return Container(
        padding: const EdgeInsets.symmetric(
            horizontal: JijiSpace.md, vertical: JijiSpace.md),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1F1E23) : Colors.white,
          borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
          border: Border.all(
              color: dark ? JijiColors.hairlineDark : JijiColors.hairline),
        ),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 32,
              decoration: BoxDecoration(
                color: JijiColors.inkFaint.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: JijiSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.name,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(
                    rate == null
                        ? '缺考'
                        : '得分率 ${(rate * 100).round()}% · 满 ${row.fullMark}',
                    style: const TextStyle(
                        fontSize: 11.5, color: JijiColors.inkFaint),
                  ),
                ],
              ),
            ),
            Text(
              row.score == null ? '—' : row.score!.toStringAsFixed(0),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: JijiColors.inkSoft,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    final band = bandOf(row.delta);

    final (bandLabel, bandColor) = switch (band) {
      StrengthBand.strength => ('优势', JijiColors.rise),
      StrengthBand.weakness => ('待补', JijiColors.fall),
      StrengthBand.neutral => ('均衡', JijiColors.flat),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: JijiSpace.md, vertical: JijiSpace.md),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1F1E23) : Colors.white,
        borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
        border: Border.all(
            color: dark ? JijiColors.hairlineDark : JijiColors.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 32,
            decoration: BoxDecoration(
              color: bandColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: JijiSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.name,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w500)),
                const SizedBox(height: 1),
                Text(
                  row.percentile == null
                      ? '仅分数，无明显位置'
                      : '年级前 ${((1 - row.percentile!) * 100).round()}%',
                  style: const TextStyle(
                      fontSize: 11.5, color: JijiColors.inkFaint),
                ),
              ],
            ),
          ),
          if (row.sd != null && row.sd! < 0.04)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  border: Border.all(
                      color: JijiColors.inkFaint.withValues(alpha: 0.35)),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: const Text(
                  '稳',
                  style: TextStyle(
                    fontSize: 9.5,
                    color: JijiColors.inkFaint,
                  ),
                ),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                bandLabel,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: bandColor),
              ),
              const SizedBox(height: 1),
              if (row.delta != null)
                Text(
                  '${row.delta! >= 0 ? '+' : ''}${(row.delta! * 100).toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 10.5,
                      color: JijiColors.inkFaint,
                      fontFeatures: [FontFeature.tabularFigures()]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyOverview extends StatelessWidget {
  const _EmptyOverview({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasSubjects = state.profile.subjects.isNotEmpty;

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(JijiSpace.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SealStamp(size: 88, progress: 1),
              const SizedBox(height: JijiSpace.xl),
              Text('还没有记录',
                  style: theme.textTheme.titleLarge),
              const SizedBox(height: JijiSpace.sm),
              const Text(
                '录入第一次考试，就能看到趋势与学科诊断。',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: JijiColors.inkSoft),
              ),
              const SizedBox(height: JijiSpace.xl),
              if (hasSubjects)
                FilledButton.icon(
                  onPressed: () async {
                    final exam = await Navigator.of(context).push<Exam>(
                      MaterialPageRoute(
                        builder: (_) => EntryPage(
                          subjects: state.profile.subjects,
                          profileName: state.profile.name,
                          gradeSize: state.profile.gradeSize,
                          classSize: state.profile.classSize,
                        ),
                      ),
                    );
                    if (exam != null) await state.upsertExam(exam);
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('录入第一次考试'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 考试列表
class ExamListPage extends StatelessWidget {
  const ExamListPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final exams = state.examsDesc;

    return SafeArea(
      child: exams.isEmpty
          ? const Center(
              child: Text('暂无记录',
                  style: TextStyle(color: JijiColors.inkFaint)),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                JijiSpace.lg, JijiSpace.sm, JijiSpace.lg, 100),
              itemCount: exams.length,
              separatorBuilder: (_, __) => const SizedBox(height: JijiSpace.sm),
              itemBuilder: (_, i) {
                final e = exams[i];
                return _ExamTile(exam: e, index: i, state: state);
              },
            ),
    );
  }
}

class _ExamTile extends StatelessWidget {
  const _ExamTile({
    required this.exam,
    required this.index,
    required this.state,
  });

  final Exam exam;
  final int index;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final overall = overallPercentile(exam);
    final draft = exam.isDraft;

    final child = Container(
      padding: const EdgeInsets.all(JijiSpace.md),
      decoration: BoxDecoration(
        color: draft
            ? (dark ? const Color(0xFF1F1E23) : Colors.white)
                .withValues(alpha: 0.55)
            : (dark ? const Color(0xFF1F1E23) : Colors.white),
        borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
        border: Border.all(
          color: draft
              ? JijiColors.inkFaint.withValues(alpha: 0.3)
              : (dark ? JijiColors.hairlineDark : JijiColors.hairline),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(exam.name,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w500)),
                    if (draft) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          border: Border.all(
                              color:
                                  JijiColors.inkFaint.withValues(alpha: 0.5)),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: const Text('草稿',
                            style: TextStyle(
                                fontSize: 9.5, color: JijiColors.inkFaint)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${exam.date.year}.${exam.date.month}.${exam.date.day} · '
                  '${exam.kind.label} · ${exam.filledCount}/${exam.totalCount} 科',
                  style: const TextStyle(
                      fontSize: 11.5, color: JijiColors.inkFaint),
                ),
              ],
            ),
          ),
          if (overall != null)
            Text(
              '前${((1 - overall) * 100).round()}%',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: JijiColors.inkSoft,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            )
          else
            Text(
              exam.totalScore.toStringAsFixed(0),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: JijiColors.inkSoft,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: JijiMotion.normal,
      curve: Curves.easeOutCubic,
      builder: (_, t, __) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ExamDetailPage(exam: exam, state: state),
              ),
            ),
            onLongPress: () => _confirmDelete(context),
            child: child,
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除这场考试？'),
        content: Text('「${exam.name}」的所有记录会一并删除，无法撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
                foregroundColor: JijiColors.vermillion),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true) await state.deleteExam(exam.id);
  }
}
