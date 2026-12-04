import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/models.dart';
import '../theme/tokens.dart';
import '../widgets/seal.dart';

/// 录入页。
///
/// 设计前提：学生手上只有一张纸质成绩单或一张照片。
/// 所以：
///  · 默认只显示「科目 + 分数」两列，排名/均分收进「补充信息」
///  · 数字键盘常驻，Enter / 下一项 自动跳下一科
///  · 允许存草稿（成绩单可能分几次拿到）
class EntryPage extends StatefulWidget {
  const EntryPage({
    super.key,
    required this.subjects,
    this.existing,
    this.profileName = '',
    this.gradeSize,
    this.classSize,
  });

  final List<SubjectSpec> subjects;
  final Exam? existing;
  final String profileName;
  final int? gradeSize;
  final int? classSize;

  @override
  State<EntryPage> createState() => _EntryPageState();
}

class _EntryPageState extends State<EntryPage> {
  late final List<TextEditingController> _scoreCtrls;
  late final List<TextEditingController> _classRankCtrls;
  late final List<TextEditingController> _gradeRankCtrls;
  late final List<TextEditingController> _classAvgCtrls;
  late final List<FocusNode> _focusNodes;

  final _examNameCtrl = TextEditingController();
  final _gradeSizeCtrl = TextEditingController();
  final _classSizeCtrl = TextEditingController();

  ExamKind _kind = ExamKind.monthly;
  DateTime _date = DateTime.now();
  bool _showExtra = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final n = widget.subjects.length;
    _scoreCtrls =
        List.generate(n, (i) => TextEditingController());
    _classRankCtrls = List.generate(n, (i) => TextEditingController());
    _gradeRankCtrls = List.generate(n, (i) => TextEditingController());
    _classAvgCtrls = List.generate(n, (i) => TextEditingController());
    _focusNodes = List.generate(n, (i) => FocusNode());

    _gradeSizeCtrl.text = widget.gradeSize?.toString() ?? '';
    _classSizeCtrl.text = widget.classSize?.toString() ?? '';

