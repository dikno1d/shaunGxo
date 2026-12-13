import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';
import 'proof_screen.dart';

class EarnScreen extends StatefulWidget {
  const EarnScreen({super.key, this.onHome});

  final VoidCallback? onHome;

  @override
  State<EarnScreen> createState() => _EarnScreenState();
}

class _Mode {
  const _Mode(
    this.key,
    this.label,
    this.icon,
    this.pathway,
    this.title,
    this.resultLabel,
  );

  final String key;
  final String label;
  final IconData icon;
  final int pathway;
  final String title;
  final String resultLabel;
}

const _modes = [
  _Mode(
    'recycle',
    'Recycle',
    Icons.recycling_rounded,
    7,
    'Verified recycling drop',
    'Verified Recycling',
  ),
  _Mode(
    'refill',
    'Refill',
    Icons.water_drop_outlined,
    2,
    'Zero-packaging refill',
    'Refill Check-in',
  ),
  _Mode(
    'repair',
    'Repair',
    Icons.build_outlined,
    1,
    'Circular repair rescue',
    'Verified Repair',
  ),
  _Mode(
    'bill',
    'Bill',
    Icons.bolt_outlined,
    4,
    'Energy bill reduction',
    'Energy Reduction',
  ),
  _Mode(
    'commute',
    'Commute',
    Icons.directions_bike_rounded,
    3,
    'Low-carbon commute',
    'Clean Commute',
  ),
];

class _EarnScreenState extends State<EarnScreen> {
  int _modeIndex = 0;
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
        'Add a photo first - the AI verifies your image against the claim.',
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

