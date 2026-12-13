import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';
import 'proof_screen.dart';
import 'ride_screen.dart';

class EarnScreen extends StatefulWidget {
  const EarnScreen({super.key});

  @override
  State<EarnScreen> createState() => _EarnScreenState();
}

class _Mode {
  const _Mode(
    this.key,
    this.label,
    this.blurb,
    this.icon,
    this.pathway,
    this.title,
    this.resultLabel,
  );

  final String key;
  final String label;
  final String blurb;
  final IconData icon;
  final int pathway;
  final String title;
  final String resultLabel;
}

const _modes = [
  _Mode(
    'recycle',
    'Recycling',
    'Drop clean recyclables',
    Icons.recycling_rounded,
    7,
    'Verified recycling drop',
    'Verified Recycling',
  ),
  _Mode(
    'refill',
    'Refill',
    'Reuse instead of repack',
    Icons.water_drop_outlined,
    2,
    'Zero-packaging refill',
    'Refill Check-in',
  ),
  _Mode(
    'repair',
    'Repair',
    'Fix it, do not replace it',
    Icons.build_outlined,
    1,
    'Circular repair rescue',
    'Verified Repair',
  ),
  _Mode(
    'bill',
    'Energy',
    'Cut kWh and LPG use',
    Icons.bolt_outlined,
    4,
    'Energy bill reduction',
    'Energy Reduction',
  ),
  _Mode(
    'commute',
    'Cycling',
    'Ride and track with GPS',
    Icons.directions_bike_rounded,
    3,
    'GPS cycle commute',
    'Clean Commute',
  ),
];

class _EarnScreenState extends State<EarnScreen> {
  int _modeIndex = 4;
  final _description = TextEditingController();
  final _weight = TextEditingController(text: '1.0');
  final _kwh = TextEditingController(text: '5');
  final _repairShop = TextEditingController(text: 'Sita Repair House');
  double _distance = 4.2;
  int _containers = 1;
  String _material = 'plastic';
  String _repairCategory = 'smartphone';
  String _utility = 'electricity';
  String _commuteMode = 'cycle';
  String? _imageData;
  bool _submitting = false;
  bool _manualCycling = false;

  _Mode get _mode => _modes[_modeIndex];

  @override
  void dispose() {
    _description.dispose();
    _weight.dispose();
    _kwh.dispose();
    _repairShop.dispose();
    super.dispose();
  }

  double get _estimate {
    switch (_mode.key) {
      case 'recycle':
        final factors = {
          'plastic': 1.8,
          'metal': 8.0,
          'paper': 1.0,
          'ewaste': 20.0,
          'glass': 0.3,
          'textile': 3.5,
          'organic': 2.5,
        };
        return (double.tryParse(_weight.text) ?? 1) *
            (factors[_material] ?? 1.8);
      case 'refill':
        return _containers * 0.08;
      case 'repair':
        final factors = {
          'smartphone': 28.0,
          'laptop': 45.0,
          'appliance': 20.0,
          'furniture': 12.0,
          'clothing': 6.0,
          'bicycle': 18.0,
        };
        return factors[_repairCategory] ?? 12;
      case 'bill':
        return (double.tryParse(_kwh.text) ?? 0) * 0.71;
      case 'commute':
        return _distance * 0.17;
      default:
        return 0;
    }
  }

  Map<String, dynamic> _metadata() {
    switch (_mode.key) {
      case 'recycle':
        return {
          'weightKg': double.tryParse(_weight.text) ?? 1,
          'material': _material,
        };
      case 'refill':
        return {'containers': _containers};
      case 'repair':
        return {
          'category': _repairCategory,
          'quantity': 1,
          'repairShop': _repairShop.text,
        };
      case 'bill':
        return {
          'billDeltaKwh': double.tryParse(_kwh.text) ?? 0,
          'utility': _utility,
        };
      case 'commute':
        return {'distanceKm': _distance, 'mode': _commuteMode};
      default:
        return {};
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 72,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final mime = file.mimeType ?? 'image/jpeg';
      setState(() => _imageData = 'data:$mime;base64,${base64Encode(bytes)}');
    } catch (_) {
      if (mounted) {
        showSnack(
          context,
          'Could not open the camera or gallery.',
          error: true,
        );
      }
    }
  }

