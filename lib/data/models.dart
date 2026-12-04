/// 数据模型。
///
/// 所有结构都带 [kSchemaVersion]，并且迁移是逐级前进的（v1→v2→v3），
/// 因为纯本地应用最惨的事故是：发个新版本，学生更新后旧数据读不出来。
library;

import 'dart:convert';

const int kSchemaVersion = 1;

enum ExamKind { monthly, midterm, finalExam, mock, joint, other }

extension ExamKindLabel on ExamKind {
  String get label => switch (this) {
        ExamKind.monthly => '月考',
        ExamKind.midterm => '期中',
        ExamKind.finalExam => '期末',
        ExamKind.mock => '模考',
        ExamKind.joint => '联考',
        ExamKind.other => '其他',
      };
}

enum SubjectCategory { core, firstChoice, secondChoice, legacy }

extension SubjectCategoryLabel on SubjectCategory {
  String get label => switch (this) {
        SubjectCategory.core => '必考',
        SubjectCategory.firstChoice => '首选',
        SubjectCategory.secondChoice => '再选',
        SubjectCategory.legacy => '文理',
      };
}

/// 一门科目的配置快照。
///
/// 满分按考试存快照，而不是全局唯一——英语听说是否计入、化学是否改满分，
/// 三年里都可能变。不做快照，历史数据就废了。
class SubjectSpec {
  const SubjectSpec({
    required this.name,
    required this.fullMark,
    this.category = SubjectCategory.core,
    this.isGraded = false,
  });

  final String name;
  final int fullMark;
  final SubjectCategory category;
  final bool isGraded;

  Map<String, dynamic> toJson() => {
        'n': name,
        'f': fullMark,
        'c': category.name,
        'g': isGraded,
      };

  factory SubjectSpec.fromJson(Map<String, dynamic> j) => SubjectSpec(
        name: j['n'] as String,
        fullMark: j['f'] as int,
        category: SubjectCategory.values.firstWhere(
          (e) => e.name == (j['c'] ?? 'core'),
          orElse: () => SubjectCategory.core,
        ),
        isGraded: j['g'] as bool? ?? false,
      );
}

/// 一次考试。
class Exam {
  Exam({
    required this.id,
    required this.name,
    required this.date,
    required this.kind,
    required this.subjects,
    this.scores = const {},
    this.ranks = const {},
    this.note,
    this.gradeSize,
    this.classSize,
    this.isDraft = false,
    this.createdAt,
  });

  final String id;
  final String name;
  final DateTime date;
  final ExamKind kind;

  /// 科目快照，顺序即录入顺序。
  final List<SubjectSpec> subjects;

  /// 科目名 -> 分数。缺考不写入。
  final Map<String, double> scores;

  /// 科目名 -> (班排, 年排)。任一项可为 null。
  final Map<String, SubjectRank> ranks;

  final String? note;

  /// 这两个是「每次考试」的人数快照，因为合并校、联考会变。
  final int? gradeSize;
  final int? classSize;

  final bool isDraft;
  final DateTime? createdAt;

  int get filledCount => scores.length;
  int get totalCount => subjects.length;
  double get progress => subjects.isEmpty ? 0 : filledCount / totalCount;

  bool get isComplete => filledCount == totalCount && totalCount > 0;

  /// 总分（原始分简单相加）。赋分科目录的已是赋分。
  double get totalScore => scores.values.fold(0, (a, b) => a + b);

  double get totalFullMark =>
      subjects.fold(0, (a, s) => a + s.fullMark);

  Exam copyWith({
    String? name,
    DateTime? date,
    ExamKind? kind,
    List<SubjectSpec>? subjects,
    Map<String, double>? scores,
    Map<String, SubjectRank>? ranks,
    String? note,
    int? gradeSize,
    int? classSize,
    bool? isDraft,
  }) =>
      Exam(
        id: id,
        name: name ?? this.name,
        date: date ?? this.date,
        kind: kind ?? this.kind,
        subjects: subjects ?? this.subjects,
        scores: scores ?? this.scores,
        ranks: ranks ?? this.ranks,
        note: note ?? this.note,
        gradeSize: gradeSize ?? this.gradeSize,
        classSize: classSize ?? this.classSize,
        isDraft: isDraft ?? this.isDraft,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'date': date.toIso8601String(),
        'kind': kind.name,
        'subjects': subjects.map((s) => s.toJson()).toList(),
        'scores': scores,
        'ranks': ranks.map((k, v) => MapEntry(k, v.toJson())),
        'note': note,
        'gradeSize': gradeSize,
        'classSize': classSize,
        'isDraft': isDraft,
        'createdAt': createdAt?.toIso8601String(),
      };

