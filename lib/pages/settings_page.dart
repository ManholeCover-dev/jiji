import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/seal.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.state, required this.onReset});

  final AppState state;

  /// 重新配置省份（会回到省份选择页）。
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final p = state.profile;
    final theme = Theme.of(context);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          JijiSpace.lg, JijiSpace.sm, JijiSpace.lg, 100),
        children: [
          Row(
            children: [
              const SealStamp(size: 44, progress: 1, rotation: -0.06),
              const SizedBox(width: JijiSpace.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('绩记', style: theme.textTheme.titleLarge),
                  const Text('每一次考试，都算数',
                      style: TextStyle(
                          fontSize: 11.5, color: JijiColors.inkFaint)),
                ],
              ),
            ],
          ),
          const SizedBox(height: JijiSpace.xl),

          _card(context, [
            _kv('省份', p.province.isEmpty ? '未设置' : p.province),
            _kv('科目',
                p.subjects.map((s) => s.name).join(' · ')),
            _kv('年级人数', p.gradeSize?.toString() ?? '未填写'),
          ]),
          const SizedBox(height: JijiSpace.lg),

          _card(context, [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.place_outlined, size: 20),
              title: const Text('重新选择省份与科目',
                  style: TextStyle(fontSize: 14)),
              trailing: const Icon(Icons.chevron_right_rounded,
                  size: 18, color: JijiColors.inkFaint),
              onTap: onReset,
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.dark_mode_outlined, size: 20),
              title: const Text('暗色模式', style: TextStyle(fontSize: 14)),
              trailing: Switch(
                value: state.darkMode,
                onChanged: (_) => state.toggleDark(),
                activeThumbColor: JijiColors.vermillion,
              ),
            ),
          ]),
          const SizedBox(height: JijiSpace.lg),

          _card(context, [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.file_download_outlined, size: 20),
              title: const Text('导出备份', style: TextStyle(fontSize: 14)),
              subtitle: Text(
                state.lastBackupLabel,
                style: const TextStyle(fontSize: 11.5),
              ),
              trailing: const Icon(Icons.chevron_right_rounded,
                  size: 18, color: JijiColors.inkFaint),
              onTap: () => _showExport(context),
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.auto_awesome_outlined, size: 20),
              title: const Text('载入示例数据',
                  style: TextStyle(fontSize: 14)),
              subtitle: const Text('先看看有数据时是什么样子',
                  style: TextStyle(fontSize: 11.5)),
              onTap: () => _confirmLoadDemo(context),
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.delete_outline_rounded,
                  size: 20, color: JijiColors.vermillion),
              title: const Text('清空所有数据',
                  style: TextStyle(
                      fontSize: 14, color: JijiColors.vermillion)),
              onTap: () => _confirmClear(context),
            ),
          ]),

          const SizedBox(height: JijiSpace.xxl),
          const Center(
            child: Text(
              '所有数据只保存在这台手机上\n没有账号，也不会上传到任何服务器',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 11, height: 1.7, color: JijiColors.inkFaint),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, List<Widget> children) {
    final dark = Theme.of(context).brightness == Brightness.dark;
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
        children: children,
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: JijiSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Text(k,
                style: const TextStyle(
                    fontSize: 12.5, color: JijiColors.inkFaint)),
          ),
          Expanded(
            child: Text(v,
                style: const TextStyle(fontSize: 13, height: 1.5)),
          ),
        ],
      ),
    );
  }

  void _confirmLoadDemo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('载入示例数据？'),
        content: const Text('会用一套示例成绩覆盖当前数据。你的原始记录会被自动备份，可以再导出找回。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              state.loadDemo();
            },
            child: const Text('载入'),
          ),
        ],
      ),
    );
  }

  void _confirmClear(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空所有数据？'),
        content: const Text('所有考试记录都会被删除，且无法撤销。建议先导出备份。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              state.clearAll();
            },
            style:
                TextButton.styleFrom(foregroundColor: JijiColors.vermillion),
            child: const Text('清空'),
          ),
        ],
      ),
    );
  }

  void _showExport(BuildContext context) {
    final json = state.exportJson();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(JijiSpace.radiusLg)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, ctrl) => Padding(
          padding: const EdgeInsets.all(JijiSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('备份数据',
                  style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: JijiSpace.sm),
              const Text(
                '这是你的全部成绩数据。复制保存到微信「文件传输助手」或网盘，'
                '换手机时就能恢复。',
                style: TextStyle(
                    fontSize: 12, color: JijiColors.inkSoft, height: 1.6),
              ),
              const SizedBox(height: JijiSpace.lg),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(JijiSpace.md),
                  decoration: BoxDecoration(
                    color: JijiColors.inkFaint.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(JijiSpace.radiusSm),
                  ),
                  child: SingleChildScrollView(
                    controller: ctrl,
                    child: SelectableText(
                      json,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontFamily: 'monospace',
                        height: 1.5,
                        color: JijiColors.inkSoft,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: JijiSpace.md),
            ],
          ),
        ),
      ),
    );
  }
}
