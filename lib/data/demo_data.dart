import 'models.dart';

/// 示例数据。
///
/// 新用户进来先看到「有数据时长什么样」，而不是六个空图表。
/// 设置里随时可以清空。
JijiStore buildDemoStore() {
  const subjects = [
    SubjectSpec(name: '语文', fullMark: 150, category: SubjectCategory.core),
    SubjectSpec(name: '数学', fullMark: 150, category: SubjectCategory.core),
    SubjectSpec(name: '外语', fullMark: 150, category: SubjectCategory.core),
    SubjectSpec(
        name: '物理', fullMark: 100, category: SubjectCategory.firstChoice),
    SubjectSpec(
        name: '化学',
        fullMark: 100,
        category: SubjectCategory.secondChoice,
        isGraded: true),
    SubjectSpec(
        name: '生物',
        fullMark: 100,
        category: SubjectCategory.secondChoice,
        isGraded: true),
  ];

  // 五场考试，每场都带年级排名。整体在缓慢进步，
  // 数学是明显优势科，物理一直是短板——这样诊断才有东西可说。
  final exams = <Exam>[
    _mk(
      id: 'demo_1',
      name: '9月开学考',
      date: DateTime(2026, 9, 8),
      kind: ExamKind.monthly,
      subjects: subjects,
      scores: const {
        '语文': 104, '数学': 112, '外语': 108, '物理': 61, '化学': 70, '生物': 68,
      },
      ranks: const {
        '语文': 342, '数学': 198, '外语': 268, '物理': 512, '化学': 296, '生物': 330,
      },
    ),
    _mk(
      id: 'demo_2',
      name: '10月月考',
      date: DateTime(2026, 10, 12),
      kind: ExamKind.monthly,
      subjects: subjects,
      scores: const {
        '语文': 109, '数学': 121, '外语': 112, '物理': 64, '化学': 74, '生物': 71,
      },
      ranks: const {
        '语文': 318, '数学': 162, '外语': 240, '物理': 486, '化学': 271, '生物': 305,
      },
    ),
    _mk(
      id: 'demo_3',
      name: '11月期中',
      date: DateTime(2026, 11, 9),
      kind: ExamKind.midterm,
      subjects: subjects,
      scores: const {
        '语文': 112, '数学': 128, '外语': 116, '物理': 66, '化学': 78, '生物': 73,
      },
      ranks: const {
        '语文': 295, '数学': 128, '外语': 221, '物理': 468, '化学': 243, '生物': 288,
      },
    ),
    _mk(
      id: 'demo_4',
      name: '12月月考',
      date: DateTime(2026, 12, 4),
      kind: ExamKind.monthly,
      subjects: subjects,
      scores: const {
        '语文': 118, '数学': 132, '外语': 121, '物理': 78, '化学': 82, '生物': 79,
      },
      ranks: const {
        '语文': 268, '数学': 105, '外语': 198, '物理': 421, '化学': 216, '生物': 262,
      },
    ),
  ];

  return JijiStore(
    profile: const Profile(
      name: '示例同学',
      province: '广东',
      subjects: subjects,
      gradeSize: 800,
      classSize: 50,
    ),
    exams: exams,
  );
}

Exam _mk({
  required String id,
  required String name,
  required DateTime date,
  required ExamKind kind,
  required List<SubjectSpec> subjects,
  required Map<String, double> scores,
  required Map<String, int> ranks,
}) {
  return Exam(
    id: id,
    name: name,
    date: date,
    kind: kind,
    subjects: subjects,
    scores: scores,
    ranks: ranks.map(
      (k, v) => MapEntry(k, SubjectRank(gradeRank: v)),
    ),
    gradeSize: 800,
    classSize: 50,
  );
}
