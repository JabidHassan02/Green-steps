// lib/pages/recycling_map_page.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/map_service.dart';

class RecyclingMapPage extends StatefulWidget {
  const RecyclingMapPage({super.key});

  @override
  State createState() => _RecyclingMapPageState();
}

class _RecyclingMapPageState extends State<RecyclingMapPage> {
  // Bangladesh center and default zoom per spec
  static const LatLng _bangladeshCenter = LatLng(23.6850, 90.3563);
  static const double _defaultZoom = 6.95;

  final _mapService = MapService();
  final _nameCtrl = TextEditingController();
  final _coordCtrl = TextEditingController();

  final Set<Marker> _markers = {};
  GoogleMapController? _controller;

  bool _loading = true;
  bool _pickingLocation = false;
  LatLng? _pendingPick;
  Map<String, dynamic>? _selected; // {id, name, lat, lng}
  StreamSubscription? _realtimeSub;

  @override
  void initState() {
    super.initState();
    _initLoad();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _coordCtrl.dispose();
    _realtimeSub?.cancel();
    super.dispose();
  }

  CameraPosition get _initialCamera =>
      const CameraPosition(target: _bangladeshCenter, zoom: _defaultZoom);

  Future<void> _initLoad() async {
    await _loadMarkers();
    _realtimeSub = _mapService.streamLocations().listen((_) async {
      await _loadMarkers();
    });
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _loadMarkers() async {
    final rows = await _mapService.listLocations();
    final Set<Marker> ms = {};
    for (final r in rows) {
      final id = r['id'] as int;
      final name = r['name'] as String? ?? 'Recycle spot';
      final lat = (r['lat'] as num).toDouble();
      final lng = (r['lng'] as num).toDouble();
      ms.add(
        Marker(
          markerId: MarkerId('loc_$id'),
          position: LatLng(lat, lng),
          infoWindow: InfoWindow(title: name, snippet: '$lat, $lng'),
          onTap: () {
            setState(() {
              _selected = {'id': id, 'name': name, 'lat': lat, 'lng': lng};
            });
          },
        ),
      );
    }
    if (!mounted) return;
    setState(() {
      _markers
        ..clear()
        ..addAll(ms);
    });
  }

  Future<void> _openForm() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Recycle shop name',
                prefixIcon: Icon(Icons.store_mall_directory_outlined),
                filled: true,
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _coordCtrl,
              decoration: const InputDecoration(
                labelText: 'GPS coordinate (lat, lng)',
                prefixIcon: Icon(Icons.pin_drop_outlined),
                hintText: 'e.g., 23.8103, 90.4125',
                filled: true,
              ),
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.place_outlined),
                  label: const Text('Choose location'),
                  onPressed: () {
                    Navigator.pop(context);
                    setState(() {
                      _pickingLocation = true;
                      _selected = null;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Tap on the map to pick a location, then tap ✓'),
                      ),
                    );
                  },
                ),
                const Spacer(),
                ElevatedButton.icon(
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Submit'),
                  onPressed: _submit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name required')),
      );
      return;
    }

    final coordText = _coordCtrl.text.trim();
    LatLng? pos;

    if (coordText.isNotEmpty) {
      final parts = coordText.split(',');
      if (parts.length == 2) {
        final lat = double.tryParse(parts[0].trim());
        final lng = double.tryParse(parts[1].trim());
        if (lat != null &&
            lng != null &&
            _validLat(lat) &&
            _validLng(lng)) {
          pos = LatLng(lat, lng);
        }
      }
    }

    pos ??= _pendingPick;

    if (pos == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Choose a location or enter coordinates')),
      );
      return;
    }

    try {
      await _mapService.insertLocation(
        name: name,
        lat: pos.latitude,
        lng: pos.longitude,
      );
      _nameCtrl.clear();
      _coordCtrl.clear();
      _pendingPick = null;
      if (!mounted) return;
      await _loadMarkers();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location submitted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $e')),
      );
    }
  }

  bool _validLat(double x) => x >= -90 && x <= 90;
  bool _validLng(double x) => x >= -180 && x <= 180;

  Future<void> _locateMe() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied')),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final cam = CameraUpdate.newLatLngZoom(
        LatLng(pos.latitude, pos.longitude),
        14,
      );
      await _controller?.animateCamera(cam);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not get location: $e')),
      );
    }
  }

  Future<void> _goToBangladesh() async {
    final cam = CameraUpdate.newCameraPosition(
      CameraPosition(target: _bangladeshCenter, zoom: _defaultZoom),
    );
    await _controller?.animateCamera(cam);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recycling Map'),
        centerTitle: true,
        actions: [
          if (_pickingLocation)
            IconButton(
              tooltip: 'Confirm pick',
              icon: const Icon(Icons.check),
              onPressed: () async {
                if (_pendingPick == null) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'Tap on the map to pick a point')),
                  );
                  return;
                }
                final lat =
                    _pendingPick!.latitude.toStringAsFixed(6);
                final lng =
                    _pendingPick!.longitude.toStringAsFixed(6);
                setState(() {
                  _pickingLocation = false;
                  _coordCtrl.text = '$lat, $lng';
                });
                await _openForm();
              },
            )
          else
            IconButton(
              tooltip: 'Add recycling spot',
              icon: const Icon(Icons.add),
              onPressed: _openForm,
            ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _initialCamera,
            onMapCreated: (c) => _controller = c,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            compassEnabled: true,
            markers: _buildMarkersWithPending(),
            onTap: (pos) {
              if (_pickingLocation) {
                setState(() => _pendingPick = pos);
              } else {
                setState(() => _selected = null);
              }
            },
          ),

          // Locate current position (moved to bottom-left)
          Positioned(
            right: 9,
            bottom: 100,
            child: FloatingActionButton.small(
              heroTag: 'locate_me',
              onPressed: _locateMe,
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              child: const Icon(Icons.my_location),
            ),
          ),

          // Go to Bangladesh center (bottom-right)
          Positioned(
            right: 9,
            bottom: 150,
            child: FloatingActionButton.small(
              heroTag: 'go_bd',
              onPressed: _goToBangladesh,
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              child: const Icon(Icons.flag),
            ),
          ),

          // Selected marker sheet
          if (_selected != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 88,
              child: _MarkerCard(
                data: _selected!,
                onDelete: () async {
                  final id = _selected!['id'] as int;
                  try {
                    await _mapService.deleteLocation(id);
                    if (!mounted) return;
                    setState(() => _selected = null);
                    await _loadMarkers();
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Delete failed: $e')),
                    );
                  }
                },
                onClose: () => setState(() => _selected = null),
              ),
            ),

          if (_loading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  Set<Marker> _buildMarkersWithPending() {
    if (_pickingLocation && _pendingPick != null) {
      return {
        ..._markers,
        Marker(
          markerId: const MarkerId('pending_pick'),
          position: _pendingPick!,
          icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueAzure),
          infoWindow: const InfoWindow(title: 'Picked location'),
        ),
      };
    }
    return _markers;
  }
}

class _MarkerCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final Future<void> Function() onDelete;
  final VoidCallback onClose;

  const _MarkerCard({
    required this.data,
    required this.onDelete,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final name = data['name'] as String? ?? 'Recycle spot';
    final lat = (data['lat'] as num).toDouble();
    final lng = (data['lng'] as num).toDouble();
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.store, color: Colors.green),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                      '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}'),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Delete for all',
              icon: const Icon(Icons.delete_outline,
                  color: Colors.redAccent),
              onPressed: onDelete,
            ),
            IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close),
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}
