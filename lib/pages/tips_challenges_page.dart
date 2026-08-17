// lib/pages/tips_challenges_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/gamification_service.dart';

class TipsChallengesPage extends StatefulWidget {
  const TipsChallengesPage({super.key});

  @override
  State<TipsChallengesPage> createState() => _TipsChallengesPageState();
}

class _TipsChallengesPageState extends State<TipsChallengesPage> {
  final _svc = GamificationService();
  final _sb = Supabase.instance.client;

  int _points = 0;
  Map<String, dynamic>? _tip;

  // Catalog-driven UI (state)
  List<Map<String, dynamic>> _availablePresets = [];
  List<Map<String, dynamic>> _myChallenges = [];

  bool _loading = true;
  bool get _isAuthed => _sb.auth.currentUser != null;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    final now = DateTime.now();

    final pts = await _svc.getPoints();
    final tip = await _svc.randomDailyTip();

    final catalog = await _svc.listActiveChallenges();
    final accepted = await _svc.acceptedChallengeIds();
    final doneToday = await _svc.completedChallengeIdsToday(now);
    final doneOnce = await _svc.completedOneTimeChallengeIds();
    final my = await _svc.myChallenges();

    // Build presets from local catalog minus accepted and completed sets
    final presets = <Map<String, dynamic>>[];
    for (final row in catalog) {
      final id = row['id'] as int;
      final kind = row['kind'] as String;
      final isAccepted = accepted.contains(id);
      final isDoneToday = doneToday.contains(id);
      final isDoneOnce = doneOnce.contains(id);
      final show = kind == 'daily'
          ? (!isDoneToday && !isAccepted)
          : (!isDoneOnce && !isAccepted);
      if (show) presets.add(Map<String, dynamic>.from(row));
    }

    if (!mounted) return;
    setState(() {
      _points = pts;
      _tip = tip == null ? null : Map<String, dynamic>.from(tip);
      _availablePresets = presets;
      _myChallenges = my.map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e)).toList();
      _loading = false;
    });
  }

  Future<void> _accept(int id) async {
    // Handle unauthenticated state gracefully
    final err = await _svc.acceptChallenge(id);
    if (!mounted) return;
    if (err != null) {
      if (err.contains('Not authenticated')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to accept challenges')),
        );
        Navigator.pushNamed(context, '/login');
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $err')),
      );
      return;
    }
    await _loadAll();
  }

  Future<void> _markDone(int id, String kind, int points) async {
    final err = await _svc.completeChallenge(challengeId: id, kind: kind, points: points);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err == null
              ? '+$points pts!'
              : (err.contains('unique') ? 'Already done for this period' : 'Failed: $err'),
        ),
      ),
    );
    await _loadAll(); // removes from "My" and hides presets for the day
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final noMoreToday = _availablePresets.isEmpty && _myChallenges.isEmpty;

    return Scaffold(
      // Make top fully green like dashboard by letting the body extend behind AppBar
      extendBodyBehindAppBar: true, // body spans under app bar for seamless gradient [12]
      appBar: AppBar(
        title: const Text('Tips & Challenges'),
        centerTitle: true,
        backgroundColor: Colors.transparent, // show gradient through app bar [10]
        elevation: 0, // remove shadow for a flat look [10]
      ),
      body: Container(
        // Same soft green gradient as dashboard
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)], // light greens [3]
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadAll,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Points header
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
                                child: const Icon(Icons.stars,
                                    color: Colors.white, size: 30),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  'Points: $_points',
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Daily Tip (optional)
                      if (_tip != null)
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Daily Tip',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600)),
                                const SizedBox(height: 8),
                                Text(_tip!['tip'] as String),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    OutlinedButton(
                                      onPressed: !_isAuthed
                                          ? null
                                          : () async {
                                              await _svc.saveTip(_tip!['id'] as int);
                                              if (!mounted) return;
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(const SnackBar(content: Text('Saved')));
                                            },
                                      child: const Text('Save'),
                                    ),
                                    const SizedBox(width: 12),
                                    TextButton(
                                      onPressed: () => setState(() => _tip = null),
                                      child: const Text('Got it'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                      const SizedBox(height: 8),

                      if (_availablePresets.isNotEmpty)
                        Text('Challenges',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),

                      // Presets
                      ..._availablePresets.map((row) {
                        final id = row['id'] as int;
                        final title = row['title'] as String;
                        final pts = row['points'] as int;
                        final kind = row['kind'] as String;
                        return _ChallengeCard(
                          id: id,
                          title: title,
                          points: pts,
                          kind: kind,
                          onAccept: _isAuthed ? _accept : null,
                        );
                      }),

                      const SizedBox(height: 12),

                      if (_myChallenges.isNotEmpty)
                        Text('My Challenges',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),

                      // My list
                      ..._myChallenges.map((row) {
                        final cat = row['challenges_catalog'] as Map;
                        final id = row['challenge_id'] as int;
                        final title = cat['title'] as String;
                        final pts = cat['points'] as int;
                        final kind = cat['kind'] as String;
                        return Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            title: Text(title),
                            subtitle: Text(
                              '${kind == 'daily' ? 'Daily' : 'One-time'} • $pts pts',
                            ),
                            trailing: ElevatedButton(
                              onPressed: () => _markDone(id, kind, pts),
                              child: const Text('Mark Done'),
                            ),
                          ),
                        );
                      }),

                      if (noMoreToday) ...[
                        const SizedBox(height: 16),
                        Card(
                          color: const Color(0xFFE8F5E9),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'No more challenges for today — keep up the good work!',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  final int id;
  final String title;
  final int points;
  final String kind;
  final Future<void> Function(int id)? onAccept;

  const _ChallengeCard({
    required this.id,
    required this.title,
    required this.points,
    required this.kind,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        title: Text(title),
        subtitle: Text('${kind == 'daily' ? 'Daily' : 'One-time'} • $points pts'),
        trailing: OutlinedButton(
          onPressed: onAccept == null ? null : () => onAccept!(id),
          child: const Text('Accept'),
        ),
      ),
    );
  }
}
