import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';
import 'proof_screen.dart';

class RideScreen extends StatefulWidget {
  const RideScreen({super.key});

  @override
  State<RideScreen> createState() => _RideScreenState();
}

class _RideScreenState extends State<RideScreen> {
  final MapController _map = MapController();
  final ImagePicker _picker = ImagePicker();

  StreamSubscription<Position>? _positionSub;
  Timer? _ticker;
  Position? _last;
  final List<LatLng> _route = [];
  final List<double> _speeds = [];

  static const _fallbackCenter = LatLng(27.7172, 85.3240);
  LatLng _center = _fallbackCenter;

  bool _starting = true;
  bool _tracking = false;
  bool _paused = false;
  bool _review = false;
  bool _submitting = false;
  String? _permissionError;
  String? _gpsHint;

  double _distanceKm = 0;
  int _elapsedSeconds = 0;
  double _maxSpeedKmh = 0;
  Map<String, dynamic>? _climate;
  bool _climateLoading = false;
  String? _imageData;

  String get _detectedMode {
    if (_elapsedSeconds < 20 && _distanceKm < 0.05) return 'waiting';
    final tripAvg = _elapsedSeconds > 0
        ? _distanceKm / _elapsedSeconds * 3600
        : 0.0;
    final fastShare = _speeds.isEmpty
        ? 0.0
        : _speeds.where((s) => s > 35).length / _speeds.length;
    if (tripAvg > 33 || _maxSpeedKmh > 48 || fastShare > 0.25) {
      return 'vehicle';
    }
    if (tripAvg < 6.5 && _maxSpeedKmh < 9) return 'walking';
    return 'cycling';
  }

  String get _modeLabel => switch (_detectedMode) {
    'cycling' => 'Cycling detected',
    'walking' => 'Walking pace',
    'vehicle' => 'Motorised travel',
    _ => 'Waiting for GPS',
  };

  Color get _modeColor => switch (_detectedMode) {
    'cycling' => AppColors.success,
    'walking' => AppColors.amber,
    'vehicle' => AppColors.red,
    _ => AppColors.muted,
  };

  IconData get _modeIcon => switch (_detectedMode) {
    'cycling' => Icons.directions_bike_rounded,
    'walking' => Icons.directions_walk_rounded,
    'vehicle' => Icons.directions_car_rounded,
    _ => Icons.gps_fixed_rounded,
  };

  double get _tripAvgKmh =>
      _elapsedSeconds <= 0 ? 0 : _distanceKm / _elapsedSeconds * 3600;

  @override
  void initState() {
    super.initState();
    _startTracking();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _ticker?.cancel();
    _map.dispose();
    super.dispose();
  }

  Future<void> _startTracking() async {
    setState(() {
      _starting = true;
      _permissionError = null;
      _gpsHint = null;
    });
    try {
      final serviceOn = await Geolocator.isLocationServiceEnabled();
      if (!serviceOn) {
        setState(() {
          _starting = false;
          _permissionError =
              'Location services are switched off. Turn on GPS to track your ride.';
        });
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _starting = false;
          _permissionError =
              'Shaun needs location access to verify real pedalling with GPS speed and route data.';
        });
        return;
      }

