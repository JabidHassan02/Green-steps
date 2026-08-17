import 'package:supabase_flutter/supabase_flutter.dart';

class GamificationService {
  final _sb = Supabase.instance.client;

  String? get _uid => _sb.auth.currentUser?.id;

  // -------- Points (ledger-based) --------
  Future<int> getPoints() async {
    final uid = _uid;
    if (uid == null) return 0;
    final rows = await _sb
        .from('points_ledger')
        .select('points')
        .eq('user_id', uid);
    final list = (rows as List).cast<Map>();
    return list.fold<int>(0, (acc, r) => acc + (r['points'] as int));
  }

  Future<void> awardPoints({
    required String source,
    int? sourceId,
    required int points,
  }) async {
    final uid = _uid;
    if (uid == null) throw 'Not authenticated';
    await _sb.from('points_ledger').insert({
      'user_id': uid,
      'source': source, // 'challenge' | 'goal' | 'redemption' | 'manual'
      'source_id': sourceId,
      'points': points, // positive for awards, negative for redemptions
    });
  }

  // -------- Tips --------
  Future<Map<String, dynamic>?> randomDailyTip() async {
    final rows = await _sb
        .from('tips_catalog')
        .select('id, tip')
        .eq('active', true)
        .limit(1);
    final list = (rows as List).cast<Map>();
    return list.isEmpty ? null : Map<String, dynamic>.from(list.first);
  }

  Future<void> saveTip(int tipId) async {
    final uid = _uid;
    if (uid == null) throw 'Not authenticated';
    await _sb.from('saved_tips').upsert(
      {'user_id': uid, 'tip_id': tipId},
      onConflict: 'user_id,tip_id',
    );
  }

