import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/main_shell/main_shell.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/search/screens/search_screen.dart';
import '../../features/report/screens/report_type_screen.dart';
import '../../features/report/screens/report_lost_screen.dart';
import '../../features/report/screens/report_found_screen.dart';
import '../../features/notification/screens/notification_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/item_detail/screens/item_detail_screen.dart';
import '../../features/claim/screens/claim_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/admin/screens/admin_master_screen.dart';
import '../../features/admin/screens/admin_workflow_screen.dart';
import '../../features/admin/screens/admin_statistics_screen.dart';
import '../../features/admin/screens/admin_reports_screen.dart';
import '../../data/models/item_model.dart';
import '../services/auth_service.dart';

class AppRouter {
  static final _rootNavigatorKey = GlobalKey<NavigatorState>();
  static final _shellNavigatorKey = GlobalKey<NavigatorState>();

  static final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/beranda',
    // Belum login -> paksa ke /login; sudah login tapi membuka /login -> ke beranda
    redirect: (context, state) {
      final goingToAuth = state.matchedLocation == '/login' || state.matchedLocation == '/register';
      if (!AuthService.isLoggedIn && !goingToAuth) return '/login';
      if (AuthService.isLoggedIn && goingToAuth) return '/beranda';
      return null;
    },
    routes: [
      // Auth
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/profil/edit', builder: (context, state) => const EditProfileScreen()),
      GoRoute(path: '/admin/master', builder: (context, state) => const AdminMasterScreen()),
      GoRoute(path: '/admin/workflow', builder: (context, state) => const AdminWorkflowScreen()),
      GoRoute(path: '/admin/statistik', builder: (context, state) => const AdminStatisticsScreen()),
      GoRoute(path: '/admin/laporan', builder: (context, state) => const AdminReportsScreen()),
      // Main shell with bottom nav
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/beranda',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/cari',
            builder: (context, state) => const SearchScreen(),
          ),
          GoRoute(
            path: '/laporan',
            builder: (context, state) => const ReportTypeScreen(),
          ),
          GoRoute(
            path: '/notifikasi',
            builder: (context, state) => const NotificationScreen(),
          ),
          GoRoute(
            path: '/profil',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
      // Detail & form screens (full screen, no shell)
      GoRoute(
        path: '/laporan/hilang',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ReportLostScreen(),
      ),
      GoRoute(
        path: '/laporan/temuan',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ReportFoundScreen(),
      ),
      GoRoute(
        path: '/barang/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final item = state.extra is ItemModel ? state.extra as ItemModel : null;
          return ItemDetailScreen(itemId: id, item: item);
        },
      ),
      GoRoute(
        path: '/klaim/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ClaimScreen(matchId: id);
        },
      ),
    ],
  );
}