  Future<void> _startRide() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const RideScreen()));
  }

  Future<void> _submit(AppState state) async {
    if (_description.text.trim().length < 8) {
      showSnack(
        context,
        'Describe the action with a little more detail.',
        error: true,
      );
      return;
    }
    if (_imageData == null) {
      showSnack(
        context,
        'Add a proof photo - the AI checks it against your claim.',
        error: true,
      );
      return;
    }
    setState(() => _submitting = true);
    final response = await state.submitAction({
      'pathway': _mode.pathway,
      'title': _mode.title,
      'description': _description.text.trim(),
      'metadata': _metadata(),
      'image': _imageData ?? '',
      'lat': 27.7172,
      'lng': 85.3240,
    });
    if (!mounted) return;
    setState(() => _submitting = false);
    if (response == null) {
      showSnack(context, state.error ?? 'Submission failed', error: true);
      return;
    }
    final action = asMap(response['action']);
    final verification = asMap(response['verification']);
    setState(() {
      _imageData = null;
      _description.clear();
    });
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProofScreen(
          action: action,
          verification: verification,
          impact: asMap(response['impact']),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final cycling = _mode.key == 'commute';
    final showManual = !cycling || _manualCycling;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Earn VICs',
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'AI checks every action before credits are minted.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.eco_rounded,
                          size: 16,
                          color: AppColors.mintInk,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${fmtVic(state.balance)} VIC',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.mintInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                children: [
                  SizedBox(
                    height: 106,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _modes.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, i) => _PathwayCard(
                        mode: _modes[i],
                        selected: i == _modeIndex,
                        onTap: () => setState(() {
                          _modeIndex = i;
                          _manualCycling = false;
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (cycling) ...[
                    _GpsRideCard(onStart: _startRide),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _manualCycling
                                ? 'Manual ride log - add a photo for the AI check.'
                                : 'Ride is verified live: GPS route + speed + weather.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              setState(() => _manualCycling = !_manualCycling),
                          child: Text(
                            _manualCycling ? 'Use GPS instead' : 'Log manually',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                  if (showManual) ...[
                    _PhotoCard(
                      imageData: _imageData,
                      onCamera: () => _pickImage(ImageSource.camera),
                      onGallery: () => _pickImage(ImageSource.gallery),
                      onClear: () => setState(() => _imageData = null),
                    ),
                    const SizedBox(height: 14),
                    _EstimateCard(mode: _mode, estimate: _estimate),
                    const SizedBox(height: 14),
                    _fields(),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _description,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'What did you do?',
                        hintText:
                            'e.g. I dropped 3 kg of clean plastic bottles at the ward recycling centre.',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: _submitting || state.busy
                          ? 'AI is verifying your proof...'
                          : 'Verify with AI',
                      icon: Icons.auto_awesome_rounded,
                      loading: _submitting || state.busy,
                      onPressed: () => _submit(state),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: TextButton.icon(
                        onPressed: () =>
                            showAppSheet(context, const _HowItWorks()),
                        icon: const Icon(Icons.info_outline_rounded, size: 17),
                        label: const Text('How verification works'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!cycling)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(top: BorderSide(color: theme.dividerColor)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      const IconBadge(
                        Icons.verified_user_outlined,
                        size: 40,
                        background: AppColors.mintSoft,
                        color: AppColors.mintInk,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Photo proof is required. Claims are cross-checked with your history.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _fields() {
    final theme = Theme.of(context);
    switch (_mode.key) {
      case 'recycle':
        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Weight (kg)',
                  prefixIcon: Icon(Icons.scale_outlined),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _material,
                decoration: const InputDecoration(labelText: 'Material'),
                items: const [
                  DropdownMenuItem(value: 'plastic', child: Text('Plastic')),
                  DropdownMenuItem(value: 'metal', child: Text('Metal')),
                  DropdownMenuItem(value: 'paper', child: Text('Paper')),
                  DropdownMenuItem(value: 'ewaste', child: Text('E-waste')),
                  DropdownMenuItem(value: 'glass', child: Text('Glass')),
                  DropdownMenuItem(value: 'textile', child: Text('Textile')),
                  DropdownMenuItem(value: 'organic', child: Text('Organic')),
                ],
                onChanged: (v) => setState(() => _material = v ?? 'plastic'),
              ),
            ),
          ],
        );
      case 'refill':
        return _StepperRow(
          label: 'Containers refilled',
          value: _containers.toDouble(),
          min: 1,
          max: 5,
          step: 1,
          onChanged: (v) => setState(() => _containers = v.round()),
        );
      case 'repair':
        return Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _repairCategory,
              decoration: const InputDecoration(
                labelText: 'Device or item repaired',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'smartphone',
                  child: Text('Smartphone'),
                ),
                DropdownMenuItem(
                  value: 'laptop',
                  child: Text('Laptop / tablet'),
                ),
                DropdownMenuItem(
                  value: 'appliance',
                  child: Text('Home appliance'),
                ),
                DropdownMenuItem(value: 'furniture', child: Text('Furniture')),
                DropdownMenuItem(value: 'clothing', child: Text('Clothing')),
                DropdownMenuItem(value: 'bicycle', child: Text('Bicycle')),
              ],
              onChanged: (v) =>
                  setState(() => _repairCategory = v ?? 'smartphone'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _repairShop,
              decoration: const InputDecoration(
                labelText: 'Repair shop / partner',
                prefixIcon: Icon(Icons.storefront_outlined),
              ),
            ),
          ],
        );
      case 'bill':
        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: _kwh,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'kWh reduced',
                  prefixIcon: Icon(Icons.bolt_outlined),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _utility,
                decoration: const InputDecoration(labelText: 'Utility'),
                items: const [
                  DropdownMenuItem(
                    value: 'electricity',
                    child: Text('Electricity'),
                  ),
                  DropdownMenuItem(value: 'lpg', child: Text('LPG')),
                ],
                onChanged: (v) => setState(() => _utility = v ?? 'electricity'),
              ),
            ),
          ],
        );
      case 'commute':
        return Column(
          children: [
            _StepperRow(
              label: 'Distance (km)',
              value: _distance,
              min: 0.5,
              max: 80,
              step: 0.5,
              onChanged: (v) => setState(() => _distance = v),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final entry in const {
                  'walk': ('Walk', Icons.directions_walk_rounded),
                  'cycle': ('Cycle', Icons.directions_bike_rounded),
                  'transit': ('Transit', Icons.directions_bus_rounded),
                  'carpool': ('Carpool', Icons.people_outline_rounded),
                }.entries) ...[
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _commuteMode = entry.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: EdgeInsets.only(
                          right: entry.key == 'carpool' ? 0 : 7,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _commuteMode == entry.key
                              ? AppColors.primary
                              : theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _commuteMode == entry.key
                                ? AppColors.primary
                                : theme.dividerColor,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              entry.value.$2,
                              size: 21,
                              color: _commuteMode == entry.key
                                  ? Colors.white
                                  : AppColors.muted,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              entry.value.$1,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _commuteMode == entry.key
                                    ? Colors.white
                                    : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class _PathwayCard extends StatelessWidget {
  const _PathwayCard({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final _Mode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 138,
      child: Material(
        color: selected ? AppColors.primary : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? AppColors.primary : theme.dividerColor,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.16)
                        : AppColors.mintSoft,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    mode.icon,
                    size: 19,
                    color: selected ? Colors.white : AppColors.mintInk,
                  ),
                ),
                const Spacer(),
                Text(
                  mode.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  mode.blurb,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Colors.white.withValues(alpha: 0.72)
                        : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GpsRideCard extends StatelessWidget {
  const _GpsRideCard({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF0E7490)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.directions_bike_rounded,
                  color: AppColors.mint,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cycle. Track. Earn.',
                      style: TextStyle(
                        fontFamily: AppTheme.fontDisplay,
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Live GPS + AI + weather proof of pedalling',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _RidePoint(
            icon: Icons.route_rounded,
            title: 'Route map',
            text: 'Your ride is drawn on the map as you pedal.',
          ),
          const SizedBox(height: 8),
          const _RidePoint(
            icon: Icons.speed_rounded,
            title: 'Speed check',
            text: 'Car and bike speeds are rejected - only cycling earns.',
          ),
          const SizedBox(height: 8),
          const _RidePoint(
            icon: Icons.cloud_outlined,
            title: 'Weather context',
            text: 'Local temperature and rainfall are attached to the claim.',
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Start GPS ride',
            icon: Icons.play_arrow_rounded,
            color: AppColors.mint,
            textColor: AppColors.darkBg,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}

class _RidePoint extends StatelessWidget {
  const _RidePoint({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.mint),
        const SizedBox(width: 9),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$title  ',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                TextSpan(
                  text: text,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({
    required this.imageData,
    required this.onCamera,
    required this.onGallery,
    required this.onClear,
  });

  final String? imageData;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(
                Icons.photo_camera_outlined,
                size: 38,
                background: AppColors.mintSoft,
                color: AppColors.mintInk,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Proof photo', style: theme.textTheme.titleSmall),
                    Text(
                      imageData == null
                          ? 'Capture the item, drop-off or receipt.'
                          : 'Photo attached - ready for the AI check.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (imageData != null)
                IconButton(
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded, size: 19),
                ),
            ],
          ),
          if (imageData != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                base64Decode(imageData!.split(',').last),
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _PhotoButton(
                  icon: Icons.camera_alt_rounded,
                  label: 'Camera',
                  primary: true,
                  onTap: onCamera,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PhotoButton(
                  icon: Icons.photo_library_outlined,
                  label: 'Gallery',
                  onTap: onGallery,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoButton extends StatelessWidget {
  const _PhotoButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? AppColors.primary : AppColors.bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: primary ? Colors.white : AppColors.ink,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: primary ? Colors.white : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EstimateCard extends StatelessWidget {
  const _EstimateCard({required this.mode, required this.estimate});

  final _Mode mode;
  final double estimate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.mint.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.eco_rounded,
              color: AppColors.mintInk,
              size: 22,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mode.resultLabel,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Live estimate before verification',
                  style: TextStyle(
                    color: AppColors.mintInk,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${fmtVic(estimate)} VIC',
            style: const TextStyle(
              color: AppColors.mintInk,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final double step;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(
                  value == value.roundToDouble()
                      ? value.toStringAsFixed(0)
                      : value.toStringAsFixed(1),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          _StepButton(
            icon: Icons.remove,
            onTap: value - step < min ? null : () => onChanged(value - step),
          ),
          const SizedBox(width: 8),
          _StepButton(
            icon: Icons.add,
            onTap: value + step > max ? null : () => onChanged(value + step),
            primary: true,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, this.onTap, this.primary = false});

  final IconData icon;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: onTap == null
          ? theme.dividerColor.withValues(alpha: 0.5)
          : (primary ? AppColors.primary : theme.colorScheme.surface),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: onTap == null
                  ? Colors.transparent
                  : (primary ? AppColors.primary : theme.dividerColor),
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: onTap == null
                ? AppColors.muted
                : (primary ? Colors.white : AppColors.ink),
          ),
        ),
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('How verification works', style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Shaun only accepts climate, nature, CO2, pollution, waste and circular economy evidence.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        const _HowRow(
          icon: Icons.photo_camera_outlined,
          title: '1. Attach real evidence',
          text:
              'The vision AI reads your photo and rejects unrelated or recycled images.',
        ),
        const _HowRow(
          icon: Icons.gps_fixed_rounded,
          title: '2. Cycling uses live GPS',
          text:
              'Ride tracking checks route, duration and speed. Motorised trips are rejected.',
        ),
        const _HowRow(
          icon: Icons.auto_awesome_rounded,
          title: '3. Server runs the AI check',
          text:
              'Confidence, topic scope and history decide instant verification or review.',
        ),
        const _HowRow(
          icon: Icons.eco_rounded,
          title: '4. Impact is computed',
          text:
              'CO2e and VICs are calculated deterministically - the AI never invents numbers.',
        ),
      ],
    );
  }
}

class _HowRow extends StatelessWidget {
  const _HowRow({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon, size: 38),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
