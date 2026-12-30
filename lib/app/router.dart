import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quanlychitieu_app/app/app_shell.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/features/analytics/presentation/analytics_screen.dart';
import 'package:quanlychitieu_app/features/auth/presentation/auth_screen.dart';
import 'package:quanlychitieu_app/features/budgets/presentation/budgets_screen.dart';
import 'package:quanlychitieu_app/features/categories/presentation/categories_screen.dart';
import 'package:quanlychitieu_app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:quanlychitieu_app/features/plan/presentation/debts_screen.dart';
import 'package:quanlychitieu_app/features/plan/presentation/goals_screen.dart';
import 'package:quanlychitieu_app/features/plan/presentation/quick_templates_screen.dart';
import 'package:quanlychitieu_app/features/plan/presentation/recurring_screen.dart';
import 'package:quanlychitieu_app/features/reminders/presentation/reminders_settings_screen.dart';
import 'package:quanlychitieu_app/features/settings/presentation/plan_settings_screen.dart';
import 'package:quanlychitieu_app/features/shared_wallets/presentation/shared_wallet_detail_screen.dart';
import 'package:quanlychitieu_app/features/shared_wallets/presentation/shared_wallets_screen.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/transactions_screen.dart';
import 'package:quanlychitieu_app/features/wallets/presentation/wallets_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) {
    refreshListenable.value++;
  });
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authAsync = ref.read(authStateProvider);
      final loc = state.matchedLocation;

      if (authAsync.isLoading) {
        return loc == '/splash' ? null : '/splash';
      }

      final isLoggedIn = authAsync.value != null;
      if (!isLoggedIn) {
        return loc == '/auth' ? null : '/auth';
      }
      if (loc == '/auth' || loc == '/splash') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        path: '/auth',
        builder: (_, _) => const AuthScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (_, _) => const TransactionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/analytics',
                builder: (_, _) => const AnalyticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/plan',
                builder: (_, _) => const PlanSettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/wallets',
        builder: (_, _) => const WalletsScreen(),
      ),
      GoRoute(
        path: '/categories',
        builder: (_, _) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/budgets',
        builder: (_, _) => const BudgetsScreen(),
      ),
      GoRoute(
        path: '/goals',
        builder: (_, _) => const GoalsScreen(),
      ),
      GoRoute(
        path: '/recurring',
        builder: (_, _) => const RecurringScreen(),
      ),
      GoRoute(
        path: '/debts',
        builder: (_, _) => const DebtsScreen(),
      ),
      GoRoute(
        path: '/quick-templates',
        builder: (_, _) => const QuickTemplatesScreen(),
      ),
      GoRoute(
        path: '/reminders',
        builder: (_, _) => const RemindersSettingsScreen(),
      ),
      GoRoute(
        path: '/shared-wallets',
        builder: (_, _) => const SharedWalletsScreen(),
      ),
      GoRoute(
        path: '/shared-wallets/:id',
        builder: (_, state) => SharedWalletDetailScreen(
          walletId: state.pathParameters['id'] ?? '',
        ),
      ),
    ],
  );
});
