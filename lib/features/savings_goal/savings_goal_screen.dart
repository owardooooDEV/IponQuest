import 'dart:math' as math;

import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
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
    final goals = provider.goals;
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
                          'Savings Goals',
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
                  TactileScale(
                    onTap: () => showEditGoalSheet(context),
                    child: Container(
                      key: const Key('add_goal_button'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'New Goal',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (goals.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 140),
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
                      'No savings goals yet',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 18,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add one or more savings targets to track your progress with every peso saved.',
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
                  // Overview Summary Card
                  _GoalsOverviewCard(
                    goals: goals,
                    savedCentavos: savedCentavos,
                  ),
                  const SizedBox(height: 14),

                  // List of Individual Goal Cards (tap or swipe left to edit/delete)
                  ...goals.map((goal) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Slidable(
                          key: ValueKey('goal_${goal.id ?? goal.name}'),
                          endActionPane: ActionPane(
                            motion: const DrawerMotion(),
                            extentRatio: 0.42,
                            children: [
                              SlidableAction(
                                onPressed: (_) {
                                  AppHaptics.light();
                                  showEditGoalSheet(
                                    context,
                                    existingGoal: goal,
                                  );
                                },
                                backgroundColor: palette.accent,
                                foregroundColor: Colors.white,
                                icon: Icons.edit_outlined,
                                label: 'Edit',
                              ),
                              SlidableAction(
                                onPressed: (_) =>
                                    confirmAndDeleteGoalWithUndo(context, goal),
                                backgroundColor: palette.destructive,
                                foregroundColor: Colors.white,
                                icon: Icons.delete_outline_rounded,
                                label: 'Delete',
                              ),
                            ],
                          ),
                          child: _GoalItemCard(
                            goal: goal,
                            savedCentavos: savedCentavos,
                            onTap: () => showEditGoalSheet(
                              context,
                              existingGoal: goal,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GoalsOverviewCard extends StatelessWidget {
  const _GoalsOverviewCard({
    required this.goals,
    required this.savedCentavos,
  });

  final List<SavingsGoal> goals;
  final int savedCentavos;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reachedCount =
        goals.where((g) => g.remainingCentavos(savedCentavos) == 0).length;
    final totalTarget =
        goals.fold<int>(0, (sum, g) => sum + g.targetAmountCentavos);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Available Saved',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormatter.formatCentavos(savedCentavos),
                  style: TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    fontVariations: AppTheme.boldVariation,
                    color: palette.textPrimary,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$reachedCount of ${goals.length} reached',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: reachedCount == goals.length
                      ? palette.income
                      : palette.accent,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Targets: ${CurrencyFormatter.formatCentavos(totalTarget)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFeatures: AppTheme.tabularFigures,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalItemCard extends StatelessWidget {
  const _GoalItemCard({
    required this.goal,
    required this.savedCentavos,
    required this.onTap,
  });

  final SavingsGoal goal;
  final int savedCentavos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final progress = goal.progressRatio(savedCentavos);
    final remaining = goal.remainingCentavos(savedCentavos);
    final reached = remaining == 0;
    final days = goal.daysRemaining();
    final pace = goal.dailyPaceCentavos(savedCentavos);

    final daysLabel = days > 1
        ? '$days days left'
        : days == 1
            ? '1 day left'
            : days == 0
                ? 'Due today'
                : '${days.abs()}d past target';

    final paceLabel = pace == 0
        ? 'Goal reached!'
        : pace == null
            ? 'Update target date'
            : '${CurrencyFormatter.formatCentavos(pace)} / day';

    return TactileScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: reached
                ? palette.income.withValues(alpha: 0.45)
                : palette.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Compact animated precision ring
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  builder: (context, animatedValue, _) {
                    final percent = (animatedValue * 100).round();
                    return SizedBox(
                      width: 64,
                      height: 64,
                      child: CustomPaint(
                        painter: _PrecisionRingPainter(
                          progress: animatedValue,
                          trackColor: palette.surfaceAlt,
                          progressColor:
                              reached ? palette.income : palette.accent,
                        ),
                        child: Center(
                          child: Text(
                            '$percent%',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              goal.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: reached
                                  ? palette.incomeTint
                                  : palette.surfaceAlt,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: reached
                                    ? palette.income.withValues(alpha: 0.35)
                                    : palette.border,
                              ),
                            ),
                            child: Text(
                              reached ? 'Reached' : daysLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: reached
                                    ? palette.income
                                    : palette.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        reached
                            ? 'Target ${CurrencyFormatter.formatCentavos(goal.targetAmountCentavos)} achieved'
                            : 'Still need ${CurrencyFormatter.formatCentavos(remaining)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color:
                              reached ? palette.income : palette.textPrimary,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${CurrencyFormatter.formatCentavos(savedCentavos)} / ${CurrencyFormatter.formatCentavos(goal.targetAmountCentavos)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: palette.textMuted,
                ),
                const SizedBox(width: 5),
                Text(
                  CurrencyFormatter.formatFullDate(goal.targetDateTime),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                Icon(
                  Icons.trending_up_rounded,
                  size: 14,
                  color: reached ? palette.income : palette.accent,
                ),
                const SizedBox(width: 4),
                Text(
                  paceLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: reached ? palette.income : palette.accent,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ],
        ),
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
    const strokeWidth = 6.5;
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