    final e = widget.existing;
    if (e != null) {
      _examNameCtrl.text = e.name;
      _kind = e.kind;
      _date = e.date;
      for (var i = 0; i < widget.subjects.length; i++) {
        final name = widget.subjects[i].name;
        final sc = e.scores[name];
        if (sc != null) {
          _scoreCtrls[i].text = _trimNum(sc);
        }
        final r = e.ranks[name];
        if (r != null) {
          if (r.classRank != null) _classRankCtrls[i].text = '${r.classRank}';
          if (r.gradeRank != null) _gradeRankCtrls[i].text = '${r.gradeRank}';
          if (r.classAvg != null) _classAvgCtrls[i].text = _trimNum(r.classAvg!);
          if (!r.isEmpty) _showExtra = true;
        }
      }
      if (e.gradeSize != null) _gradeSizeCtrl.text = '${e.gradeSize}';
      if (e.classSize != null) _classSizeCtrl.text = '${e.classSize}';
    } else {
      _examNameCtrl.text = _defaultName(_kind, _date);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scoreCtrls.isNotEmpty) _focusNodes.first.requestFocus();
    });
  }

  String _trimNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  String _defaultName(ExamKind k, DateTime d) =>
      '${d.month}月${k == ExamKind.other ? '' : k.label}';

  @override
  void dispose() {
    for (final c in _scoreCtrls) {
      c.dispose();
    }
    for (final c in _classRankCtrls) {
      c.dispose();
    }
    for (final c in _gradeRankCtrls) {
      c.dispose();
    }
    for (final c in _classAvgCtrls) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    _examNameCtrl.dispose();
    _gradeSizeCtrl.dispose();
    _classSizeCtrl.dispose();
    super.dispose();
  }

  bool _scoreFilled(int i) => _scoreCtrls[i].text.trim().isNotEmpty;

  int get _filled => _scoreCtrls.where((c) => c.text.trim().isNotEmpty).length;

  Exam _buildExam({required bool draft}) {
    final subjectNames = widget.subjects.map((s) => s.name).toList();
    final scores = <String, double>{};
    final ranks = <String, SubjectRank>{};

    for (var i = 0; i < subjectNames.length; i++) {
      final raw = _scoreCtrls[i].text.trim();
      if (raw.isNotEmpty) {
        final v = double.tryParse(raw);
        if (v != null) scores[subjectNames[i]] = v;
      }
      final cr = int.tryParse(_classRankCtrls[i].text.trim());
      final gr = int.tryParse(_gradeRankCtrls[i].text.trim());
      final ca = double.tryParse(_classAvgCtrls[i].text.trim());
      if (cr != null || gr != null || ca != null) {
        ranks[subjectNames[i]] =
            SubjectRank(classRank: cr, gradeRank: gr, classAvg: ca);
      }
    }

    return Exam(
      id: widget.existing?.id ??
          'exam_${DateTime.now().microsecondsSinceEpoch}',
      name: _examNameCtrl.text.trim().isEmpty
          ? _defaultName(_kind, _date)
          : _examNameCtrl.text.trim(),
      date: _date,
      kind: _kind,
      subjects: widget.subjects,
      scores: scores,
      ranks: ranks,
      gradeSize: int.tryParse(_gradeSizeCtrl.text.trim()),
      classSize: int.tryParse(_classSizeCtrl.text.trim()),
      isDraft: draft,
    );
  }

  void _save({required bool draft}) {
    if (_filled == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('至少录入一科分数')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    if (draft) {
      Navigator.of(context).pop(_buildExam(draft: true));
      return;
    }
    setState(() => _saved = true);
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      Navigator.of(context).pop(_buildExam(draft: false));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? '录入成绩' : '编辑成绩'),
        actions: [
          TextButton(
            onPressed: () => _save(draft: true),
            child: const Text('存草稿'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                JijiSpace.lg, JijiSpace.sm, JijiSpace.lg, 120),
              children: [
                _header(),
                const SizedBox(height: JijiSpace.lg),
                _progressBar(),
                const SizedBox(height: JijiSpace.lg),
                ..._subjectFields(),
                const SizedBox(height: JijiSpace.xl),
                _extraSection(),
              ],
            ),
          ),
          // 保存后的盖章覆盖层
          if (_saved)
            Positioned.fill(
              child: ColoredBox(
                color: Theme.of(context)
                    .scaffoldBackgroundColor
                    .withValues(alpha: 0.92),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedSeal(size: 96),
                      SizedBox(height: JijiSpace.lg),
                      Text('已存档',
                          style: TextStyle(
                              fontSize: 15, color: JijiColors.inkSoft)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum:
            const EdgeInsets.fromLTRB(JijiSpace.lg, 0, JijiSpace.lg, JijiSpace.lg),
        child: FilledButton(
          onPressed: _saved ? null : () => _save(draft: false),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
            ),
          ),
          child: Text(_filled == widget.subjects.length
              ? '保存（$_filled/${widget.subjects.length}）'
              : '保存当前进度（$_filled/${widget.subjects.length}）'),
        ),
      ),
    );
  }

  Widget _header() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _examNameCtrl,
          style: theme.textTheme.titleLarge,
          decoration: const InputDecoration(
            hintText: '考试名称',
            isDense: true,
          ),
        ),
        const SizedBox(height: JijiSpace.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_rounded, size: 15),
                label: Text('${_date.year}.${_date.month}.${_date.day}'),
              ),
            ),
            const SizedBox(width: JijiSpace.sm),
            Expanded(child: _kindDropdown()),
          ],
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Widget _kindDropdown() {
    return DropdownButtonFormField<ExamKind>(
      initialValue: _kind,
      isDense: true,
      decoration: const InputDecoration(isDense: true),
      items: [
        for (final k in ExamKind.values)
          DropdownMenuItem(value: k, child: Text(k.label, style: const TextStyle(fontSize: 14))),
      ],
      onChanged: (v) {
        if (v != null) {
          setState(() {
            _kind = v;
            if (widget.existing == null) {
              _examNameCtrl.text = _defaultName(v, _date);
            }
          });
        }
      },
    );
  }

  Widget _progressBar() {
    final p = widget.subjects.isEmpty
        ? 0.0
        : _filled / widget.subjects.length;
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: p),
              duration: JijiMotion.normal,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 3,
                backgroundColor:
                    JijiColors.inkFaint.withValues(alpha: 0.15),
                valueColor: const AlwaysStoppedAnimation(JijiColors.vermillion),
              ),
            ),
          ),
        ),
        const SizedBox(width: JijiSpace.md),
        Text(
          '$_filled/${widget.subjects.length}',
          style: const TextStyle(
            fontSize: 12,
            color: JijiColors.inkFaint,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  List<Widget> _subjectFields() {
    final rows = <Widget>[];
    for (var i = 0; i < widget.subjects.length; i++) {
      rows.add(_subjectRow(i));
      rows.add(const SizedBox(height: JijiSpace.sm));
    }
    return rows;
  }

  Widget _subjectRow(int i) {
    final spec = widget.subjects[i];
    final dark = Theme.of(context).brightness == Brightness.dark;
    final filled = _scoreFilled(i);

    return Column(
      children: [
        AnimatedContainer(
          duration: JijiMotion.fast,
          padding: const EdgeInsets.symmetric(
              horizontal: JijiSpace.md, vertical: JijiSpace.sm),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1F1E23) : Colors.white,
            borderRadius: BorderRadius.circular(JijiSpace.radiusMd),
            border: Border.all(
              color: filled
                  ? JijiColors.vermillion.withValues(alpha: 0.35)
                  : (dark ? JijiColors.hairlineDark : JijiColors.hairline),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 74,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(spec.name,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w500)),
                    Text(
                      spec.isGraded ? '赋分 · 满${spec.fullMark}' : '满 ${spec.fullMark}',
                      style: const TextStyle(
                          fontSize: 10.5, color: JijiColors.inkFaint),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: JijiSpace.sm),
              Expanded(
                child: TextField(
                  controller: _scoreCtrls[i],
                  focusNode: _focusNodes[i],
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: i == widget.subjects.length - 1
                      ? TextInputAction.done
                      : TextInputAction.next,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    hintText: '—',
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    suffixText: '/ ${spec.fullMark}',
                    suffixStyle: const TextStyle(
                        fontSize: 11, color: JijiColors.inkFaint),
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) {
                    if (i < widget.subjects.length - 1) {
                      _focusNodes[i + 1].requestFocus();
                    } else {
                      FocusScope.of(context).unfocus();
                    }
                  },
                ),
              ),
              if (_showExtra)
                SizedBox(
                  width: 70,
                  child: TextField(
                    controller: _gradeRankCtrls[i],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                        fontSize: 13,
                        fontFeatures: [FontFeature.tabularFigures()]),
                    decoration: const InputDecoration(
                      hintText: '年排 —',
                      hintStyle: const TextStyle(
                          fontSize: 10.5, color: JijiColors.inkFaint),
                      isDense: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                  ),
                ),
            ],
          ),
        ),
        if (_showExtra)
          AnimatedSize(
            duration: JijiMotion.normal,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.fromLTRB(
                  JijiSpace.md, JijiSpace.xs, JijiSpace.md, JijiSpace.xs),
              decoration: BoxDecoration(
                color: JijiColors.inkFaint.withValues(alpha: 0.05),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(JijiSpace.radiusMd),
                  bottomRight: Radius.circular(JijiSpace.radiusMd),
                ),
              ),
              child: Row(
                children: [
                  _minorField(_classRankCtrls[i], '班排'),
                  const SizedBox(width: JijiSpace.md),
                  _minorField(_classAvgCtrls[i], '班均分'),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _minorField(TextEditingController c, String label) {
    return Expanded(
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 10.5, color: JijiColors.inkFaint)),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: c,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.end,
              style: const TextStyle(
                  fontSize: 12.5,
                  fontFeatures: [FontFeature.tabularFigures()]),
              decoration: const InputDecoration(
                hintText: '—',
                hintStyle:
                    TextStyle(fontSize: 12, color: JijiColors.inkFaint),
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 6),
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );
  }

  Widget _extraSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(JijiSpace.radiusSm),
          onTap: () => setState(() => _showExtra = !_showExtra),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: JijiSpace.sm),
            child: Row(
              children: [
                Icon(
                  _showExtra
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 18,
                  color: JijiColors.inkSoft,
                ),
                const SizedBox(width: 6),
                const Text(
                  '补充信息：排名与均分',
                  style: TextStyle(fontSize: 13, color: JijiColors.inkSoft),
                ),
              ],
            ),
          ),
        ),
        if (_showExtra) ...[
          const SizedBox(height: JijiSpace.sm),
          Row(
            children: [
              Expanded(
                child: _numField(_gradeSizeCtrl, '年级人数', '全局只需填一次'),
              ),
              const SizedBox(width: JijiSpace.sm),
              Expanded(
                child: _numField(_classSizeCtrl, '班级人数', '可选'),
              ),
            ],
          ),
          const SizedBox(height: JijiSpace.sm),
          Container(
            padding: const EdgeInsets.all(JijiSpace.md),
            decoration: BoxDecoration(
              color: JijiColors.inkFaint.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(JijiSpace.radiusSm),
            ),
            child: const Text(
              '有了年级排名 + 年级人数，绩记才能算出「百分位」——'
              '这是跨卷比较唯一可靠的刻度。没有也能用，只是可比性会标为「低」。',
              style: TextStyle(fontSize: 11.5, color: JijiColors.inkSoft, height: 1.5),
            ),
          ),
        ],
      ],
    );
  }

  Widget _numField(TextEditingController c, String hint, String helper) {
    return TextField(
      controller: c,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        hintText: hint,
        helperText: helper,
        helperStyle:
            const TextStyle(fontSize: 10, color: JijiColors.inkFaint),
        isDense: true,
      ),
    );
  }
}
