import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/admin_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/booking/booking_screen.dart';
import '../../features/booking/my_bookings_screen.dart';
import '../../features/catalog/catalog_screen.dart';
import '../../features/checkpoints/checkpoints_screen.dart';
import '../../features/driver/drivers_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/inspection/inspection_screen.dart';
import '../../features/kyc/kyc_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/owner/owner_screen.dart';
import '../../features/owner/vehicle_form_screen.dart';
import '../../features/rain_mode/rain_screen.dart';
import '../../features/score/score_screen.dart';
import '../../features/vehicle_detail/vehicle_detail_screen.dart';
import '../../providers.dart';
import '../widgets/app_shell.dart';

CustomTransitionPage<void> _fade(GoRouterState s, Widget child) => CustomTransitionPage<void>(
      key: s.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 320),
      transitionsBuilder: (context, anim, sec, c) => FadeTransition(opacity: anim, child: c),
    );

final routerProvider = Provider<GoRouter>((ref) {
  final listenable = ValueNotifier<int?>(ref.read(sessionProvider));
  ref.listen<int?>(sessionProvider, (_, next) => listenable.value = next);
  ref.onDispose(listenable.dispose);

  return GoRouter(
    refreshListenable: listenable,
    initialLocation: '/',
    redirect: (context, state) {
      final logged = ref.read(sessionProvider) != null;
      final atLogin = state.matchedLocation == '/login';
      if (!logged && !atLogin) return '/login';
      if (logged && atLogin) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', pageBuilder: (c, s) => _fade(s, const LoginScreen())),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/', pageBuilder: (c, s) => _fade(s, const HomeScreen())),
          GoRoute(
            path: '/catalog',
            pageBuilder: (c, s) => _fade(
                s,
                CatalogScreen(
                  initialCategory: s.uri.queryParameters['cat'],
                  initialCity: s.uri.queryParameters['city'],
                )),
          ),
          GoRoute(
            path: '/vehicle/:id',
            pageBuilder: (c, s) => _fade(s, VehicleDetailScreen(id: int.parse(s.pathParameters['id']!))),
          ),
          GoRoute(path: '/bookings', pageBuilder: (c, s) => _fade(s, const MyBookingsScreen())),
          GoRoute(
            path: '/booking/:id',
            pageBuilder: (c, s) => _fade(s, BookingScreen(id: int.parse(s.pathParameters['id']!))),
          ),
          GoRoute(
            path: '/inspection/:bookingId/:kind',
            pageBuilder: (c, s) => _fade(
                s,
                InspectionScreen(
                  bookingId: int.parse(s.pathParameters['bookingId']!),
                  kind: s.pathParameters['kind']!,
                )),
          ),
          GoRoute(path: '/kyc', pageBuilder: (c, s) => _fade(s, const KycScreen())),
          GoRoute(path: '/score', pageBuilder: (c, s) => _fade(s, const ScoreScreen())),
          GoRoute(path: '/drivers', pageBuilder: (c, s) => _fade(s, const DriversScreen())),
          GoRoute(path: '/checkpoints', pageBuilder: (c, s) => _fade(s, const CheckpointsScreen())),
          GoRoute(path: '/rain', pageBuilder: (c, s) => _fade(s, const RainScreen())),
          GoRoute(path: '/notifications', pageBuilder: (c, s) => _fade(s, const NotificationsScreen())),
          GoRoute(path: '/owner', pageBuilder: (c, s) => _fade(s, const OwnerScreen())),
          GoRoute(
            path: '/owner/vehicle/:id',
            pageBuilder: (c, s) => _fade(s, VehicleFormScreen(idParam: s.pathParameters['id']!)),
          ),
          GoRoute(path: '/admin', pageBuilder: (c, s) => _fade(s, const AdminScreen())),
        ],
      ),
    ],
  );
});
