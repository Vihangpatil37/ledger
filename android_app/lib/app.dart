import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/theme.dart';
import 'features/entry/entry_form_sheet.dart';
import 'features/home/home_screen.dart';
import 'features/home/home_widget_service.dart';
import 'features/people/people_screen.dart';
import 'features/person_detail/person_detail_screen.dart';
import 'features/providers.dart';
import 'features/settings/settings_screen.dart';
import 'features/shell/adaptive_shell.dart';
import 'features/trash/trash_screen.dart';
import 'features/voice/voice_sheet.dart';
import 'l10n/app_localizations.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    errorBuilder: (context, state) => const HomeScreen(),
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdaptiveShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/people',
                builder: (context, state) => const PeopleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/trash',
                builder: (context, state) => const TrashScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/people/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return PersonDetailScreen(personId: id);
        },
      ),
    ],
  );
});

class ChaiLedgerApp extends ConsumerStatefulWidget {
  const ChaiLedgerApp({super.key});

  @override
  ConsumerState<ChaiLedgerApp> createState() => _ChaiLedgerAppState();
}

class _ChaiLedgerAppState extends ConsumerState<ChaiLedgerApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      HomeWidgetService.initActionListener(_handleWidgetAction);
    });
  }

  void _handleWidgetAction(String action) {
    if (!mounted) return;
    final router = ref.read(routerProvider);
    if (action == 'people') {
      router.go('/people');
      return;
    }
    router.go('/');
    if (action == 'add_entry' || action == 'voice') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navContext = rootNavigatorKey.currentContext;
        if (navContext == null || !navContext.mounted) return;
        if (action == 'add_entry') {
          EntryFormSheet.show(navContext);
        } else {
          showVoiceSheet(navContext);
        }
      });
    }
  }

  void _syncHomeWidget(WidgetRef ref) {
    final summary = ref.read(homeSummaryProvider);
    final profile = ref.read(profileProvider);
    final locale = ref.read(localeProvider);
    final l10n = lookupAppLocalizations(locale);
    HomeWidgetService.update(
      title: 'Ledger',
      subtitle: profile.shopName.trim(),
      youllGet: summary.formattedYoullGet,
      youllGive: summary.formattedYoullGive,
      overdueCount: summary.overdueCount,
      youllGetLabel: l10n.home_youllGet,
      youllGiveLabel: l10n.home_youllGive,
      overdueLabel: l10n.home_overdueBadge,
    );
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    ref.listen(homeSummaryProvider, (_, _) => _syncHomeWidget(ref));
    ref.listen(profileProvider, (_, _) => _syncHomeWidget(ref));
    ref.listen(localeProvider, (_, _) => _syncHomeWidget(ref));

    return MaterialApp.router(
      title: 'Ledger',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: KhataTheme.lightTheme,
      darkTheme: KhataTheme.darkTheme,
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