  factory Exam.fromJson(Map<String, dynamic> j) {
    final rawScores = (j['scores'] as Map?) ?? {};
    final rawRanks = (j['ranks'] as Map?) ?? {};
    return Exam(
      id: j['id'] as String,
      name: j['name'] as String,
      date: DateTime.parse(j['date'] as String),
      kind: ExamKind.values.firstWhere(
        (e) => e.name == j['kind'],
        orElse: () => ExamKind.other,
      ),
      subjects: (j['subjects'] as List)
          .map((e) => SubjectSpec.fromJson(e as Map<String, dynamic>))
          .toList(),
      scores: rawScores.map(
        (k, v) => MapEntry(k as String, (v as num).toDouble()),
      ),
      ranks: rawRanks.map(
        (k, v) => MapEntry(
          k as String,
          SubjectRank.fromJson(v as Map<String, dynamic>),
        ),
      ),
      note: j['note'] as String?,
      gradeSize: j['gradeSize'] as int?,
      classSize: j['classSize'] as int?,
      isDraft: j['isDraft'] as bool? ?? false,
      createdAt: j['createdAt'] != null
          ? DateTime.parse(j['createdAt'] as String)
          : null,
    );
  }
}

class SubjectRank {
  const SubjectRank({this.classRank, this.gradeRank, this.classAvg});

  final int? classRank;
  final int? gradeRank;

  /// 班平均分。这个字段价值很高：有了它，即使拿不到年级数据，
  /// 也能估出相对位置。
  final double? classAvg;

  bool get isEmpty =>
      classRank == null && gradeRank == null && classAvg == null;

  Map<String, dynamic> toJson() => {
        'cr': classRank,
        'gr': gradeRank,
        'ca': classAvg,
      };

  factory SubjectRank.fromJson(Map<String, dynamic> j) => SubjectRank(
        classRank: j['cr'] as int?,
        gradeRank: j['gr'] as int?,
        classAvg: (j['ca'] as num?)?.toDouble(),
      );
}

/// 用户档案。
class Profile {
  const Profile({
    this.name = '',
    this.province = '',
    this.subjects = const [],
    this.gradeSize,
    this.classSize,
  });

  final String name;
  final String province;
  final List<SubjectSpec> subjects;
  final int? gradeSize;
  final int? classSize;

  bool get isConfigured => province.isNotEmpty && subjects.isNotEmpty;

  Profile copyWith({
    String? name,
    String? province,
    List<SubjectSpec>? subjects,
    int? gradeSize,
    int? classSize,
  }) =>
      Profile(
        name: name ?? this.name,
        province: province ?? this.province,
        subjects: subjects ?? this.subjects,
        gradeSize: gradeSize ?? this.gradeSize,
        classSize: classSize ?? this.classSize,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'province': province,
        'subjects': subjects.map((s) => s.toJson()).toList(),
        'gradeSize': gradeSize,
        'classSize': classSize,
      };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        name: j['name'] as String? ?? '',
        province: j['province'] as String? ?? '',
        subjects: ((j['subjects'] as List?) ?? [])
            .map((e) => SubjectSpec.fromJson(e as Map<String, dynamic>))
            .toList(),
        gradeSize: j['gradeSize'] as int?,
        classSize: j['classSize'] as int?,
      );
}

/// 整个档案库，也是导出文件的格式。
class JijiStore {
  const JijiStore({
    this.version = kSchemaVersion,
    this.profile = const Profile(),
    this.exams = const [],
    this.lastBackupAt,
  });

  final int version;
  final Profile profile;
  final List<Exam> exams;
  final DateTime? lastBackupAt;

  Map<String, dynamic> toJson() => {
        'app': 'jiji',
        'version': version,
        'profile': profile.toJson(),
        'exams': exams.map((e) => e.toJson()).toList(),
        'lastBackupAt': lastBackupAt?.toIso8601String(),
        'exportedAt': DateTime.now().toIso8601String(),
      };

  factory JijiStore.fromJson(Map<String, dynamic> j) {
    final rawExams = (j['exams'] as List?) ?? [];
    return JijiStore(
      version: j['version'] as int? ?? 1,
      profile: j['profile'] != null
          ? Profile.fromJson(j['profile'] as Map<String, dynamic>)
          : const Profile(),
      exams: rawExams
          .map((e) => Exam.fromJson(e as Map<String, dynamic>))
          .toList(),
      lastBackupAt: j['lastBackupAt'] != null
          ? DateTime.parse(j['lastBackupAt'] as String)
          : null,
    );
  }

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());
}
