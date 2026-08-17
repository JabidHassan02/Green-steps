// lib/pages/carbon_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/carbon_service.dart';

class CarbonFootprintPage extends StatefulWidget {
  const CarbonFootprintPage({super.key});

  @override
  State createState() => _CarbonFootprintPageState();
}

class _CarbonFootprintPageState extends State<CarbonFootprintPage> {
  final _formKey = GlobalKey<FormState>();
  final _svc = CarbonService();

  DateTime _date = DateTime.now();
  String _transport = 'none';
  final _kmCtrl = TextEditingController();
  final _occCtrl = TextEditingController(text: '1');
  final _kwhCtrl = TextEditingController();
  String _diet = 'mixed';
  final _mealsCtrl = TextEditingController(text: '1');
  final _notesCtrl = TextEditingController();

  double? _transportKg;
  double? _electricityKg;
  double? _dietKg;
  double? _totalKg;
  bool _saving = false;

  @override
  void dispose() {
    _kmCtrl.dispose();
    _occCtrl.dispose();
    _kwhCtrl.dispose();
    _mealsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _calc() {
    final km = double.tryParse(_kmCtrl.text.trim()) ?? 0;
    final occ = double.tryParse(_occCtrl.text.trim()) ?? 1;
    final kwh = double.tryParse(_kwhCtrl.text.trim()) ?? 0;
    final meals = int.tryParse(_mealsCtrl.text.trim()) ?? 0;

    final t = _svc.computeTransport(_transport, km, occ);
    final e = _svc.computeElectricity(kwh);
    final d = _svc.computeDiet(_diet, meals);

    setState(() {
      _transportKg = t;
      _electricityKg = e;
      _dietKg = d;
      _totalKg = double.parse((t + e + d).toStringAsFixed(3));
    });
  }

  Future _save() async {
    if (!_formKey.currentState!.validate()) return;

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to save')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final km = double.tryParse(_kmCtrl.text.trim()) ?? 0;
      final occ = double.tryParse(_occCtrl.text.trim()) ?? 1;
      final kwh = double.tryParse(_kwhCtrl.text.trim()) ?? 0;
      final meals = int.tryParse(_mealsCtrl.text.trim()) ?? 0;

      final row = await _svc.insertCarbonLog(
        userId: user.id,
        date: _date,
        transportMode: _transport,
        transportKm: km,
        carOccupancy: occ,
        electricityKwh: kwh,
        dietType: _diet,
        dietMeals: meals,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );

      setState(() {
        _totalKg = (row['total_kg_co2e'] as num?)?.toDouble();
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved log to Supabase')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Carbon Footprint'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => Navigator.pushNamed(context, '/carbon_history'),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: Colors.green.shade100,
                ),
                child: const Text(
                  'H',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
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
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Card(
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Date
                          Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                  'Date: ${_date.toLocal().toString().substring(0, 10)}'),
                              const Spacer(),
                              TextButton(
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: _date,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2100),
                                  );
                                  if (picked != null) {
                                    setState(() => _date = picked);
                                  }
                                },
                                child: const Text('Change'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Transport
                          Text(
                            'Transport',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _transport,
                            decoration:
                                const InputDecoration(labelText: 'Mode'),
                            items: const [
                              DropdownMenuItem(value: 'none', child: Text('None')),
                              DropdownMenuItem(value: 'car', child: Text('Car')),
                              DropdownMenuItem(value: 'bus', child: Text('Bus')),
                              DropdownMenuItem(value: 'train', child: Text('Train')),
                              DropdownMenuItem(value: 'bike', child: Text('Bike')),
                              DropdownMenuItem(value: 'walk', child: Text('Walk')),
                            ],
                            onChanged: (v) =>
                                setState(() => _transport = v ?? 'none'),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _kmCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Distance (km)'),
                            validator: (v) {
                              if ((_transport == 'none' ||
                                  _transport == 'bike' ||
                                  _transport == 'walk')) {
                                return null;
                              }
                              final x = double.tryParse(v?.trim() ?? '');
                              if (x == null || x < 0) return 'Enter km >= 0';
                              return null;
                            },
                          ),
                          if (_transport == 'car') ...[
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _occCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  labelText: 'Car occupancy (people)'),
                              validator: (v) {
                                final x = double.tryParse(v?.trim() ?? '');
                                if (x == null || x <= 0) {
                                  return 'Enter occupancy > 0';
                                }
                                return null;
                              },
                            ),
                          ],

                          const SizedBox(height: 16),

                          // Electricity
                          Text(
                            'Electricity',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _kwhCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Usage (kWh)'),
                            validator: (v) {
                              if ((v?.trim().isEmpty ?? true)) return null;
                              final x = double.tryParse(v!.trim());
                              if (x == null || x < 0) return 'Enter kWh >= 0';
                              return null;
                            },
                          ),

                          const SizedBox(height: 16),

                          // Diet
                          Text(
                            'Diet',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _diet,
                            decoration:
                                const InputDecoration(labelText: 'Diet type'),
                            items: const [
                              DropdownMenuItem(
                                  value: 'vegan', child: Text('Vegan')),
                              DropdownMenuItem(
                                  value: 'vegetarian', child: Text('Vegetarian')),
                              DropdownMenuItem(
                                  value: 'chicken', child: Text('Chicken-focused')),
                              DropdownMenuItem(
                                  value: 'mixed', child: Text('Mixed')),
                              DropdownMenuItem(
                                  value: 'beef', child: Text('Beef-heavy')),
                            ],
                            onChanged: (v) => setState(() => _diet = v ?? 'mixed'),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _mealsCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Number of meals'),
                            validator: (v) {
                              if ((v?.trim().isEmpty ?? true)) return null;
                              final x = int.tryParse(v!.trim());
                              if (x == null || x < 0) return 'Enter meals >= 0';
                              return null;
                            },
                          ),

                          const SizedBox(height: 20),

                          // Actions
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _calc,
                                  child: const Text('Calculate'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _saving ? null : _save,
                                  child: _saving
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : const Text('Save'),
                                ),
                              ),
                            ],
                          ),

                          // Results
                          if (_totalKg != null) ...[
                            const SizedBox(height: 16),
                            Divider(color: Colors.grey.shade300),
                            const SizedBox(height: 8),
                            Text(
                              'Estimated Emissions',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            if (_transportKg != null)
                              Text(
                                  'Transport: ${_transportKg!.toStringAsFixed(3)} kg CO₂e'),
                            if (_electricityKg != null)
                              Text(
                                  'Electricity: ${_electricityKg!.toStringAsFixed(3)} kg CO₂e'),
                            if (_dietKg != null)
                              Text('Diet: ${_dietKg!.toStringAsFixed(3)} kg CO₂e'),
                            const SizedBox(height: 4),
                            Text(
                              'Total: ${_totalKg!.toStringAsFixed(3)} kg CO₂e',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
