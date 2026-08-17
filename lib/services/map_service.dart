// lib/services/map_service.dart
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

class MapService {
  final _sb = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> listLocations() async {
    final rows = await _sb.from('recycle_locations').select('id, name, lat, lng').order('id');
    return (rows as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> insertLocation({required String name, required double lat, required double lng}) async {
    await _sb.from('recycle_locations').insert({'name': name, 'lat': lat, 'lng': lng});
  }

  Future<void> deleteLocation(int id) async {
    await _sb.from('recycle_locations').delete().eq('id', id);
  }

  // Basic realtime using channel on table
  Stream<void> streamLocations() {
    final controller = StreamController<void>();
    final channel = _sb.channel('recycle_locations_stream')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'recycle_locations',
        callback: (payload) {
          controller.add(null);
        },
      )
      ..subscribe();
    controller.onCancel = () {
      _sb.removeChannel(channel);
    };
    return controller.stream;
  }
}
