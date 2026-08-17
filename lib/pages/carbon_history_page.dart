// lib/pages/carbon_history_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CarbonHistoryPage extends StatefulWidget {
  const CarbonHistoryPage({super.key});

  @override
  State<CarbonHistoryPage> createState() => _CarbonHistoryPageState();
}

class _CarbonHistoryPageState extends State<CarbonHistoryPage> {
  final _sb = Supabase.instance.client;

  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final user = _sb.auth.currentUser;
    if (user == null) return [];
    final rows = await _sb
        .from('carbon_logs')
        .select(
          'id, log_date, total_kg_co2e, transport_mode, transport_distance_km, electricity_kwh, diet_type, diet_meals, notes, created_at',
        )
        .eq('user_id', user.id)
        .order('log_date', ascending: false)
        .order('created_at', ascending: false)
        .limit(500);
    // Ensure exact type: List<Map<String, dynamic>>
    final list = (rows as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return list;
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('History'),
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
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final data = snap.data ?? [];
                if (data.isEmpty) {
                  return const Center(child: Text('No logs yet'));
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: data.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final row = data[i];
                    final dateStr = '${row['log_date']}';
                    final total =
                        (row['total_kg_co2e'] as num?)?.toDouble() ?? 0.0;
                    final tMode =
                        (row['transport_mode'] ?? 'none') as String;
                    final km =
                        (row['transport_distance_km'] as num?)?.toDouble();
                    final kwh =
                        (row['electricity_kwh'] as num?)?.toDouble();
                    final diet = (row['diet_type'] ?? '-') as String;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.green.shade100,
                        child:
                            const Icon(Icons.history, color: Colors.green),
                      ),
                      title: Text(
                        '$dateStr • ${total.toStringAsFixed(3)} kg CO₂e',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        'Transport: $tMode${km != null ? ' ${km.toStringAsFixed(1)} km' : ''} • '
                        'Electricity: ${kwh != null ? '${kwh.toStringAsFixed(1)} kWh' : '—'} • '
                        'Diet: $diet',
                      ),
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (_) => Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Details',
                                    style: theme.textTheme.titleMedium),
                                const SizedBox(height: 8),
                                Text('Date: $dateStr'),
                                Text(
                                    'Total: ${total.toStringAsFixed(3)} kg CO₂e'),
                                Text(
                                    'Transport: $tMode ${km != null ? '(${km.toStringAsFixed(1)} km)' : ''}'),
                                Text(
                                    'Electricity: ${kwh != null ? '${kwh.toStringAsFixed(1)} kWh' : '—'}'),
                                Text('Diet: $diet'),
                                if ((row['notes'] as String?)?.isNotEmpty ==
                                    true) ...[
                                  const SizedBox(height: 8),
                                  Text('Notes: ${row['notes']}'),
                                ],
                                const SizedBox(height: 12),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
