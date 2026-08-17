// lib/pages/charts_page.dart

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DataVisualizationPage extends StatefulWidget {
  const DataVisualizationPage({super.key});
  @override
  State<DataVisualizationPage> createState() => _DataVisualizationPageState();
}

class _DataVisualizationPageState extends State<DataVisualizationPage> {
  final _sb = Supabase.instance.client;

  Map<String, double> _weekDailyKg = {};
  List<_Point> _monthPoints = [];
  List<_Bar> _yearBars = [];

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) {
        setState(() {
          _loading = false;
          _error = 'Please log in to view charts';
        });
        return;
      }

      final rows = await _sb
          .from('carbon_logs')
          .select('log_date, total_kg_co2e')
          .eq('user_id', user.id)
          .order('log_date', ascending: true);

      final logs = (rows as List)
          .map((e) => {
                'date': DateTime.parse((e['log_date'] as String)),
                'kg': ((e['total_kg_co2e'] as num?)?.toDouble() ?? 0.0)
              })
          .toList();

      _weekDailyKg = _aggregateLast7Days(logs);
      _monthPoints = _aggregateLast12Months(logs);
      _yearBars = _aggregateCurrentYear(logs);

      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Map<String, double> _aggregateLast7Days(List<Map<String, dynamic>> logs) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    final byDay = <String, double>{
      'Mon': 0, 'Tue': 0, 'Wed': 0, 'Thu': 0, 'Fri': 0, 'Sat': 0, 'Sun': 0
    };
    for (final r in logs) {
      final d = r['date'] as DateTime;
      if (!d.isBefore(start) &&
          !d.isAfter(DateTime(now.year, now.month, now.day))) {
        final k = _weekdayLabel(d.weekday);
        byDay[k] = (byDay[k] ?? 0) + (r['kg'] as double);
      }
    }
    return byDay;
  }

  List<_Point> _aggregateLast12Months(List<Map<String, dynamic>> logs) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final months = <DateTime>[];
    for (int i = 11; i >= 0; i--) {
      months.add(DateTime(start.year, start.month - i, 1));
    }
    final sums = List<double>.filled(12, 0.0);
    for (final r in logs) {
      final d = r['date'] as DateTime;
      for (int idx = 0; idx < months.length; idx++) {
        final m = months[idx];
        final next = DateTime(m.year, m.month + 1, 1);
        if (!d.isBefore(m) && d.isBefore(next)) {
          sums[idx] += (r['kg'] as double);
          break;
        }
      }
    }
    return List.generate(12, (i) => _Point(i.toDouble(), sums[i]));
  }

  List<_Bar> _aggregateCurrentYear(List<Map<String, dynamic>> logs) {
    final now = DateTime.now();
    final yStart = DateTime(now.year, 1, 1);
    final yEndExclusive = DateTime(now.year + 1, 1, 1);
    final byMonth = List<double>.filled(12, 0.0);
    for (final r in logs) {
      final d = r['date'] as DateTime;
      if (!d.isBefore(yStart) && d.isBefore(yEndExclusive)) {
        byMonth[d.month - 1] += (r['kg'] as double);
      }
    }
    return List.generate(12, (i) => _Bar(i + 1, byMonth[i]));
  }

  String _weekdayLabel(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Mon';
      case DateTime.tuesday:
        return 'Tue';
      case DateTime.wednesday:
        return 'Wed';
      case DateTime.thursday:
        return 'Thu';
      case DateTime.friday:
        return 'Fri';
      case DateTime.saturday:
        return 'Sat';
      case DateTime.sunday:
        return 'Sun';
      default:
        return '';
    }
  }

  double _niceInterval(List<double> values) {
    final max = values.fold<double>(0, (a, b) => b > a ? b : a);
    if (max <= 1) return 0.2;
    if (max <= 5) return 1;
    if (max <= 10) return 2;
    if (max <= 20) return 5;
    if (max <= 50) return 10;
    return (max / 5).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Data Visualization'),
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
              : _error != null
                  ? Center(child: Text(_error!))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _SectionCard(
                                title: 'Weekly CO₂e (last 7 days)',
                                child: _buildWeeklyBar(theme),
                              ),
                              const SizedBox(height: 12),

                              _SectionCard(
                                title: 'Monthly CO₂e (last 12 months)',
                                child: _buildMonthlyLine(theme),
                              ),
                              const SizedBox(height: 12),

                              _SectionCard(
                                title: 'Yearly distribution (this year)',
                                child: _buildYearlyHistogram(theme),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _buildWeeklyBar(ThemeData theme) {
    final labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final values = labels.map((l) => _weekDailyKg[l] ?? 0).toList();

    final groups = List.generate(labels.length, (i) {
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: values[i],
            color: Colors.green.shade600,
            width: 14,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    });

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          barGroups: groups,
          gridData: FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: _niceInterval(values),
                reservedSize: 36,
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, meta) {
                  final i = val.toInt();
                  if (i < 0 || i >= labels.length) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(labels[i], style: theme.textTheme.labelSmall),
                  );
                },
              ),
            ),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }

  Widget _buildMonthlyLine(ThemeData theme) {
    final spots = _monthPoints
        .map((p) => FlSpot(p.x, double.parse(p.y.toStringAsFixed(3))))
        .toList();

    return SizedBox(
      height: 240,
      child: LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: Colors.green.shade600,
              barWidth: 3,
              dotData: FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: Colors.green.shade100.withOpacity(0.5),
              ),
            ),
          ],
          gridData: FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 36),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (val, meta) {
                  final i = val.toInt();
                  if (i < 0 || i > 11) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_monthLabelFromIndex(i),
                        style: theme.textTheme.labelSmall),
                  );
                },
              ),
            ),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }

  Widget _buildYearlyHistogram(ThemeData theme) {
    final groups = _yearBars.map((b) {
      return BarChartGroupData(
        x: b.month,
        barRods: [
          BarChartRodData(
            toY: b.kg,
            color: Colors.teal.shade600,
            width: 12,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    }).toList();

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          barGroups: groups,
          gridData: FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 36),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (val, meta) {
                  final m = val.toInt();
                  if (m < 1 || m > 12) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child:
                        Text(_monthShort(m), style: theme.textTheme.labelSmall),
                  );
                },
              ),
            ),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }

  String _monthLabelFromIndex(int i) {
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, 1);
    final m = DateTime(base.year, base.month - (11 - i), 1).month;
    return _monthShort(m);
  }

  String _monthShort(int m) {
    const names = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return names[m];
  }
}

class _Point {
  final double x;
  final double y;
  _Point(this.x, this.y);
}

class _Bar {
  final int month; // 1..12
  final double kg;
  _Bar(this.month, this.kg);
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
