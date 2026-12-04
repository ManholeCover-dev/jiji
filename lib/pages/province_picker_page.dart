import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/provinces.dart';
import '../theme/tokens.dart';
import '../widgets/seal.dart';

/// 首次启动的省份选择。
///
/// 选省只给默认值，永远允许手动覆盖——复读生、跨省转学、
/// 过渡期都有例外。
class ProvincePickerPage extends StatefulWidget {
  const ProvincePickerPage({
    super.key,
    required this.onDone,
    this.initial,
  });

  final void Function(Profile profile) onDone;
  final Profile? initial;

  @override
  State<ProvincePickerPage> createState() => _ProvincePickerPageState();
}

class _ProvincePickerPageState extends State<ProvincePickerPage> {
  ProvinceConfig? _config;
  String? _firstPick;
  final Set<String> _secondPicks = {};
  bool _scienceTrack = true;
  final _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _choose(ProvinceConfig c) {
    setState(() {
      _config = c;
      _firstPick = null;
      _secondPicks.clear();
      _scienceTrack = true;
    });
  }

  bool get _canContinue {
    final c = _config;
    if (c == null) return false;
    return switch (c.mode) {
      ExamMode.threeOneTwo =>
        _firstPick != null && _secondPicks.length == c.secondChoicePick,
      ExamMode.threeThree => _secondPicks.length == c.secondChoicePick,
      ExamMode.legacy => true,
    };
  }

