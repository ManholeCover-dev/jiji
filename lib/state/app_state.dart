import 'package:flutter/foundation.dart';

import '../data/demo_data.dart';
import '../data/models.dart';
import '../data/repository.dart';

/// 应用状态。
///
/// 刻意不用 Riverpod——首版依赖越少越好编译越稳，而且这是个数据量很小的
/// 本地应用，ChangeNotifier 完全够用。将来要换，改这一层即可。
class AppState extends ChangeNotifier {
  AppState(this._repo);

  final JijiRepository _repo;

  JijiStore _store = const JijiStore();
  bool _loading = true;
  bool _darkMode = false;

  JijiStore get store => _store;
  Profile get profile => _store.profile;
  List<Exam> get exams => _store.exams;
  bool get loading => _loading;
  bool get darkMode => _darkMode;

  bool get hasProfile => _store.profile.isConfigured;

  /// 按日期倒序，最新在前。
  List<Exam> get examsDesc {
    final list = [..._store.exams]..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Exam? get latestExam => examsDesc.isEmpty ? null : examsDesc.first;

  Exam? get previousOfLatest {
    final list = examsDesc;
    return list.length < 2 ? null : list[1];
  }

  /// 某次考试之前（不含自己）的历史，按时间正序。
  List<Exam> historyBefore(Exam exam) {
    final list = examsDesc.where((e) => e.date.isBefore(exam.date)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  Future<void> init() async {
    _store = await _repo.load();
    final prefs = await _repo.readDarkMode();
    _darkMode = prefs;
    _loading = false;
    notifyListeners();
  }

  void toggleDark() {
    _darkMode = !_darkMode;
    notifyListeners();
    _repo.writeDarkMode(_darkMode);
  }

  Future<void> updateProfile(Profile profile) async {
    _store = JijiStore(
      version: _store.version,
      profile: profile,
      exams: _store.exams,
      lastBackupAt: _store.lastBackupAt,
    );
    notifyListeners();
    await _repo.saveWithBackup(_store);
  }

  Future<void> upsertExam(Exam exam) async {
    final list = [..._store.exams];
    final idx = list.indexWhere((e) => e.id == exam.id);
    if (idx >= 0) {
      list[idx] = exam;
    } else {
      list.add(exam);
    }
    _store = JijiStore(
      version: _store.version,
      profile: _store.profile,
      exams: list,
      lastBackupAt: _store.lastBackupAt,
    );
    notifyListeners();
    await _repo.saveWithBackup(_store);
  }

  Future<void> deleteExam(String id) async {
    final list = _store.exams.where((e) => e.id != id).toList();
    _store = JijiStore(
      version: _store.version,
      profile: _store.profile,
      exams: list,
      lastBackupAt: _store.lastBackupAt,
    );
    notifyListeners();
    await _repo.saveWithBackup(_store);
  }

  String exportJson() => _repo.exportJson(_store);

  /// 载入示例数据，让新用户先看到完整效果。
  Future<void> loadDemo() async {
    _store = buildDemoStore();
    notifyListeners();
    await _repo.saveWithBackup(_store);
  }

  Future<void> clearAll() async {
    _store = const JijiStore();
    notifyListeners();
    await _repo.clear();
  }

  /// 备份提示。超过 14 天出现一条安静细条，不弹窗。
  String get lastBackupLabel {
    final at = _store.lastBackupAt;
    if (at == null) return '还没有备份过';
    final days = DateTime.now().difference(at).inDays;
    if (days <= 0) return '今天备份过';
    if (days == 1) return '上次备份：昨天';
    return '上次备份：$days 天前';
  }

  bool get backupOverdue {
    final at = _store.lastBackupAt;
    if (at == null) return _store.exams.isNotEmpty;
    return DateTime.now().difference(at).inDays > 14;
  }
}
