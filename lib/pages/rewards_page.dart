// lib/pages/rewards_page.dart

import 'package:flutter/material.dart';
import '../services/gamification_service.dart';

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  final _svc = GamificationService();
  int _points = 0;
  String _badge = 'None';
  int _badgeThreshold = 0;
  int? _nextThreshold;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future _load() async {
    final pts = await _svc.getPoints();
    final b = _svc.currentBadgeFromPoints(pts);
    final nxt = _svc.nextBadgeThreshold(pts);
    if (!mounted) return;
    setState(() {
      _points = pts;
      _badge = b['name'] as String;
      _badgeThreshold = b['threshold'] as int;
      _nextThreshold = nxt;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nextText =
        _nextThreshold == null ? 'Top tier reached' : 'Next: ${_nextThreshold} pts';
    final progress = _nextThreshold == null
        ? 1.0
        : ((_points - _badgeThreshold) /
                (_nextThreshold! - _badgeThreshold))
            .clamp(0.0, 1.0);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Rewards'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.military_tech_outlined),
            tooltip: 'Leaderboard',
            onPressed: () => Navigator.pushNamed(context, '/leaderboard'),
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
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Badge + points header
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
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
                        child: const Icon(
                          Icons.emoji_events_outlined,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Points: $_points',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text('Badge: $_badge',
                                style: theme.textTheme.bodyMedium
                                    ?.copyWith(color: Colors.black87)),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                                backgroundColor: const Color(0xFFE8F5E9),
                                color: Colors.green.shade600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(nextText,
                                style: theme.textTheme.labelMedium
                                    ?.copyWith(color: Colors.black54)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              _BadgeTile(
                  name: 'Bronze', threshold: 50, currentPoints: _points),
              _BadgeTile(
                  name: 'Silver', threshold: 150, currentPoints: _points),
              _BadgeTile(
                  name: 'Gold', threshold: 300, currentPoints: _points),
              _BadgeTile(
                  name: 'Platinum', threshold: 600, currentPoints: _points),
              _BadgeTile(
                  name: 'Diamond', threshold: 1000, currentPoints: _points),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final String name;
  final int threshold;
  final int currentPoints;
  const _BadgeTile(
      {required this.name, required this.threshold, required this.currentPoints});

  @override
  Widget build(BuildContext context) {
    final achieved = currentPoints >= threshold;
    return Card(
      elevation: achieved ? 3 : 1,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(Icons.military_tech,
            color: achieved ? Colors.amber.shade700 : Colors.grey),
        title: Text('$name badge'),
        subtitle: Text('$threshold pts'),
        trailing: achieved
            ? const Icon(Icons.check_circle, color: Colors.green)
            : const Icon(Icons.lock_outline, color: Colors.grey),
      ),
    );
  }
}
