// lib/pages/eco_goals_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/gamification_service.dart';

class EcoGoalsPage extends StatefulWidget {
  const EcoGoalsPage({super.key});

  @override
  State createState() => _EcoGoalsPageState();
}

class _EcoGoalsPageState extends State<EcoGoalsPage> {
  final _svc = GamificationService();
  final _sb = Supabase.instance.client;

  int _points = 0;
  List<Map<String, dynamic>> _availablePresets = [];
  List<Map<String, dynamic>> _myGoals = [];
  bool _loading = true;

  bool get _isAuthed => _sb.auth.currentUser != null;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future _loadAll() async {
    final now = DateTime.now();
    final pts = await _svc.getPoints();
    final catalog = await _svc.listActiveGoals();
    final accepted = await _svc.acceptedGoalIds();
    final doneToday = await _svc.completedGoalIdsToday(now);
    final doneOnce = await _svc.completedOneTimeGoalIds();
    final my = await _svc.myGoals();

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
      if (show) presets.add(row);
    }

    if (!mounted) return;
    setState(() {
      _points = pts;
      _availablePresets = presets;
      _myGoals = my;
      _loading = false;
    });
  }

  Future _accept(int id) async {
    final err = await _svc.acceptGoal(id);
    if (!mounted) return;
    if (err != null) {
      if (err.contains('Not authenticated')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to add goals')),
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

  Future _markDone(int id, String kind, int points) async {
    final err =
        await _svc.completeGoal(goalId: id, kind: kind, points: points);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err == null
              ? '+$points pts!'
              : (err.contains('delete') || err.contains('policy'))
                  ? 'Could not remove from My Goals (check DELETE policy).'
                  : (err.contains('unique'))
                      ? 'Already done for this period'
                      : 'Failed: $err',
        ),
      ),
    );
    await _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final noMoreToday = _availablePresets.isEmpty && _myGoals.isEmpty;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Eco Goals'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.emoji_events_outlined),
            onPressed: () => Navigator.pushNamed(context, '/rewards'),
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

                      if (_availablePresets.isNotEmpty)
                        Text('Preset Goals',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),

                      ..._availablePresets.map((row) {
                        final id = row['id'] as int;
                        final title = row['title'] as String;
                        final pts = row['points'] as int;
                        final kind = row['kind'] as String;
                        return _GoalCard(
                          id: id,
                          title: title,
                          points: pts,
                          kind: kind,
                          onAccept: _isAuthed ? _accept : null,
                        );
                      }),

                      const SizedBox(height: 12),

                      if (_myGoals.isNotEmpty)
                        Text('My Goals',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),

                      ..._myGoals.map((row) {
                        final cat = row['goals_catalog'] as Map;
                        final id = row['goal_id'] as int;
                        final title = cat['title'] as String;
                        final pts = cat['points'] as int;
                        final kind = cat['kind'] as String;
                        return Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            title: Text(title),
                            subtitle: Text(
                                '${kind == 'daily' ? 'Daily' : 'One-time'} • $pts pts'),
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
                              borderRadius: BorderRadius.circular(12)),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'No more goals for today — keep up the good work!',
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

class _GoalCard extends StatelessWidget {
  final int id;
  final String title;
  final int points;
  final String kind;
  final Future Function(int id)? onAccept;

  const _GoalCard({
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
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        title: Text(title),
        subtitle:
            Text('${kind == 'daily' ? 'Daily' : 'One-time'} • $points pts'),
        trailing: OutlinedButton(
          onPressed: onAccept == null ? null : () => onAccept!(id),
          child: const Text('Add'),
        ),
      ),
    );
  }
}
