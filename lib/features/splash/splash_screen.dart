import 'package:material_ui/material_ui.dart';

import '../../app/app_shell.dart';
import '../../core/theme/app_theme.dart';

/// Fast, theme-aware wallet-deposit splash screen:
/// - Renders on frame 1 while SQLite/settings load in parallel via [readyFuture]
/// - Smooth staggered rise-in of "IponQuest" -> deposits into minimalist wallet
/// - Navigates cleanly as soon as both animation and [readyFuture] complete
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.readyFuture,
  });

  final Future<void>? readyFuture;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _wordmark = 'IponQuest';

  late final AnimationController _controller;
  late final Animation<double> _walletAppear;
  late final Animation<double> _depositProgress;
  late final Animation<double> _walletBounce;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    // Crisp, snappy 1450ms total choreography (runs concurrently with DB load)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );

    _walletAppear = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.28, 0.50, curve: Curves.easeOutCubic),
    );

    _depositProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.54, 0.84, curve: Curves.easeInCubic),
    );

    _walletBounce = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.12)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.12, end: 0.97)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.97, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 25,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.78, 0.96),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishAndNavigate();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.forward();
    });
  }

  Future<void> _finishAndNavigate() async {
    if (_navigated) return;
    if (widget.readyFuture != null) {
      try {
        await widget.readyFuture;
      } catch (_) {
        // Never trap the user on the splash screen
      }
    }
    if (!mounted || _navigated) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => const AppShell(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkCanvas : Colors.white;
    final textColor =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final chars = _wordmark.split('');

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Center(
          child: Semantics(
            label: _wordmark,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final depositT = _depositProgress.value;
                final walletT = _walletAppear.value;
                final caught = _controller.value >= 0.78;

                final wordmarkOffsetY = depositT * 66.0;
                final wordmarkScale = 1.0 - (depositT * 0.72);
                final wordmarkOpacity =
                    (1.0 - ((depositT - 0.45) / 0.55).clamp(0.0, 1.0));

                return SizedBox(
                  height: 200,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: 28,
                        child: ExcludeSemantics(
                          child: Opacity(
                            opacity: wordmarkOpacity,
                            child: Transform.translate(
                              offset: Offset(0, wordmarkOffsetY),
                              child: Transform.scale(
                                scale: wordmarkScale,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(chars.length, (index) {
                                    final start =
                                        (index * 0.025).clamp(0.0, 0.24);
                                    final end = (start + 0.18).clamp(0.0, 0.40);
                                    final t = CurvedAnimation(
                                      parent: _controller,
                                      curve: Interval(
                                        start,
                                        end,
                                        curve: Curves.easeOutCubic,
                                      ),
                                    ).value;

                                    return ClipRect(
                                      child: Opacity(
                                        opacity: t,
                                        child: Transform.translate(
                                          offset: Offset(0, (1.0 - t) * 16),
                                          child: Text(
                                            chars[index],
                                            style: TextStyle(
                                              fontFamily: AppTheme.displayFont,
                                              color: textColor,
                                              fontSize: 42,
                                              fontWeight: FontWeight.w700,
                                              fontVariations:
                                                  AppTheme.boldVariation,
                                              letterSpacing: -1.6,
                                              height: 1.12,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 24,
                        child: Opacity(
                          opacity: walletT,
                          child: Transform.translate(
                            offset: Offset(0, (1.0 - walletT) * 16),
                            child: Transform.scale(
                              scale: caught ? _walletBounce.value : 1.0,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 28,
                                    height: 2.5,
                                    margin: const EdgeInsets.only(bottom: 6),
                                    decoration: BoxDecoration(
                                      color: caught
                                          ? palette.income
                                          : palette.border,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  ),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOutCubic,
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      color: caught
                                          ? palette.accent
                                          : palette.surfaceAlt,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: caught
                                            ? palette.accent
                                            : palette.border,
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Icon(
                                      caught
                                          ? Icons.account_balance_wallet_rounded
                                          : Icons
                                              .account_balance_wallet_outlined,
                                      size: 28,
                                      color: caught
                                          ? Colors.white
                                          : palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
