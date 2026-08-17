// lib/pages/dashboard_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final AuthService _auth = AuthService();
  final _sb = Supabase.instance.client;

  String _displayName = 'Eco Hero';
  RealtimeChannel? _profileChannel;

  late final List<_FeatureItem> _items = [
    _FeatureItem(
      title: 'Carbon Footprint',
      subtitle: 'Log activities & CO₂',
      icon: Icons.eco_outlined,
      route: '/carbon',
      color: const Color(0xFF81C784),
    ),
    _FeatureItem(
      title: 'Eco-Goals',
      subtitle: 'Weekly & monthly goals',
      icon: Icons.flag_circle_outlined,
      route: '/goals',
      color: const Color(0xFF66BB6A),
    ),
    _FeatureItem(
      title: 'Rewards',
      subtitle: 'Badges & points',
      icon: Icons.emoji_events_outlined,
      route: '/rewards',
      color: const Color(0xFFA5D6A7),
    ),
    _FeatureItem(
      title: 'Tips & Challenges',
      subtitle: 'Daily green actions',
      icon: Icons.tips_and_updates_outlined,
      route: '/tips',
      color: const Color(0xFF9CCC65),
    ),
    _FeatureItem(
      title: 'Progresses',
      subtitle: 'Charts & progress',
      icon: Icons.insert_chart_outlined_rounded,
      route: '/charts',
      color: const Color(0xFF8BC34A),
    ),
    _FeatureItem(
      title: 'Leaderboard',
      subtitle: 'Eco-score ranking',
      icon: Icons.leaderboard_outlined,
      route: '/leaderboard',
      color: const Color(0xFF7CB342),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _syncAndLoadName();
  }

  @override
  void dispose() {
    _profileChannel?.unsubscribe();
    super.dispose();
  }

  // Profiles is the source of truth; keep auth metadata in sync and subscribe for realtime changes. [2]
  Future<void> _syncAndLoadName() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final uid = user.id;
    final emailPrefix = user.email?.split('@').first ?? 'Eco Hero';
    final metaName = (user.userMetadata?['full_name'] as String?)?.trim();

    final res = await _sb
        .from('profiles')
        .select('id, full_name')
        .eq('id', uid)
        .maybeSingle();

    if (res == null) {
      final desired = (metaName != null && metaName.isNotEmpty) ? metaName : emailPrefix;
      await _sb.from('profiles').upsert({'id': uid, 'full_name': desired}, onConflict: 'id');
      if (mounted) setState(() => _displayName = desired);
      await _sb.auth.updateUser(UserAttributes(data: {'full_name': desired}));
    } else {
      final profile = Map<String, dynamic>.from(res as Map);
      final profileName = (profile['full_name'] as String?)?.trim() ?? '';
      final effective = profileName.isNotEmpty
          ? profileName
          : (metaName?.isNotEmpty == true ? metaName! : emailPrefix);

      if (profileName.isNotEmpty && metaName != profileName) {
        await _sb.auth.updateUser(UserAttributes(data: {'full_name': profileName}));
      }
      if (mounted) setState(() => _displayName = effective);
    }

    _subscribeToProfileRealtime(uid); // live updates if name changes again [3]
  }

  void _subscribeToProfileRealtime(String uid) {
    _profileChannel?.unsubscribe();

    _profileChannel = _sb
        .channel('public:profiles:id=$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'profiles',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: uid,
          ),
          callback: (payload) async {
            // newRecord is present for UPDATE; remove null-aware index to satisfy analyzer
            final newName = (payload.newRecord['full_name'] as String?)?.trim();
            if (newName != null && newName.isNotEmpty) {
              if (mounted) setState(() => _displayName = newName);
              await _sb.auth.updateUser(UserAttributes(data: {'full_name': newName}));
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'profiles',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: uid,
          ),
          callback: (payload) async {
            // newRecord is present for INSERT; remove null-aware index to satisfy analyzer
            final newName = (payload.newRecord['full_name'] as String?)?.trim();
            if (newName != null && newName.isNotEmpty) {
              if (mounted) setState(() => _displayName = newName);
              await _sb.auth.updateUser(UserAttributes(data: {'full_name': newName}));
            }
          },
        )
        .subscribe(); // Ensure Realtime is enabled for 'profiles' in Publications. [2]
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final textScale = MediaReader.textScale(context);
    final crossAxisCount = size.width >= 900 ? 3 : 2;
    final baseTileHeight = size.width >= 900 ? 220.0 : 210.0;
    final tileHeight =
        baseTileHeight * (textScale > 1.1 ? textScale.clamp(1.0, 1.2) : 1.0);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Dashboard'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await _auth.signOut();
              if (!mounted) return;
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Card(
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          height: 56,
                          width: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFFA5D6A7),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.eco, color: Colors.white, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome, $_displayName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Track habits, earn rewards, and see impact',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.trending_down, color: Colors.green, size: 18),
                              SizedBox(width: 6),
                              Text(
                                'CO₂ Saved',
                                style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  itemCount: _items.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: tileHeight,
                  ),
                  itemBuilder: (context, index) => _FeatureCard(item: _items[index]),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: SizedBox(
        height: 74,
        width: 74,
        child: FloatingActionButton(
          elevation: 6,
          shape: const CircleBorder(),
          backgroundColor: Colors.green.shade600,
          foregroundColor: Colors.white,
          onPressed: () => Navigator.pushNamed(context, '/map'),
          child: const Icon(Icons.map, size: 32),
        ),
      ),
      bottomNavigationBar: _BottomBar(onReturnFromProfile: _syncAndLoadName),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({this.onReturnFromProfile});
  final Future<void> Function()? onReturnFromProfile;

  static const double _centerGap = 90; // ~ FAB 74 + margin
  static const double _nearFabOffset = 50; // space near the notch on each side

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      height: 72,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      color: Colors.white,
      elevation: 10,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Community Feed',
                    icon: const Icon(Icons.forum_outlined),
                    iconSize: 30,
                    padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
                    onPressed: () => Navigator.pushNamed(context, '/community'),
                  ),
                  const SizedBox(width: _nearFabOffset),
                ],
              ),
            ),
            const SizedBox(width: _centerGap),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  const SizedBox(width: _nearFabOffset),
                  IconButton(
                    tooltip: 'Profile',
                    icon: const Icon(Icons.person_outline),
                    iconSize: 34,
                    padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
                    onPressed: () async {
                      await Navigator.pushNamed(context, '/profile');
                      if (!context.mounted) return; // guard BuildContext after await [3]
                      if (onReturnFromProfile != null) {
                        await onReturnFromProfile!();
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final Color color;
  _FeatureItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.color,
  });
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.item});
  final _FeatureItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.pushNamed(context, item.route),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 56,
                width: 56,
                decoration: BoxDecoration(
                  color: item.color.withOpacity(0.20),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(item.icon, color: item.color, size: 30),
              ),
              const SizedBox(height: 12),
              Text(
                item.title,
                textAlign: TextAlign.center,
                softWrap: true,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                item.subtitle,
                textAlign: TextAlign.center,
                softWrap: true,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style:
                    Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Text scaling helper
class MediaReader {
  static double textScale(BuildContext context) {
    final mq = MediaQuery.maybeOf(context);
    final scaler = mq?.textScaler ?? TextScaler.noScaling;
    return scaler.scale(1.0);
  }
}
