/// 省份 / 高考模式配置。
///
/// 这是整个工程里唯一「会过期」的数据。政策会变，所以全部集中在这一个文件里，
/// 改数据不需要碰任何逻辑代码。
///
/// 注意：选省只是给一个默认值，界面上永远允许手动覆盖
/// （复读生、跨省转学、过渡期都会有例外）。
library;

import 'models.dart';

export 'models.dart' show SubjectSpec, SubjectCategory;

enum ExamMode {
  /// 3+1+2：语数外 + 物理/历史二选一 + 其余四选二
  threeOneTwo,

  /// 3+3：语数外 + 六选三（浙江为七选三）
  threeThree,

  /// 老高考：文理分科
  legacy,
}

extension ExamModeLabel on ExamMode {
  String get label => switch (this) {
        ExamMode.threeOneTwo => '3+1+2',
        ExamMode.threeThree => '3+3',
        ExamMode.legacy => '老高考',
      };

  String get description => switch (this) {
        ExamMode.threeOneTwo => '语数外 + 物理/历史二选一 + 四选二',
        ExamMode.threeThree => '语数外 + 六选三（自由组合）',
        ExamMode.legacy => '文科：语数外 + 政史地；理科：语数外 + 物化生',
      };
}

/// 一门可选的选考科目。
class ElectiveSubject {
  const ElectiveSubject(this.name, {this.fullMark = 100, this.isGraded = true});

  final String name;

  /// 满分。上海选考为 70，其余省份多为 100。
  final int fullMark;

  /// 是否为等级赋分科目。
  ///
  /// 注意：绩记不自己算赋分——那需要全年级原始分分布，拿不到。
  /// 成绩单上印的赋分是多少，学生就录多少。
  final bool isGraded;
}

class ProvinceConfig {
  const ProvinceConfig({
    required this.province,
    required this.mode,
    required this.cohort,
    this.coreFullMark = const {'语文': 150, '数学': 150, '外语': 150},
    this.firstChoice = const [],
    this.secondChoice = const [],
    this.legacyHumanities = const [],
    this.legacyScience = const [],
    this.secondChoicePick = 2,
    this.note,
  });

  final String province;
  final ExamMode mode;

  /// 首次实行该模式的年份。0 表示尚未改革。
  final int cohort;

  final Map<String, int> coreFullMark;
  final List<ElectiveSubject> firstChoice;
  final List<ElectiveSubject> secondChoice;
  final int secondChoicePick;

  // 老高考
  final List<String> legacyHumanities;
  final List<String> legacyScience;

  final String? note;
}

const _p = ElectiveSubject('物理');
const _h = ElectiveSubject('历史');
const _chem = ElectiveSubject('化学');
const _bio = ElectiveSubject('生物');
const _politics = ElectiveSubject('思想政治');
const _geo = ElectiveSubject('地理');
const _tech = ElectiveSubject('技术');

