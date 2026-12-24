import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/adaptive_widgets.dart';
import '../../data/models/savings_goal.dart';
import '../../state/finance_provider.dart';
import 'edit_goal_sheet.dart';

class SavingsGoalScreen extends StatelessWidget {
  const SavingsGoalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final provider = context.watch<FinanceProvider>();
    final goal = provider.activeGoal;
    final savedCentavos = provider.currentSavedCentavos;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Savings Goal',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tracks your Money Left automatically',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (goal != null)
                    TactileScale(
                      onTap: () =>
                          showEditGoalSheet(context, existingGoal: goal),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: palette.border),
                        ),
                        child: Text(
                          'Edit',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: palette.accent,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          if (goal == null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: palette.surfaceAlt,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.border),
                      ),
                      child: Icon(
                        Icons.flag_outlined,
                        color: palette.accent,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No savings goal yet',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 18,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Set a target amount and date to track how much closer you are with every peso saved.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 20),
                    TactileScale(
                      onTap: () => showEditGoalSheet(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'Set Savings Goal',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 160),
              sliver: SliverList.list(
                children: [
                  _GoalProgressHeroCard(
                    goal: goal,
                    savedCentavos: savedCentavos,
                  ),
                  const SizedBox(height: 14),
                  _GoalMetricsGrid(
                    goal: goal,
                    savedCentavos: savedCentavos,
                  ),
                  const SizedBox(height: 14),
                  _DailyPaceCard(
                    goal: goal,
                    savedCentavos: savedCentavos,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GoalProgressHeroCard extends StatelessWidget {
  const _GoalProgressHeroCard({
    required this.goal,
    required this.savedCentavos,
  });

  final SavingsGoal goal;
  final int savedCentavos;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final progress = goal.progressRatio(savedCentavos);
    final remaining = goal.remainingCentavos(savedCentavos);
    final reached = remaining == 0;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: reached ? palette.incomeTint : palette.surfaceAlt,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: reached
                        ? palette.income.withValues(alpha: 0.3)
                        : palette.border,
                  ),
                ),
                child: Text(
                  reached ? 'Goal reached' : 'Active',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: reached ? palette.income : palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Precision Minimalist Ring (no glow)
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress),
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOutCubic,
            builder: (context, animatedValue, _) {
              final percent = (animatedValue * 100).round();
              return SizedBox(
                width: 168,
                height: 168,
                child: CustomPaint(
                  painter: _PrecisionRingPainter(
                    progress: animatedValue,
                    trackColor: palette.surfaceAlt,
                    progressColor: reached ? palette.income : palette.accent,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$percent%',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1.0,
                            color: palette.textPrimary,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          reached ? 'Completed' : 'of target',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          Text(
            reached
                ? 'You reached your ${CurrencyFormatter.formatCentavos(goal.targetAmountCentavos)} target!'
                : 'Still need ${CurrencyFormatter.formatCentavos(remaining)}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: reached ? palette.income : palette.textPrimary,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalMetricsGrid extends StatelessWidget {
  const _GoalMetricsGrid({
    required this.goal,
    required this.savedCentavos,
  });

  final SavingsGoal goal;
  final int savedCentavos;

  @override
  Widget build(BuildContext context) {
    final days = goal.daysRemaining();
    final daysSubtitle = days > 1
        ? '$days days left'
        : days == 1
            ? '1 day left'
            : days == 0
                ? 'Target is today'
                : '${days.abs()} days past target';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'Saved so far',
                value: CurrencyFormatter.formatCentavos(savedCentavos),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricTile(
                label: 'Target amount',
                value: CurrencyFormatter.formatCentavos(
                  goal.targetAmountCentavos,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'Still need',
                value: CurrencyFormatter.formatCentavos(
                  goal.remainingCentavos(savedCentavos),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricTile(
                label: 'Target date',
                value: CurrencyFormatter.formatFullDate(goal.targetDateTime),
                subtitle: daysSubtitle,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    this.subtitle,
  });

  final String label;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DailyPaceCard extends StatelessWidget {
  const _DailyPaceCard({
    required this.goal,
    required this.savedCentavos,
  });

  final SavingsGoal goal;
  final int savedCentavos;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final pace = goal.dailyPaceCentavos(savedCentavos);

    String title;
    String subtitle;
    if (pace == 0) {
      title = 'Target achieved';
      subtitle = 'You can update your goal anytime to start your next milestone.';
    } else if (pace == null) {
      title = 'Target date has passed';
      subtitle = 'Edit your target date to calculate a fresh daily savings pace.';
    } else {
      title = '${CurrencyFormatter.formatCentavos(pace)} / day';
      subtitle = 'Recommended daily savings pace to reach your goal on time.';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.border),
            ),
            child: Icon(
              Icons.trending_up_rounded,
              size: 19,
              color: palette.accent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrecisionRingPainter extends CustomPainter {
  _PrecisionRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 10.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_PrecisionRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
