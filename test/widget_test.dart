import 'package:flutter_test/flutter_test.dart';
import 'package:jiji/data/metrics.dart';
import 'package:jiji/data/models.dart';

Exam makeExam({
  required String id,
  required DateTime date,
  Map<String, double> scores = const {},
  Map<String, SubjectRank> ranks = const {},
  int? gradeSize,
}) {
  return Exam(
    id: id,
    name: id,
    date: date,
    kind: ExamKind.monthly,
    subjects: const [
      SubjectSpec(name: '语文', fullMark: 150),
      SubjectSpec(name: '数学', fullMark: 150),
      SubjectSpec(name: '英语', fullMark: 150),
    ],
    scores: scores,
    ranks: ranks,
    gradeSize: gradeSize,
  );
}

void main() {
  group('percentile', () {
    test('第一名略低于 1', () {
      final p = percentile(rank: 1, size: 100)!;
      expect(p, greaterThan(0.99));
      expect(p, lessThan(1.0));
    });

    test('最后一名接近 0', () {
      final p = percentile(rank: 100, size: 100)!;
      expect(p, closeTo(0.005, 1e-9));
    });

    test('缺数据返回 null，不猜', () {
      expect(percentile(rank: null, size: 100), isNull);
      expect(percentile(rank: 5, size: null), isNull);
      expect(percentile(rank: 5, size: 1), isNull);
    });

    test('排名超出人数时被夹紧', () {
      expect(percentile(rank: 200, size: 100), isNotNull);
    });
  });

  group('可比性', () {
    test('只有分数 → 低', () {
      final e = makeExam(id: 'a', date: DateTime(2026, 1, 1),
          scores: const {'语文': 100});
      expect(Comparability.of(e), Comparability.low);
    });

    test('年级排名 + 年级人数 → 高', () {
      final e = makeExam(
        id: 'b',
        date: DateTime(2026, 1, 1),
        ranks: const {'语文': SubjectRank(gradeRank: 50)},
        gradeSize: 500,
      );
      expect(Comparability.of(e), Comparability.high);
    });

    test('只有班排 → 中', () {
      final e = makeExam(
        id: 'c',
        date: DateTime(2026, 1, 1),
        ranks: const {'语文': SubjectRank(classRank: 10)},
      );
      expect(Comparability.of(e), Comparability.medium);
    });
  });

  group('优势度', () {
    test('某科排名明显好于整体 → 优势', () {
      final e = makeExam(
        id: 'd',
        date: DateTime(2026, 1, 1),
        ranks: const {
          '语文': SubjectRank(gradeRank: 20),
          '数学': SubjectRank(gradeRank: 300),
          '英语': SubjectRank(gradeRank: 300),
        },
        gradeSize: 500,
      );
      final d = strengthDelta(exam: e, subject: '语文')!;
      expect(d, greaterThan(0.05));
      expect(bandOf(d), StrengthBand.strength);

      final dn = strengthDelta(exam: e, subject: '数学')!;
      expect(dn, lessThan(0));
      expect(bandOf(dn), StrengthBand.weakness);
    });
  });

  group('稳定性', () {
    test('样本不足返回 null', () {
      final e = makeExam(id: 'e', date: DateTime(2026, 1, 1),
          ranks: const {'语文': SubjectRank(gradeRank: 10)}, gradeSize: 100);
      expect(stability(history: [e], subject: '语文'), isNull);
    });

    test('稳定成绩的标准差接近 0', () {
      final exams = [
        for (var i = 1; i <= 3; i++)
          makeExam(
            id: 'f$i',
            date: DateTime(2026, i, 1),
            ranks: {'语文': const SubjectRank(gradeRank: 50)},
            gradeSize: 100,
          ),
      ];
      final sd = stability(history: exams, subject: '语文')!;
      expect(sd, closeTo(0, 1e-9));
    });
  });

  group('正常波动带', () {
    test('小幅变化被标记为正常波动', () {
      final a = makeExam(id: 'g1', date: DateTime(2026, 1, 1),
          ranks: const {'语文': SubjectRank(gradeRank: 50)}, gradeSize: 100);
      final b = makeExam(id: 'g2', date: DateTime(2026, 2, 1),
          ranks: const {'语文': SubjectRank(gradeRank: 49)}, gradeSize: 100);
      final trends = buildTrends(current: b, previous: a, history: [a, b]);
      final t = trends.firstWhere((x) => x.subject == '语文');
      expect(t.isWithinNoise, isTrue);
    });
  });

  group('序列化', () {
    test('导出再导入保持等价', () {
      final e = makeExam(
        id: 'h',
        date: DateTime(2026, 3, 1),
        scores: const {'语文': 118.5, '数学': 130},
        ranks: const {'语文': SubjectRank(classRank: 5, classAvg: 96.5)},
        gradeSize: 400,
      );
      final store = JijiStore(exams: [e]);
      final round = JijiStore.fromJson(store.toJson());
      expect(round.exams.length, 1);
      expect(round.exams.first.scores['语文'], 118.5);
      expect(round.exams.first.ranks['语文']!.classAvg, 96.5);
      expect(round.exams.first.subjects.length, 3);
    });
  });
}