  InputDecoration _dark(String label, {Widget? prefix, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: prefix,
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.darkSurface,
      labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.55)),
      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.darkLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.mint, width: 1.4),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.darkLine),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  _RoundDarkButton(
                    icon: Icons.close_rounded,
                    onTap:
                        widget.onHome ?? () => Navigator.of(context).maybePop(),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Scan & Earn',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  _RoundDarkButton(
                    icon: Icons.bolt_rounded,
                    onTap: () => showSnack(
                      context,
                      'The Shaun vision AI reads your photo and claim, then credits verified impact.',
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  children: [
                    _Viewfinder(
                      mode: _mode,
                      imageData: _imageData,
                      onPickGallery: () => _pickImage(ImageSource.gallery),
                    ),
                    const SizedBox(height: 18),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < _modes.length; i++) ...[
                            _ModeChip(
                              mode: _modes[i],
                              selected: i == _modeIndex,
                              onTap: () => setState(() => _modeIndex = i),
                            ),
                            if (i != _modes.length - 1)
                              const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _EstimateCard(mode: _mode, estimate: _estimate),
                    const SizedBox(height: 14),
                    _fields(),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _description,
                      maxLines: 3,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: _dark(
                        'What did you do? e.g. I recycled these plastic bottles...',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 10),
              decoration: const BoxDecoration(
                color: AppColors.darkBg,
                border: Border(top: BorderSide(color: AppColors.darkLine)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _RoundDarkButton(
                          icon: Icons.photo_library_outlined,
                          onTap: () => _pickImage(ImageSource.gallery),
                        ),
                        GestureDetector(
                          onTap: () => _pickImage(ImageSource.camera),
                          child: Container(
                            width: 74,
                            height: 74,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.mint.withValues(alpha: 0.5),
                                width: 2.5,
                              ),
                            ),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: AppColors.mint,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                color: AppColors.darkBg,
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                        _RoundDarkButton(
                          icon: Icons.flip_camera_ios_outlined,
                          onTap: () => _pickImage(ImageSource.camera),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: _submitting || state.busy
                          ? 'AI is reading your photo...'
                          : 'Verify with AI',
                      icon: Icons.arrow_outward_rounded,
                      loading: _submitting || state.busy,
                      color: AppColors.mint,
                      textColor: AppColors.darkBg,
                      onPressed: () => _submit(state),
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
                style: const TextStyle(color: Colors.white),
                onChanged: (_) => setState(() {}),
                decoration: _dark(
                  'Weight (kg)',
                  prefix: const Icon(
                    Icons.scale_outlined,
                    color: AppColors.mint,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _material,
                dropdownColor: AppColors.darkSurface,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _dark('Material'),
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
              dropdownColor: AppColors.darkSurface,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: _dark('Device or item repaired'),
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
              style: const TextStyle(color: Colors.white),
              decoration: _dark(
                'Repair shop / partner',
                prefix: const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.mint,
                ),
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
                style: const TextStyle(color: Colors.white),
                onChanged: (_) => setState(() {}),
                decoration: _dark(
                  'kWh reduced',
                  prefix: const Icon(
                    Icons.bolt_outlined,
                    color: AppColors.mint,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _utility,
                dropdownColor: AppColors.darkSurface,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: _dark('Utility'),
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
                      child: Container(
                        margin: EdgeInsets.only(
                          right: entry.key == 'carpool' ? 0 : 7,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _commuteMode == entry.key
                              ? AppColors.mint
                              : AppColors.darkSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _commuteMode == entry.key
                                ? AppColors.mint
                                : AppColors.darkLine,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              entry.value.$2,
                              size: 21,
                              color: _commuteMode == entry.key
                                  ? AppColors.darkBg
                                  : Colors.white70,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              entry.value.$1,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: _commuteMode == entry.key
                                    ? AppColors.darkBg
                                    : Colors.white70,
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

class _RoundDarkButton extends StatelessWidget {
  const _RoundDarkButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.darkSurface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.darkLine),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _Viewfinder extends StatelessWidget {
  const _Viewfinder({
    required this.mode,
    required this.imageData,
    required this.onPickGallery,
  });

  final _Mode mode;
  final String? imageData;
  final VoidCallback onPickGallery;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 330,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.darkLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imageData != null)
            Image.memory(
              base64Decode(imageData!.split(',').last),
              fit: BoxFit.cover,
            )
          else
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    mode.icon,
                    size: 108,
                    color: AppColors.mint.withValues(alpha: 0.14),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Point at the ${mode.label.toLowerCase()} proof',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.38),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: CustomPaint(painter: _ViewfinderPainter()),
            ),
          ),
          Positioned(
            top: 22,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      imageData == null
                          ? '${mode.label} proof · ready'
                          : '${mode.label} proof · captured',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: GestureDetector(
              onTap: onPickGallery,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.darkBg.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: AppColors.darkLine),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.mint,
                      size: 17,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        imageData == null
                            ? 'Add a photo for AI verification'
                            : 'Photo attached - AI will verify it',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.photo_library_outlined,
                      color: Colors.white54,
                      size: 17,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewfinderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.mint
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 26.0;
    final corners = [
      (Offset.zero, const Offset(len, 0), const Offset(0, len)),
      (
        Offset(size.width, 0),
        Offset(size.width - len, 0),
        Offset(size.width, len),
      ),
      (
        Offset(0, size.height),
        Offset(len, size.height),
        Offset(0, size.height - len),
      ),
      (
        Offset(size.width, size.height),
        Offset(size.width - len, size.height),
        Offset(size.width, size.height - len),
      ),
    ];
    for (final c in corners) {
      canvas.drawLine(c.$1, c.$2, paint);
      canvas.drawLine(c.$1, c.$3, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final _Mode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? Colors.white : AppColors.darkSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? Colors.white : AppColors.darkLine,
          ),
        ),
        child: Row(
          children: [
            Icon(
              mode.icon,
              size: 16,
              color: selected ? AppColors.darkBg : Colors.white70,
            ),
            const SizedBox(width: 6),
            Text(
              mode.label,
              style: TextStyle(
                color: selected ? AppColors.darkBg : Colors.white70,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ],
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
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.darkLine),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.mint.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.eco_rounded,
              color: AppColors.mint,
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
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Live estimate before verification',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '≈ ${fmtVic(estimate)} VIC',
            style: const TextStyle(
              color: AppColors.mint,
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
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.darkLine),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value == value.roundToDouble()
                      ? value.toStringAsFixed(0)
                      : value.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          _StepButton(
            icon: Icons.remove,
            onTap: value - step < min ? null : () => onChanged(value - step),
            dark: true,
          ),
          const SizedBox(width: 8),
          _StepButton(
            icon: Icons.add,
            onTap: value + step > max ? null : () => onChanged(value + step),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, this.onTap, this.dark = false});

  final IconData icon;
  final VoidCallback? onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: dark ? Colors.transparent : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: dark ? AppColors.darkLine : Colors.transparent,
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: dark ? Colors.white.withValues(alpha: 0.7) : AppColors.darkBg,
        ),
      ),
    );
  }
}