      Position? first;
      try {
        first = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 15),
          ),
        );
      } catch (_) {
        first = await Geolocator.getLastKnownPosition();
      }
      if (first == null) {
        setState(() {
          _starting = false;
          _gpsHint = 'Waiting for a GPS fix. Move into open sky and retry.';
        });
        return;
      }

      _placeOnMap(first);
      _listen();
      _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (_tracking && !_paused) {
          setState(() => _elapsedSeconds += 1);
        }
      });
      _loadClimate(first.latitude, first.longitude);
      setState(() {
        _starting = false;
        _tracking = true;
        _paused = false;
      });
    } catch (err) {
      setState(() {
        _starting = false;
        _permissionError = 'Could not start GPS tracking: $err';
      });
    }
  }

  void _listen() {
    _positionSub?.cancel();
    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 3,
      ),
    ).listen(_onPosition, onError: (_) {});
  }

  void _onPosition(Position position) {
    if (!mounted || !_tracking || _paused) return;
    if (position.accuracy > 60) return;

    final point = LatLng(position.latitude, position.longitude);
    var addedSegment = false;
    if (_last != null) {
      final segmentMeters = Geolocator.distanceBetween(
        _last!.latitude,
        _last!.longitude,
        position.latitude,
        position.longitude,
      );
      if (segmentMeters > 1 && segmentMeters < 250) {
        _distanceKm += segmentMeters / 1000;
        addedSegment = true;
      }
    }
    final speed = position.speed * 3.6;
    if (addedSegment && speed.isFinite && speed > 1.5) {
      _speeds.add(speed);
      if (speed > _maxSpeedKmh && speed < 90) _maxSpeedKmh = speed;
    }

    _last = position;
    _route.add(point);
    _center = point;
    if (_tracking && !_paused) {
      _follow();
    }
    if (_climate == null && !_climateLoading) {
      _loadClimate(position.latitude, position.longitude);
    }
    setState(() {});
  }

  void _placeOnMap(Position position) {
    _last = position;
    _center = LatLng(position.latitude, position.longitude);
    _route
      ..clear()
      ..add(_center);
    _follow();
  }

  void _follow() {
    try {
      _map.move(_center, 16.5);
    } catch (_) {}
  }

  Future<void> _loadClimate(double lat, double lng) async {
    if (_climateLoading) return;
    setState(() => _climateLoading = true);
    try {
      final data = asMap(
        await context.read<AppState>().api.get(
          '/api/satellite/context',
          auth: false,
          query: {'lat': '$lat', 'lng': '$lng'},
        ),
      );
      final climate = asMap(data['climate']);
      if (mounted && climate.isNotEmpty) {
        setState(() => _climate = climate);
      }
    } catch (_) {
      if (mounted) setState(() => _climate = null);
    } finally {
      if (mounted) setState(() => _climateLoading = false);
    }
  }

  void _pause() {
    _positionSub?.cancel();
    _positionSub = null;
    setState(() => _paused = true);
  }

  void _resume() {
    _listen();
    setState(() {
      _paused = false;
      _tracking = true;
    });
  }

  void _finish() {
    _positionSub?.cancel();
    _positionSub = null;
    if (_elapsedSeconds < 30 || _distanceKm < 0.3) {
      showSnack(
        context,
        'Ride too short. Pedal for at least 30 seconds and 300 m.',
        error: true,
      );
      _resume();
      return;
    }
    final mode = _detectedMode;
    if (mode != 'cycling') {
      setState(() => _paused = true);
      _showNotCycling(mode);
      return;
    }
    setState(() {
      _tracking = false;
      _paused = true;
      _review = true;
    });
  }

  Future<void> _showNotCycling(String mode) async {
    final keep = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reward only for pedalling'),
        content: Text(
          mode == 'vehicle'
              ? 'GPS speed shows motorised travel (${_tripAvgKmh.toStringAsFixed(1)} km/h average). Shaun only mints VICs for kilometres you actually pedal - no reward was created.'
              : 'This ride looks like walking pace (${_tripAvgKmh.toStringAsFixed(1)} km/h average). Hop on the bike to earn for cycling.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('End without reward'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keep tracking'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (keep == true) {
      _resume();
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1280,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final mime = file.mimeType ?? 'image/jpeg';
      setState(() => _imageData = 'data:$mime;base64,${base64Encode(bytes)}');
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Could not open the camera.', error: true);
      }
    }
  }

  Future<void> _submitRide() async {
    final state = context.read<AppState>();
    final distance = double.parse(_distanceKm.toStringAsFixed(2));
    final weather = _climate ?? const <String, dynamic>{};
    setState(() {
      _submitting = true;
      _review = false;
    });
    final response = await state.submitAction({
      'pathway': 3,
      'title': 'GPS-verified cycle ride',
      'description':
          'Pedalled ${distance.toStringAsFixed(2)} km in ${_elapsedSeconds ~/ 60} min '
          '(${_tripAvgKmh.toStringAsFixed(1)} km/h average). Live GPS route, speed '
          'pattern and local weather were cross-checked by Shaun AI.',
      'metadata': {
        'distanceKm': distance,
        'mode': 'cycle',
        'rideSource': 'gps',
        'modeDetected': _detectedMode,
        'avgSpeedKmh': double.parse(_tripAvgKmh.toStringAsFixed(1)),
        'maxSpeedKmh': double.parse(_maxSpeedKmh.toStringAsFixed(1)),
        'durationSec': _elapsedSeconds,
        'routePoints': _route.length,
        'weather': {
          'tempC': numOf(weather['tempC']),
          'rainfallMm': numOf(weather['rainfallMm']),
          'source': strOf(weather['source']),
        },
      },
      'image': _imageData ?? '',
      'lat': _route.isNotEmpty ? _route.first.latitude : _center.latitude,
      'lng': _route.isNotEmpty ? _route.first.longitude : _center.longitude,
    });
    if (!mounted) return;
    setState(() => _submitting = false);
    if (response == null) {
      showSnack(context, state.error ?? 'Ride submission failed', error: true);
      setState(() => _review = true);
      return;
    }
    final action = asMap(response['action']);
    final verification = asMap(response['verification']);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProofScreen(
          action: action,
          verification: verification,
          impact: asMap(response['impact']),
        ),
      ),
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.close_rounded),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('GPS cycling'),
            Text(
              'AI, GPS and weather verified',
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: _ModeChip(
              label: _modeLabel,
              color: _modeColor,
              icon: _modeIcon,
              dense: true,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Stack(
                  children: [
                    Positioned.fill(child: _mapView()),
                    if (_starting ||
                        _permissionError != null ||
                        _gpsHint != null)
                      Positioned.fill(child: _gpsGate()),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: _WeatherPill(
                        climate: _climate,
                        loading: _climateLoading,
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: _MapButton(
                        icon: Icons.my_location_rounded,
                        onTap: _follow,
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 10,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'OpenStreetMap',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _bottomPanel(theme),
        ],
      ),
    );
  }

  Widget _mapView() {
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: _center,
        initialZoom: 16.5,
        minZoom: 4,
        maxZoom: 19,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'earth.biopulse.biopulse',
        ),
        PolylineLayer(
          polylines: [
            Polyline(
              points: _route,
              strokeWidth: 5,
              color: AppColors.primary,
              borderStrokeWidth: 1.5,
              borderColor: Colors.white.withValues(alpha: 0.85),
            ),
          ],
        ),
        MarkerLayer(
          markers: [
            if (_route.length > 1)
              Marker(
                point: _route.first,
                width: 30,
                height: 30,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                  ),
                  child: const Icon(
                    Icons.flag_rounded,
                    color: Colors.white,
                    size: 15,
                  ),
                ),
              ),
            Marker(
              point: _center,
              width: 46,
              height: 46,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.directions_bike_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _gpsGate() {
    return Container(
      color: Colors.white.withValues(alpha: 0.94),
      padding: const EdgeInsets.all(26),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_permissionError != null) ...[
              const IconBadge(
                Icons.location_off_rounded,
                size: 58,
                background: AppColors.redSoft,
                color: AppColors.red,
              ),
              const SizedBox(height: 16),
              Text(
                'Location access needed',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                _permissionError!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Retry permission',
                icon: Icons.refresh_rounded,
                height: 50,
                onPressed: _startTracking,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Geolocator.openAppSettings(),
                child: const Text('Open app settings'),
              ),
            ] else if (_gpsHint != null) ...[
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(strokeWidth: 2.6),
              ),
              const SizedBox(height: 16),
              Text(
                _gpsHint!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              GhostButton(
                label: 'Try again',
                icon: Icons.gps_fixed_rounded,
                height: 46,
                onPressed: _startTracking,
              ),
            ] else ...[
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(strokeWidth: 2.6),
              ),
              const SizedBox(height: 16),
              Text(
                'Finding your GPS signal...',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bottomPanel(ThemeData theme) {
    final panel = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.07),
            blurRadius: 24,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _Metric(
                    label: 'Distance',
                    value: _distanceKm.toStringAsFixed(2),
                    unit: 'km',
                  ),
                ),
                Expanded(
                  child: _Metric(
                    label: 'Moving time',
                    value: _timeLabel(_elapsedSeconds),
                    unit: '',
                  ),
                ),
                Expanded(
                  child: _Metric(
                    label: 'Avg speed',
                    value: _tripAvgKmh.toStringAsFixed(1),
                    unit: 'km/h',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_review)
              _reviewPanel()
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _InfoLine(
                      icon: _modeIcon,
                      color: _modeColor,
                      title: _modeLabel,
                      subtitle: _detectedMode == 'cycling'
                          ? 'Pedal speed verified - VICs unlocked on submit'
                          : 'Shaun only rewards real cycling telemetry',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_permissionError == null && _gpsHint == null)
                Row(
                  children: [
                    Expanded(
                      child: _paused
                          ? GhostButton(
                              label: 'Resume',
                              icon: Icons.play_arrow_rounded,
                              onPressed: _resume,
                            )
                          : GhostButton(
                              label: 'Pause',
                              icon: Icons.pause_rounded,
                              onPressed: _pause,
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: PrimaryButton(
                        label: 'Finish ride',
                        icon: Icons.flag_rounded,
                        color: AppColors.success,
                        onPressed: _starting ? null : _finish,
                      ),
                    ),
                  ],
                ),
              if (_detectedMode == 'waiting')
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Start pedalling - Shaun needs 300 m of GPS movement before you can finish.',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
    return panel;
  }

  Widget _reviewPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.verified_rounded, color: AppColors.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Cycling confirmed by GPS telemetry',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Max speed ${_maxSpeedKmh.toStringAsFixed(1)} km/h - ${_route.length} route points - weather attached to the AI check.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(fontSize: 11.5),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GhostButton(
                label: _imageData == null
                    ? 'Add photo (optional)'
                    : 'Photo ready',
                icon: _imageData == null
                    ? Icons.camera_alt_outlined
                    : Icons.check_circle_outline_rounded,
                height: 48,
                onPressed: _pickPhoto,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: PrimaryButton(
                label: 'Verify ride & earn',
                icon: Icons.arrow_outward_rounded,
                color: AppColors.success,
                loading: _submitting,
                onPressed: _submitRide,
              ),
            ),
          ],
        ),
        Center(
          child: TextButton(
            onPressed: () => setState(() => _review = false),
            child: const Text('Resume ride'),
          ),
        ),
      ],
    );
  }

  String _timeLabel(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    if (seconds >= 3600) {
      final h = (seconds ~/ 3600).toString();
      return '$h:$m:$s';
    }
    return '$m:$s';
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.unit});

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(fontSize: 11)),
        const SizedBox(height: 3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontFamily: AppTheme.fontDisplay,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
                color: AppColors.ink,
              ),
            ),
            if (unit.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 3),
                child: Text(
                  unit,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconBadge(
          icon,
          size: 40,
          color: color,
          background: color.withValues(alpha: 0.12),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                subtitle,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: 11.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.color,
    required this.icon,
    this.dense = false,
  });

  final String label;
  final Color color;
  final IconData icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 10 : 12,
        vertical: dense ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: dense ? 13 : 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: dense ? 10.5 : 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeatherPill extends StatelessWidget {
  const _WeatherPill({required this.climate, required this.loading});

  final Map<String, dynamic>? climate;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final temp = numOf(climate?['tempC']);
    final rain = numOf(climate?['rainfallMm']);
    final label = climate == null
        ? (loading ? 'Reading weather...' : 'Weather offline')
        : '${temp.toStringAsFixed(0)} C | ${rain.toStringAsFixed(0)} mm rain';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.12),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wb_sunny_outlined, size: 15, color: AppColors.amber),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
      ),
    );
  }
}
