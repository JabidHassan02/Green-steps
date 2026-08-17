// lib/main.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'pages/splash_page.dart';
import 'pages/auth_gate.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/profile_page.dart';
import 'pages/carbon_page.dart';
import 'pages/carbon_history_page.dart';
import 'pages/tips_challenges_page.dart';
import 'pages/eco_goals_page.dart';
import 'pages/rewards_page.dart';
import 'pages/leaderboard_page.dart';
import 'pages/community_feed_page.dart';
import 'pages/recycling_map_page.dart';
import 'pages/charts_page.dart'; // ADDED

Future main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://wacefvldexwnimfhpbkf.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndhY2VmdmxkZXh3bmltZmhwYmtmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTY4MDM1NDMsImV4cCI6MjA3MjM3OTU0M30.2cbYSNBwcTPI1SPyBqr5YMS8FSjUgBoBCKuKO4XKAeI',
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GreenSteps',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const SplashPage(),
      routes: {
        '/auth': (_) => const AuthGate(),
        '/login': (_) => const LoginPage(),
        '/register': (_) => const RegisterPage(),
        '/dashboard': (_) => const DashboardPage(),
        '/profile': (_) => const ProfilePage(),
        '/carbon': (_) => const CarbonFootprintPage(),
        '/carbon_history': (_) => const CarbonHistoryPage(),
        '/tips': (_) => const TipsChallengesPage(),
        '/goals': (_) => const EcoGoalsPage(),
        '/rewards': (_) => const RewardsPage(),
        '/leaderboard': (_) => const LeaderboardPage(),
        '/community': (_) => const CommunityFeedPage(),
        '/map': (_) => const RecyclingMapPage(),
        '/charts': (_) => const DataVisualizationPage(), // ADDED
      },
    );
  }
}