  // -------- Challenges (catalog + state) --------
  Future<List<Map<String, dynamic>>> listActiveChallenges() async {
    final rows = await _sb
        .from('challenges_catalog')
        .select('id, title, points, kind')
        .eq('active', true)
        .order('id');
    return (rows as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Set<int>> acceptedChallengeIds() async {
    final uid = _uid;
    if (uid == null) return {};
    final rows = await _sb
        .from('user_challenges')
        .select('challenge_id')
        .eq('user_id', uid);
    return ((rows as List)
        .map((e) => (e as Map)['challenge_id'] as int))
        .toSet();
  }

  Future<Set<int>> completedChallengeIdsToday(DateTime when) async {
    final uid = _uid;
    if (uid == null) return {};
    final today = when.toIso8601String().substring(0, 10);
    final rows = await _sb
        .from('daily_challenge_completions')
        .select('challenge_id')
        .eq('user_id', uid)
        .eq('completed_on', today);
    return ((rows as List)
        .map((e) => (e as Map)['challenge_id'] as int))
        .toSet();
  }

  Future<Set<int>> completedOneTimeChallengeIds() async {
    final uid = _uid;
    if (uid == null) return {};
    final rows = await _sb
        .from('one_time_challenge_completions')
        .select('challenge_id')
        .eq('user_id', uid);
    return ((rows as List)
        .map((e) => (e as Map)['challenge_id'] as int))
        .toSet();
  }

  // CHANGED: return String? error instead of throwing
  Future<String?> acceptChallenge(int challengeId) async {
    final uid = _uid;
    if (uid == null) return 'Not authenticated';
    try {
      await _sb.from('user_challenges').upsert(
        {
          'user_id': uid,
          'challenge_id': challengeId,
          'status': 'accepted',
        },
        onConflict: 'user_id,challenge_id',
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> completeChallenge({
    required int challengeId,
    required String kind, // 'daily' | 'one_time'
    required int points,
    DateTime? when,
  }) async {
    final uid = _uid;
    if (uid == null) return 'Not authenticated';
    final today = (when ?? DateTime.now()).toIso8601String().substring(0, 10);
    try {
      if (kind == 'daily') {
        await _sb.from('daily_challenge_completions').insert({
          'user_id': uid,
          'challenge_id': challengeId,
          'completed_on': today,
        });
      } else {
        await _sb.from('one_time_challenge_completions').insert({
          'user_id': uid,
          'challenge_id': challengeId,
        });
      }

      await awardPoints(source: 'challenge', sourceId: challengeId, points: points);

      // Remove from "My Challenges" after completion
      await _sb
          .from('user_challenges')
          .delete()
          .eq('user_id', uid)
          .eq('challenge_id', challengeId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<List<Map<String, dynamic>>> myChallenges() async {
    final uid = _uid;
    if (uid == null) return [];
    final rows = await _sb
        .from('user_challenges')
        .select('challenge_id, status, accepted_at, challenges_catalog (title, points, kind)')
        .eq('user_id', uid)
        .order('accepted_at', ascending: false);
    return (rows as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // -------- Goals (catalog + state) --------
  Future<List<Map<String, dynamic>>> listActiveGoals() async {
    final rows = await _sb
        .from('goals_catalog')
        .select('id, title, points, kind')
        .eq('active', true)
        .order('id');
    return (rows as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Set<int>> acceptedGoalIds() async {
    final uid = _uid;
    if (uid == null) return {};
    final rows = await _sb
        .from('user_goals')
        .select('goal_id')
        .eq('user_id', uid);
    return ((rows as List)
        .map((e) => (e as Map)['goal_id'] as int))
        .toSet();
  }

  Future<Set<int>> completedGoalIdsToday(DateTime when) async {
    final uid = _uid;
    if (uid == null) return {};
    final today = when.toIso8601String().substring(0, 10);
    final rows = await _sb
        .from('daily_goal_completions')
        .select('goal_id')
        .eq('user_id', uid)
        .eq('completed_on', today);
    return ((rows as List)
        .map((e) => (e as Map)['goal_id'] as int))
        .toSet();
  }

  Future<Set<int>> completedOneTimeGoalIds() async {
    final uid = _uid;
    if (uid == null) return {};
    final rows = await _sb
        .from('one_time_goal_completions')
        .select('goal_id')
        .eq('user_id', uid);
    return ((rows as List)
        .map((e) => (e as Map)['goal_id'] as int))
        .toSet();
  }

  // CHANGED: return String? error instead of throwing
  Future<String?> acceptGoal(int goalId) async {
    final uid = _uid;
    if (uid == null) return 'Not authenticated';
    try {
      await _sb.from('user_goals').upsert(
        {
          'user_id': uid,
          'goal_id': goalId,
          'status': 'accepted',
        },
        onConflict: 'user_id,goal_id',
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> completeGoal({
    required int goalId,
    required String kind, // 'daily' | 'one_time'
    required int points,
    DateTime? when,
  }) async {
    final uid = _uid;
    if (uid == null) return 'Not authenticated';
    final today = (when ?? DateTime.now()).toIso8601String().substring(0, 10);
    try {
      if (kind == 'daily') {
        await _sb.from('daily_goal_completions').insert({
          'user_id': uid,
          'goal_id': goalId,
          'completed_on': today,
        });
      } else {
        await _sb.from('one_time_goal_completions').insert({
          'user_id': uid,
          'goal_id': goalId,
        });
      }

      await awardPoints(source: 'goal', sourceId: goalId, points: points);

      // Remove from "My Goals" after completion
      await _sb
          .from('user_goals')
          .delete()
          .eq('user_id', uid)
          .eq('goal_id', goalId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<List<Map<String, dynamic>>> myGoals() async {
    final uid = _uid;
    if (uid == null) return [];
    final rows = await _sb
        .from('user_goals')
        .select('goal_id, status, accepted_at, goals_catalog (title, points, kind)')
        .eq('user_id', uid)
        .order('accepted_at', ascending: false);
    return (rows as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // -------- Rewards: auto-badges + leaderboard --------
  Map<String, dynamic> currentBadgeFromPoints(int pts) {
    if (pts >= 1000) return {'name': 'Diamond', 'threshold': 1000};
    if (pts >= 600) return {'name': 'Platinum', 'threshold': 600};
    if (pts >= 300) return {'name': 'Gold', 'threshold': 300};
    if (pts >= 150) return {'name': 'Silver', 'threshold': 150};
    if (pts >= 50) return {'name': 'Bronze', 'threshold': 50};
    return {'name': 'None', 'threshold': 0};
  }

  int? nextBadgeThreshold(int pts) {
    if (pts < 50) return 50;
    if (pts < 150) return 150;
    if (pts < 300) return 300;
    if (pts < 600) return 600;
    if (pts < 1000) return 1000;
    return null;
  }

  // Enrich leaderboard with display_name from profiles
  // Returns: [{ user_id, total_points, display_name, ... }]
  Future<List<Map<String, dynamic>>> top10Leaderboard() async {
    final rows = await _sb.rpc('leaderboard_top10');
    final list = (rows as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    // Collect unique user IDs (UUIDs)
    final ids = list.map((e) => e['user_id'] as String).toSet().toList();
    if (ids.isNotEmpty) {
      // Build PostgREST 'in' list: ("id1","id2",...)
      final inValues =
          '(${ids.map((id) => '"$id"').join(',')})';

      final profRows = await _sb
          .from('profiles')
          .select('id, full_name')
          .filter('id', 'in', inValues);

      final profiles = (profRows as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final nameById = <String, String>{
        for (final p in profiles)
          p['id'] as String: (p['full_name'] as String?)?.trim() ?? ''
      };

      for (final row in list) {
        final uid = row['user_id'] as String;
        final name = nameById[uid];
        row['display_name'] =
            (name != null && name.isNotEmpty) ? name : '${uid.substring(0, 6)}…';
      }
    } else {
      for (final row in list) {
        final uid = row['user_id'] as String;
        row['display_name'] = '${uid.substring(0, 6)}…';
      }
    }

    return list;
  }

  // Deprecated: manual redemption (kept for backward compatibility)
  Future<String?> redeem(int rewardId, int cost) async {
    final uid = _uid;
    if (uid == null) return 'Not authenticated';
    final balance = await getPoints();
    if (balance < cost) return 'Not enough points';
    await awardPoints(source: 'redemption', sourceId: rewardId, points: -cost);
    await _sb.from('reward_redemptions').insert({
      'user_id': uid, 'reward_id': rewardId,
    });
    return null;
  }
}
