import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/haptics.dart';
import '../features/analytics/analytics_screen.dart';
import '../features/daily_log/daily_log_screen.dart';
import '../features/entry_sheet/quick_entry_sheet.dart';
import '../features/gcash_capture/gcash_capture_service.dart';
import '../features/home/home_screen.dart';
import '../features/savings_goal/savings_goal_screen.dart';
import '../state/finance_provider.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (GCashCaptureService.isSupportedPlatform) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          GCashCaptureService.syncCapturedDrafts(
            context.read<FinanceProvider>(),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        GCashCaptureService.isSupportedPlatform &&
        mounted) {
      GCashCaptureService.syncCapturedDrafts(context.read<FinanceProvider>());
    }
  }

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    AppHaptics.selection();
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            onOpenDailyLog: () => _selectTab(1),
            onOpenGoal: () => _selectTab(3),
          ),
          const DailyLogScreen(),
          const AnalyticsScreen(),
          const SavingsGoalScreen(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_entry_fab'),
        tooltip: 'Add entry',
        elevation: 2,
        highlightElevation: 3,
        backgroundColor: palette.accent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        onPressed: () {
          AppHaptics.light();
          showQuickEntrySheet(context);
        },
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              color: palette.surface.withValues(alpha: isDark ? 0.84 : 0.90),
              border: Border(
                top: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : palette.border,
                  width: 1,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 60,
                child: Row(
                  children: [
                    _NavItem(
                      label: 'Home',
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      selected: _currentIndex == 0,
                      onTap: () => _selectTab(0),
                    ),
                    _NavItem(
                      label: 'Daily Log',
                      icon: Icons.receipt_long_outlined,
                      activeIcon: Icons.receipt_long_rounded,
                      selected: _currentIndex == 1,
                      onTap: () => _selectTab(1),
                    ),
                    _NavItem(
                      label: 'Analytics',
                      icon: Icons.bar_chart_outlined,
                      activeIcon: Icons.bar_chart_rounded,
                      selected: _currentIndex == 2,
                      onTap: () => _selectTab(2),
                    ),
                    _NavItem(
                      label: 'Goal',
                      icon: Icons.flag_outlined,
                      activeIcon: Icons.flag_rounded,
                      selected: _currentIndex == 3,
                      onTap: () => _selectTab(3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? Colors.white : palette.accent;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? activeIcon : icon,
              size: 22,
              color: selected ? activeColor : palette.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? activeColor : palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
