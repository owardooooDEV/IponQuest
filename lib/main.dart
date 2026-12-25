import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/app_shell.dart';
import 'core/theme/app_theme.dart';
import 'data/database/app_database.dart';
import 'data/repositories/finance_repository.dart';
import 'data/repositories/web_finance_repository.dart';
import 'features/splash/splash_screen.dart';
import 'state/finance_provider.dart';
import 'state/theme_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final FinanceRepository repository = kIsWeb
      ? WebFinanceRepository()
      : FinanceRepository(AppDatabase());

  final financeProvider = FinanceProvider(repository);
  final themeProvider = ThemeProvider(repository);

  // Kick off SQLite / localStorage loading immediately in parallel with
  // rendering the first frame — never block runApp() with a black screen.
  final readyFuture = Future.wait([
    financeProvider.loadAll(),
    themeProvider.load(),
  ]);

  runApp(
    IponQuestApp(
      financeProvider: financeProvider,
      themeProvider: themeProvider,
      readyFuture: readyFuture,
    ),
  );
}

class IponQuestApp extends StatelessWidget {
  const IponQuestApp({
    super.key,
    required this.financeProvider,
    required this.themeProvider,
    this.readyFuture,
    this.showSplash = true,
  });

  final FinanceProvider financeProvider;
  final ThemeProvider themeProvider;
  final Future<void>? readyFuture;
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<FinanceProvider>.value(value: financeProvider),
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: 'IponQuest',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: theme.themeMode,
            builder: kIsWeb
                ? (context, child) {
                    return ColoredBox(
                      color: const Color(0xFF04060D),
                      child: Center(
                        child: Container(
                          constraints: const BoxConstraints(
                            maxWidth: 412,
                            maxHeight: 892,
                          ),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                              width: 1.5,
                            ),
                          ),
                          child: child,
                        ),
                      ),
                    );
                  }
                : null,
            home: showSplash
                ? SplashScreen(readyFuture: readyFuture)
                : const AppShell(),
          );
        },
      ),
    );
  }
}
