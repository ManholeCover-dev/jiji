import 'package:flutter/material.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'entry_page.dart';
import 'overview_page.dart';
import 'province_picker_page.dart';
import 'settings_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});

  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    final pages = [
      OverviewPage(state: state),
      ExamListPage(state: state),
      SettingsPage(
        state: state,
        onReset: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProvincePickerPage(
              initial: state.profile,
              onDone: (p) async {
                await state.updateProfile(p);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          ),
        ),
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: _index == 2
          ? null
          : FloatingActionButton(
              onPressed: state.profile.subjects.isEmpty
                  ? null
                  : () => _openEntry(context),
              backgroundColor: JijiColors.vermillion,
              foregroundColor: Colors.white,
              elevation: 2,
              shape: const CircleBorder(),
              child: const Icon(Icons.add_rounded, size: 26),
            ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: dark ? JijiColors.paperDark : Colors.white,
          border: Border(
            top: BorderSide(
                color:
                    dark ? JijiColors.hairlineDark : JijiColors.hairline),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                _navItem(0, Icons.show_chart_rounded, '总览'),
                _navItem(1, Icons.list_alt_rounded, '记录'),
                _navItem(2, Icons.tune_rounded, '设置'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i, IconData icon, String label) {
    final selected = _index == i;
    final color =
        selected ? JijiColors.vermillion : JijiColors.inkFaint;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _index = i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.0 : 0.94,
              duration: JijiMotion.fast,
              child: Icon(icon, size: 21, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEntry(BuildContext context) async {
    final profile = state.profile;
    final exam = await Navigator.of(context).push<Exam>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => EntryPage(
          subjects: profile.subjects,
          profileName: profile.name,
          gradeSize: profile.gradeSize,
          classSize: profile.classSize,
        ),
      ),
    );
    if (exam != null) {
      await state.upsertExam(exam);
      if (mounted) setState(() => _index = 0);
    }
  }
}
