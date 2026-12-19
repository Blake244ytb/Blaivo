import 'package:blaivo/features/home/blaivo_browse_page.dart';
import 'package:blaivo/features/home/blaivo_home_page.dart';
import 'package:blaivo/features/home/blaivo_messages_page.dart';
import 'package:blaivo/features/home/blaivo_profile_page.dart';
import 'package:blaivo/features/home/sell_flow_page.dart';
import 'package:go_router/go_router.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: BlaivoHomePage()),
      ),
      GoRoute(
        path: AppRoutes.browse,
        name: 'browse',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: BlaivoBrowsePage()),
      ),
      GoRoute(
        path: AppRoutes.messages,
        name: 'messages',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: BlaivoMessagesPage()),
      ),
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: BlaivoProfilePage()),
      ),
      GoRoute(
        path: AppRoutes.sell,
        name: 'sell',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: BlaivoSellPage()),
      ),
    ],
  );
}

class AppRoutes {
  static const String home = '/';
  static const String browse = '/parcourir';
  static const String messages = '/messages';
  static const String profile = '/profil';
  static const String sell = '/vendre';
}
