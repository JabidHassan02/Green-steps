// lib/pages/leaderboard_page.dart

import 'package:flutter/material.dart';
import '../services/gamification_service.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  final _svc = GamificationService();

  bool _loading = true;
  int _points = 0;
  String _badge = 'None';
  List<Map<String, dynamic>> _top = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future _load() async {
    final pts = await _svc.getPoints();
    final b = _svc.currentBadgeFromPoints(pts);
    final rows = await _svc.top10Leaderboard();
    if (!mounted) return;
    setState(() {
      _points = pts;
      _badge = b['name'] as String;
      _top = rows;
      _loading = false;
    });
  }

  Color _rankColor(int rank) {
    if (rank == 1) return Colors.amber.shade400;
    if (rank == 2) return Colors.grey.shade400;
    if (rank == 3) return Colors.brown.shade300;
    return Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Leaderboard'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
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
                                child: const Icon(Icons.emoji_events_outlined,
                                    color: Colors.white, size: 30),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text('Badge: $_badge',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                                fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 4),
                                    Text('Points: $_points',
                                        style: theme.textTheme.bodyMedium),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      ..._top.asMap().entries.map((e) {
                        final rank = e.key + 1;
                        final row = e.value;
                        final name =
                            (row['display_name'] as String?) ?? 'Anonymous';
                        final pts =
                            (row['total_points'] as num?)?.toInt() ?? 0;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: _rankColor(rank),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.green.shade100,
                              child: Text('$rank',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                            ),
                            title: Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            subtitle:
                                const Text('Eco-score leaderboard'),
                            trailing: Text('$pts pts',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(
                                        fontWeight: FontWeight.w600)),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
