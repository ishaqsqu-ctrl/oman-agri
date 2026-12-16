import 'package:flutter/material.dart';
import 'package:oman_agri/features/diagnose/pest_library.dart';
import 'package:oman_agri/features/consult/consult_repository.dart';
import 'package:oman_agri/features/consult/consult_screens.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/features/farm/journey/add_farm_screen.dart';
import 'package:oman_agri/features/farm/journey/irrigation_schedule.dart';
import 'package:oman_agri/features/farm/fertilizer/fertilizer_screen.dart';
import 'package:oman_agri/features/farm/spray/spray_screen.dart';
import 'package:oman_agri/features/labs/lab_screen.dart';
import 'package:oman_agri/features/pest_map/pest_map_screen.dart';
import 'package:oman_agri/core/motion.dart';
import 'package:oman_agri/features/admin/admin_screen.dart';
import 'package:oman_agri/features/advisor/advisor_screen.dart';
import 'package:oman_agri/features/advisor/advisor_chat_screen.dart';
import 'package:oman_agri/features/diagnose/diagnose_screen.dart';
import 'package:oman_agri/features/calendar/calendar_screen.dart';
import 'package:oman_agri/features/crops/ui/crop_detail_screen.dart';
import 'package:oman_agri/features/crops/ui/crops_list_screen.dart';
import 'package:oman_agri/features/farm/farm_screen.dart';
import 'package:oman_agri/features/map/map_screen.dart';
import 'package:oman_agri/features/settings/account_screen.dart';
import 'package:oman_agri/features/settings/design_showcase_screen.dart';
import 'package:oman_agri/features/settings/privacy_screen.dart';
import 'package:oman_agri/features/settings/settings_screen.dart';
import 'package:oman_agri/features/store/store_repository.dart';
import 'package:oman_agri/features/store/store_screens.dart';
import 'package:oman_agri/features/shell/app_shell.dart';

final _rootKey = GlobalKey<NavigatorState>();

GoRouter buildRouter() => GoRouter(
      navigatorKey: _rootKey,
      initialLocation: '/',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(shell: shell),
          branches: [
            // The five sections of SPEC §3, in order.
            StatefulShellBranch(routes: [
              GoRoute(path: '/', builder: (c, s) => const CropsListScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/farm', builder: (c, s) => const FarmScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/diagnose', builder: (c, s) => const DiagnoseScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/store', builder: (c, s) => const StoreScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/advisor', builder: (c, s) => const AdvisorScreen()),
            ]),
          ],
        ),
        // Map and calendar open over the tabs, with a way back.
        GoRoute(
          path: '/map',
          parentNavigatorKey: _rootKey,
          pageBuilder: (c, s) => fadeScalePage(s, const Scaffold(body: MapScreen())),
        ),
        GoRoute(
          path: '/farm/add',
          parentNavigatorKey: _rootKey,
          pageBuilder: (c, s) => fadeScalePage(s, const AddFarmScreen()),
        ),
        GoRoute(
          path: '/farm/schedule/:id',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => IrrigationScheduleScreen(farmId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/farm/fertilizer/:id',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => FertilizerScheduleScreen(farmId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/farm/spray/:id',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => SprayScreen(farmId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/farm/labs/:id',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => LabScreen(farmId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/pest-map',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const PestMapScreen(),
        ),
        GoRoute(
          path: '/labs',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const LabsHomeScreen(),
        ),
        GoRoute(
          path: '/pests',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => PestLibraryScreen(cropId: s.uri.queryParameters['crop']),
        ),
        GoRoute(
          path: '/pest/:id',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => PestDetailScreen(pestId: s.pathParameters['id']!, cropId: s.uri.queryParameters['crop']),
        ),
        GoRoute(
          path: '/advisor/chat',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const AdvisorChatScreen(),
        ),
        GoRoute(
          path: '/consult',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const MyConsultationsScreen(),
        ),
        GoRoute(
          path: '/consult/new',
          parentNavigatorKey: _rootKey,
          builder: (c, s) {
            final q = s.uri.queryParameters;
            return AskEngineerScreen(
              topic: ConsultTopic.values.where((t) => t.name == q['topic']).firstOrNull,
              cropId: q['crop'],
              pestId: q['pest'],
              farmId: q['farm'],
              question: q['q'],
            );
          },
        ),
        GoRoute(
          path: '/consult/:id',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => ConsultThreadScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/engineer',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const EngineerDashboardScreen(),
        ),
        GoRoute(
          path: '/calendar',
          parentNavigatorKey: _rootKey,
          pageBuilder: (c, s) => fadeScalePage(s, const Scaffold(body: CalendarScreen())),
        ),
        GoRoute(
          path: '/account',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const AccountScreen(),
        ),
        GoRoute(
          path: '/privacy',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const PrivacyScreen(),
        ),
        GoRoute(
          path: '/design',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const DesignShowcaseScreen(),
        ),
        GoRoute(
          path: '/settings',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/crops/:id',
          parentNavigatorKey: _rootKey,
          pageBuilder: (c, s) =>
              fadeScalePage(s, CropDetailScreen(cropId: s.pathParameters['id']!)),
        ),
        GoRoute(
          path: '/store/mine',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const MyShopScreen(),
        ),
        GoRoute(
          path: '/store/shop/:id',
          parentNavigatorKey: _rootKey,
          pageBuilder: (c, s) => fadeScalePage(
              s,
              s.extra is Shop
                  ? ShopScreen(shop: s.extra! as Shop)
                  : const Scaffold(body: Center(child: CircularProgressIndicator()))),
        ),
        GoRoute(
          path: '/admin',
          parentNavigatorKey: _rootKey,
          builder: (c, s) => const AdminScreen(),
        ),
      ],
    );

/// Shared router for the running app.
final appRouter = buildRouter();
