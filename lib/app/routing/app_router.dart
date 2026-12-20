import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/bible/presentation/screens/bible_reader_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/reading_plans/presentation/screens/reading_plan_details_screen.dart';
import '../../features/reading_plans/presentation/screens/reading_plans_screen.dart';
import '../../features/saved/presentation/screens/bookmarks_screen.dart';
import '../../features/saved/presentation/screens/highlights_screen.dart';
import '../../features/saved/presentation/screens/saved_screen.dart';
import '../../features/search/presentation/screens/search_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../shell/app_shell.dart';
import '../../features/saved/presentation/screens/favorites_screen.dart';
import '../../features/saved/presentation/screens/notes_screen.dart';
import '../../features/saved/presentation/screens/comments_screen.dart';
import '../../features/library/presentation/screens/bible_facts_screen.dart';
import '../../features/library/presentation/screens/fundamental_beliefs_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/reader_tools/presentation/reader_tools_screens.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/reading-history',
      builder: (context, state) => const ReadingHistoryScreen(),
    ),
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/beliefs',
      builder: (context, state) => const FundamentalBeliefsScreen(),
    ),
    GoRoute(
      path: '/facts',
      builder: (context, state) => const BibleFactsScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AppShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              name: 'home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/bible',
              name: 'bible',
              builder: (context, state) => const BibleReaderScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/search',
              name: 'search',
              builder: (context, state) => const SearchScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/saved',
              name: 'saved',
              builder: (context, state) => const SavedScreen(),
              routes: [
                GoRoute(
                  path: 'bookmarks',
                  name: 'bookmarks',
                  builder: (context, state) => const BookmarksScreen(),
                ),
                GoRoute(
                  path: 'highlights',
                  name: 'highlights',
                  builder: (context, state) => const HighlightsScreen(),
                ),
                GoRoute(
                  path: 'favorites',
                  name: 'saved-favorites',
                  builder: (context, state) => const FavoritesScreen(),
                ),
                GoRoute(
                  path: 'notes',
                  name: 'saved-notes',
                  builder: (context, state) => const NotesScreen(),
                ),
                GoRoute(
                  path: 'comments',
                  name: 'saved-comments',
                  builder: (context, state) => const CommentsScreen(),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              name: 'settings',
              builder: (context, state) => const SettingsScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/reading-plans',
      name: 'reading-plans',
      builder: (context, state) => const ReadingPlansScreen(),
      routes: [
        GoRoute(
          path: ':id',
          name: 'reading-plan-details',
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '');

            if (id == null || id <= 0) {
              return const Scaffold(
                body: Center(child: Text('Invalid reading plan.')),
              );
            }

            return ReadingPlanDetailsScreen(planId: id);
          },
        ),
      ],
    ),
  ],
);