/// 全部省份。按首次实行年份排序。
const List<ProvinceConfig> kProvinces = [
  // ── 3+3 ──────────────────────────────────────────
  ProvinceConfig(
    province: '上海',
    mode: ExamMode.threeThree,
    cohort: 2017,
    coreFullMark: {'语文': 150, '数学': 150, '外语': 150},
    secondChoice: [
      ElectiveSubject('物理', fullMark: 70),
      ElectiveSubject('化学', fullMark: 70),
      ElectiveSubject('生物', fullMark: 70),
      ElectiveSubject('思想政治', fullMark: 70),
      ElectiveSubject('历史', fullMark: 70),
      ElectiveSubject('地理', fullMark: 70),
    ],
    secondChoicePick: 3,
    note: '选考每门满分 70，总分 660',
  ),
  ProvinceConfig(
    province: '浙江',
    mode: ExamMode.threeThree,
    cohort: 2017,
    secondChoice: [
      _p, _chem, _bio, _politics, _h, _geo, _tech,
    ],
    secondChoicePick: 3,
    note: '七选三，比其余省份多一门「技术」',
  ),
  ProvinceConfig(
    province: '北京',
    mode: ExamMode.threeThree,
    cohort: 2020,
    secondChoice: [_p, _chem, _bio, _politics, _h, _geo],
    secondChoicePick: 3,
  ),
  ProvinceConfig(
    province: '天津',
    mode: ExamMode.threeThree,
    cohort: 2020,
    secondChoice: [_p, _chem, _bio, _politics, _h, _geo],
    secondChoicePick: 3,
  ),
  ProvinceConfig(
    province: '山东',
    mode: ExamMode.threeThree,
    cohort: 2020,
    secondChoice: [_p, _chem, _bio, _politics, _h, _geo],
    secondChoicePick: 3,
  ),
  ProvinceConfig(
    province: '海南',
    mode: ExamMode.threeThree,
    cohort: 2020,
    secondChoice: [_p, _chem, _bio, _politics, _h, _geo],
    secondChoicePick: 3,
    note: '采用 900 分标准分制，与其余省份不同',
  ),

  // ── 3+1+2 ────────────────────────────────────────
  ProvinceConfig(
    province: '河北', mode: ExamMode.threeOneTwo, cohort: 2021,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '辽宁', mode: ExamMode.threeOneTwo, cohort: 2021,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '江苏', mode: ExamMode.threeOneTwo, cohort: 2021,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '福建', mode: ExamMode.threeOneTwo, cohort: 2021,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '湖北', mode: ExamMode.threeOneTwo, cohort: 2021,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '湖南', mode: ExamMode.threeOneTwo, cohort: 2021,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '广东', mode: ExamMode.threeOneTwo, cohort: 2021,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '重庆', mode: ExamMode.threeOneTwo, cohort: 2021,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),

  ProvinceConfig(
    province: '甘肃', mode: ExamMode.threeOneTwo, cohort: 2024,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '吉林', mode: ExamMode.threeOneTwo, cohort: 2024,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '黑龙江', mode: ExamMode.threeOneTwo, cohort: 2024,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '安徽', mode: ExamMode.threeOneTwo, cohort: 2024,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '江西', mode: ExamMode.threeOneTwo, cohort: 2024,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '贵州', mode: ExamMode.threeOneTwo, cohort: 2024,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '广西', mode: ExamMode.threeOneTwo, cohort: 2024,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),

  ProvinceConfig(
    province: '山西', mode: ExamMode.threeOneTwo, cohort: 2025,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '内蒙古', mode: ExamMode.threeOneTwo, cohort: 2025,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '河南', mode: ExamMode.threeOneTwo, cohort: 2025,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '四川', mode: ExamMode.threeOneTwo, cohort: 2025,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '云南', mode: ExamMode.threeOneTwo, cohort: 2025,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '陕西', mode: ExamMode.threeOneTwo, cohort: 2025,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '青海', mode: ExamMode.threeOneTwo, cohort: 2025,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),
  ProvinceConfig(
    province: '宁夏', mode: ExamMode.threeOneTwo, cohort: 2025,
    firstChoice: [_p, _h],
    secondChoice: [_chem, _bio, _politics, _geo],
  ),

  // ── 老高考 ───────────────────────────────────────
  ProvinceConfig(
    province: '西藏', mode: ExamMode.legacy, cohort: 0,
    legacyHumanities: ['语文', '数学', '外语', '政治', '历史', '地理'],
    legacyScience: ['语文', '数学', '外语', '物理', '化学', '生物'],
    note: '尚未实行新高考',
  ),
  ProvinceConfig(
    province: '新疆', mode: ExamMode.legacy, cohort: 0,
    legacyHumanities: ['语文', '数学', '外语', '政治', '历史', '地理'],
    legacyScience: ['语文', '数学', '外语', '物理', '化学', '生物'],
    note: '尚未实行新高考',
  ),
];

/// 提供一个「不想选省」的兜底：按 3+1+2 通用配置。
ProvinceConfig get kFallbackProvince => ProvinceConfig(
      province: '通用',
      mode: ExamMode.threeOneTwo,
      cohort: 0,
      firstChoice: [_p, _h],
      secondChoice: [_chem, _bio, _politics, _geo],
      note: '未选择省份，按通用 3+1+2 配置',
    );

ProvinceConfig? findProvince(String name) {
  for (final p in kProvinces) {
    if (p.province == name) return p;
  }
  return null;
}

/// 按省份生成默认科目清单。
///
/// [firstPick] 为 3+1+2 的物理/历史选择，[secondPicks] 为选考科目。
/// 老高考由 [trackIsScience] 决定。
List<SubjectSpec> buildSubjects(
  ProvinceConfig config, {
  String? firstPick,
  List<String> secondPicks = const [],
  bool? trackIsScience,
}) {
  final list = <SubjectSpec>[];

  config.coreFullMark.forEach((name, full) {
    list.add(SubjectSpec(name: name, fullMark: full, category: SubjectCategory.core));
  });

  switch (config.mode) {
    case ExamMode.threeOneTwo:
      if (firstPick != null) {
        final s = config.firstChoice.firstWhere((e) => e.name == firstPick);
        list.add(SubjectSpec(
          name: s.name,
          fullMark: s.fullMark,
          category: SubjectCategory.firstChoice,
          isGraded: false, // 首选科目按原始分计入
        ));
      }
      for (final pick in secondPicks) {
        final s = config.secondChoice.firstWhere((e) => e.name == pick);
        list.add(SubjectSpec(
          name: s.name,
          fullMark: s.fullMark,
          category: SubjectCategory.secondChoice,
          isGraded: s.isGraded,
        ));
      }
    case ExamMode.threeThree:
      for (final pick in secondPicks) {
        final s = config.secondChoice.firstWhere((e) => e.name == pick);
        list.add(SubjectSpec(
          name: s.name,
          fullMark: s.fullMark,
          category: SubjectCategory.secondChoice,
          isGraded: s.isGraded,
        ));
      }
    case ExamMode.legacy:
      final sci = trackIsScience ?? true;
      final names =
          sci ? config.legacyScience : config.legacyHumanities;
      for (final n in names) {
        final isCore = n == '语文' || n == '数学' || n == '外语';
        if (isCore) continue; // 已在 core 里
        list.add(SubjectSpec(
          name: n,
          fullMark: 100,
          category: SubjectCategory.legacy,
          isGraded: false,
        ));
      }
  }

  return list;
}
