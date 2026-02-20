import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/presentation/providers/auth_provider.dart';
import '../features/auth/presentation/screens/auth_screen.dart';
import '../features/parent/presentation/screens/parent_dashboard_screen.dart';
import '../features/parent/presentation/screens/family_management_screen.dart';
import '../features/parent/presentation/screens/insights_screen.dart';
import '../features/parent/presentation/screens/daily_checklist_settings_screen.dart';
import '../features/parent/presentation/screens/parent_shell.dart';
import '../features/privacy/presentation/screens/privacy_settings_screen.dart';
import '../features/journal/presentation/screens/journal_screen.dart';
import '../features/kid/presentation/screens/kid_daily_screen.dart';
import '../features/kid/presentation/screens/kid_checklist_screen.dart';
import '../features/habit/presentation/screens/habit_selection_screen.dart';
import '../features/habit/presentation/screens/habit_sequencing_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../shared/theme/app_theme.dart';
import '../shared/widgets/responsive_center.dart';
import '../features/auth/domain/models/user_model.dart';

class GrowPathApp extends ConsumerWidget {
  const GrowPathApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    
    return MaterialApp.router(
      title: 'GrowPath',
      theme: AppTheme.lightTheme,
      routerConfig: _router(ref),
      debugShowCheckedModeBanner: false,
    );
  }
}

GoRouter _router(WidgetRef ref) {
  return GoRouter(
    initialLocation: '/onboarding',
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isAuthenticated = authState.user != null;
      
      final isOnboardingRoute = state.uri.path == '/onboarding';
      final isAuthRoute = state.uri.path == '/auth';
      final isParentRoute = state.uri.path.startsWith('/parent');
      final isKidRoute = state.uri.path.startsWith('/kid');
      
      // If authenticated and on onboarding/auth, redirect to appropriate dashboard
      if (isAuthenticated && (isOnboardingRoute || isAuthRoute)) {
        final user = authState.user!;
        return user.role == UserRole.parent ? '/parent' : '/kid';
      }
      
      // If not authenticated and trying to access protected routes, redirect to auth
      if (!isAuthenticated && (isParentRoute || isKidRoute)) {
        return '/auth';
      }
      
      // If not authenticated and on onboarding, let them see it
      if (!isAuthenticated && isOnboardingRoute) {
        return null;
      }
      
      return null;
    },
    routes: [
      // Onboarding
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      // Auth
      GoRoute(
        path: '/auth',
        builder: (context, state) => const ResponsiveCenter(child: AuthScreen()),
      ),
      // Parent Shell
      ShellRoute(
        builder: (context, state, child) {
          return ParentShell(
            currentPath: state.uri.path,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/parent',
            builder: (context, state) => const ResponsiveCenter(child: ParentDashboardScreen()),
          ),
          GoRoute(
            path: '/parent/family',
            builder: (context, state) => const ResponsiveCenter(child: FamilyManagementScreen()),
          ),
          GoRoute(
            path: '/parent/checklist',
            builder: (context, state) => const ResponsiveCenter(child: DailyChecklistScreen()),
          ),
          GoRoute(
            path: '/parent/insights',
            builder: (context, state) => const ResponsiveCenter(child: InsightsScreen()),
          ),
          GoRoute(
            path: '/parent/privacy',
            builder: (context, state) => const ResponsiveCenter(child: PrivacySettingsScreen()),
          ),
          GoRoute(
            path: '/parent/journal',
            builder: (context, state) => const ResponsiveCenter(child: JournalScreen()),
          ),
        ],
      ),
      // Kid
      GoRoute(
        path: '/kid',
        builder: (context, state) => const ResponsiveCenter(child: KidChecklistScreen()),
      ),
      // Habit Selection
      GoRoute(
        path: '/habits',
        builder: (context, state) => const ResponsiveCenter(child: HabitSelectionScreen()),
      ),
      // Habit Sequencing
      GoRoute(
        path: '/habits/sequencing',
        builder: (context, state) => const ResponsiveCenter(child: HabitSequencingScreen()),
      ),
    ],
  );
}
