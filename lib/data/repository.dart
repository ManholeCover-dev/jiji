import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// 本地存储。
///
/// 纯本地、无账号、无服务器。JSON 存进 SharedPreferences。
/// 这个数据量（三年几百场考试）完全够用；将来真要换 SQLite，
/// 只要保持 [JijiRepository] 这个接口不变即可。
class JijiRepository {
  static const _key = 'jiji_store_v1';
  static const _backupKey = 'jiji_store_backup';
  static const _darkKey = 'jiji_dark_mode';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<JijiStore> load() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const JijiStore();

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return _migrate(decoded);
    } catch (e, st) {
      // 读不出来时，先保住原始数据，再退回空库。
      // 绝不静默丢数据。
      debugPrint('绩记: 读取失败, 原始数据已备份到 $_backupKey → $e\n$st');
      await prefs.setString(_backupKey, raw);
      return const JijiStore();
    }
  }

  /// 逐级迁移。永不跳级。
  JijiStore _migrate(Map<String, dynamic> raw) {
    var version = raw['version'] as int? ?? 1;

    // v1 → 当前：目前无需改写，占位以便将来接续。
    while (version < kSchemaVersion) {
      switch (version) {
        case 1:
          // 例：v1→v2 时在这里补字段
          version = 2;
          break;
        default:
          version = kSchemaVersion;
      }
      raw['version'] = version;
    }

    return JijiStore.fromJson(raw);
  }

  Future<void> save(JijiStore store) async {
    final prefs = await _prefs;
    await prefs.setString(_key, jsonEncode(store.toJson()));
  }

  Future<void> saveWithBackup(JijiStore store) async {
    final prefs = await _prefs;
    final current = prefs.getString(_key);
    if (current != null) {
      await prefs.setString(_backupKey, current);
    }
    await prefs.setString(_key, jsonEncode(store.toJson()));
  }

  Future<void> clear() async {
    final prefs = await _prefs;
    await prefs.remove(_key);
  }

  /// 导出成可读的 JSON 字符串。
  String exportJson(JijiStore store) => store.encode();

  // ── 界面偏好 ────────────────────────────────

  Future<bool> readDarkMode() async {
    final prefs = await _prefs;
    return prefs.getBool(_darkKey) ?? false;
  }

  Future<void> writeDarkMode(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_darkKey, value);
  }
}