  void _finish() {
    final c = _config!;
    final subjects = buildSubjects(
      c,
      firstPick: _firstPick,
      secondPicks: _secondPicks.toList(),
      trackIsScience: _scienceTrack,
    );
    widget.onDone(Profile(
      name: _nameCtrl.text.trim(),
      province: c.province,
      subjects: subjects,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? const Color(0xFFF2EFE8) : JijiColors.ink;

    return Scaffold(
      appBar: AppBar(
        title: const Text('建立档案'),
        leading: _config == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => setState(() => _config = null),
              ),
      ),
      body: SafeArea(
        child: _config == null ? _buildProvinceGrid(ink) : _buildSubjectPick(ink),
      ),
      bottomNavigationBar: _config == null || !_canContinue
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(
                  JijiSpace.lg, 0, JijiSpace.lg, JijiSpace.lg),
              child: FilledButton(
                onPressed: _finish,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
                  ),
                ),
                child: const Text('完成'),
              ),
            ),
    );
  }

  Widget _buildProvinceGrid(Color ink) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        JijiSpace.lg, JijiSpace.lg, JijiSpace.lg, JijiSpace.huge),
      children: [
        const SizedBox(height: JijiSpace.lg),
        Center(child: const AnimatedSeal(size: 76, autoPlay: true)),
        const SizedBox(height: JijiSpace.xl),
        Text(
          '你在哪个省份？',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: ink,
              ),
        ),
        const SizedBox(height: JijiSpace.sm),
        Text(
          '选省份只是为了自动带出选科模式和满分。之后随时可以改。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: JijiSpace.xl),
        for (final mode in [
          ExamMode.threeThree,
          ExamMode.threeOneTwo,
          ExamMode.legacy,
        ]) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: JijiSpace.sm),
            child: Text(
              mode.label,
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1.2,
                color: JijiColors.inkFaint,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Wrap(
            spacing: JijiSpace.sm,
            runSpacing: JijiSpace.sm,
            children: [
              for (final c in kProvinces.where((p) => p.mode == mode))
                _provinceChip(c, ink),
            ],
          ),
          const SizedBox(height: JijiSpace.xl),
        ],
      ],
    );
  }

  Widget _provinceChip(ProvinceConfig c, Color ink) {
    return InkWell(
      borderRadius: BorderRadius.circular(JijiSpace.radiusSm),
      onTap: () => _choose(c),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: _config?.province == c.province
              ? JijiColors.vermillion
              : Colors.transparent,
          border: Border.all(
            color: _config?.province == c.province
                ? JijiColors.vermillion
                : JijiColors.inkFaint.withValues(alpha: 0.35),
          ),
          borderRadius: BorderRadius.circular(JijiSpace.radiusSm),
        ),
        child: Text(
          c.province,
          style: TextStyle(
            fontSize: 14,
            color: _config?.province == c.province ? Colors.white : ink,
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectPick(Color ink) {
    final c = _config!;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        JijiSpace.lg, JijiSpace.lg, JijiSpace.lg, JijiSpace.huge),
      children: [
        Text(
          '${c.province} · ${c.mode.label}',
          style: theme.textTheme.titleLarge?.copyWith(color: ink),
        ),
        const SizedBox(height: 4),
        Text(c.mode.description, style: theme.textTheme.bodySmall),
        if (c.note != null) ...[
          const SizedBox(height: JijiSpace.sm),
          Container(
            padding: const EdgeInsets.all(JijiSpace.md),
            decoration: BoxDecoration(
              color: JijiColors.vermillionSoft,
              borderRadius: BorderRadius.circular(JijiSpace.radiusSm),
            ),
            child: Text(
              c.note!,
              style: const TextStyle(
                  fontSize: 12.5, color: JijiColors.vermillion),
            ),
          ),
        ],
        const SizedBox(height: JijiSpace.xl),

        if (c.mode == ExamMode.threeOneTwo) ...[
          _section('首选科目 · 选 1 门', accent: true),
          const SizedBox(height: JijiSpace.sm),
          Wrap(
            spacing: JijiSpace.sm,
            children: [
              for (final s in c.firstChoice)
                _pickChip(
                  s.name,
                  selected: _firstPick == s.name,
                  onTap: () => setState(() => _firstPick = s.name),
                ),
            ],
          ),
          const SizedBox(height: JijiSpace.xl),
        ],

        if (c.mode == ExamMode.threeOneTwo ||
            c.mode == ExamMode.threeThree) ...[
          _section(
            '再选科目 · 选 ${c.secondChoicePick} 门'
            '（${_secondPicks.length}/${c.secondChoicePick}）',
            accent: true,
          ),
          const SizedBox(height: JijiSpace.sm),
          Wrap(
            spacing: JijiSpace.sm,
            runSpacing: JijiSpace.sm,
            children: [
              for (final s in c.secondChoice)
                _pickChip(
                  s.name,
                  selected: _secondPicks.contains(s.name),
                  onTap: () => setState(() {
                    if (_secondPicks.contains(s.name)) {
                      _secondPicks.remove(s.name);
                    } else if (_secondPicks.length < c.secondChoicePick) {
                      _secondPicks.add(s.name);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: JijiSpace.sm),
          Text('等级赋分科目：录入成绩单上印的赋分，绩记不自己换算。',
              style: theme.textTheme.bodySmall),
        ],

        if (c.mode == ExamMode.legacy) ...[
          _section('文理分科', accent: true),
          const SizedBox(height: JijiSpace.sm),
          Row(
            children: [
              Expanded(
                child: _pickChip('理科',
                    selected: _scienceTrack,
                    expand: true,
                    onTap: () => setState(() => _scienceTrack = true)),
              ),
              const SizedBox(width: JijiSpace.sm),
              Expanded(
                child: _pickChip('文科',
                    selected: !_scienceTrack,
                    expand: true,
                    onTap: () => setState(() => _scienceTrack = false)),
              ),
            ],
          ),
        ],

        const SizedBox(height: JijiSpace.xxl),
        _section('备注（可选）'),
        const SizedBox(height: JijiSpace.sm),
        TextField(
          controller: _nameCtrl,
          decoration: const InputDecoration(hintText: '给自己起个称呼，可留空'),
        ),
      ],
    );
  }

  Widget _section(String text, {bool accent = false}) => Text(
        text,
        style: TextStyle(
          fontSize: 12,
          letterSpacing: 0.4,
          fontWeight: FontWeight.w600,
          color: accent ? JijiColors.inkSoft : JijiColors.inkFaint,
        ),
      );

  Widget _pickChip(
    String label, {
    required bool selected,
    required VoidCallback onTap,
    bool expand = false,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(JijiSpace.radiusSm),
      onTap: onTap,
      child: AnimatedContainer(
        duration: JijiMotion.fast,
        width: expand ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? JijiColors.vermillion : Colors.transparent,
          border: Border.all(
            color: selected
                ? JijiColors.vermillion
                : JijiColors.inkFaint.withValues(alpha: 0.35),
          ),
          borderRadius: BorderRadius.circular(JijiSpace.radiusSm),
        ),
        child: Text(
          label,
          textAlign: expand ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: 14.5,
            color: selected
                ? Colors.white
                : (dark ? const Color(0xFFF2EFE8) : JijiColors.ink),
          ),
        ),
      ),
    );
  }
}
