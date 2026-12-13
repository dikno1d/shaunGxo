import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';

class KycScreen extends StatefulWidget {
  const KycScreen({super.key});

  @override
  State<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends State<KycScreen> {
  final _legalName = TextEditingController();
  final _idNumber = TextEditingController();
  final _dob = TextEditingController();
  final _address = TextEditingController();
  String _idType = 'national_id';
  String? _front;
  String? _back;
  String? _selfie;
  bool _seeded = false;

  @override
  void dispose() {
    _legalName.dispose();
    _idNumber.dispose();
    _dob.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pick(String which) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1400,
      imageQuality: 70,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final data =
        'data:${file.mimeType ?? 'image/jpeg'};base64,${base64Encode(bytes)}';
    setState(() {
      if (which == 'front') _front = data;
      if (which == 'back') _back = data;
      if (which == 'selfie') _selfie = data;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final submission = asMap(state.kyc['submission']);
    final status = state.kycStatus;

    if (!_seeded && submission.isNotEmpty) {
      _seeded = true;
      _legalName.text = strOf(submission['legalName'], state.userName);
      _idNumber.text = strOf(submission['idNumber']);
      _dob.text = strOf(submission['dob']);
      _address.text = strOf(submission['address']);
      _idType = strOf(submission['idType'], 'national_id');
    }

    final (bg, fg, icon, title, message) = switch (status) {
      'approved' => (
        AppColors.mintSoft,
        AppColors.mintInk,
        Icons.verified_rounded,
        'Identity verified',
        'Your KYC is approved. This unlocks higher trust and faster manual checks.',
      ),
      'pending' => (
        AppColors.amberSoft,
        const Color(0xFF95601F),
        Icons.schedule_rounded,
        'Under manual review',
        'The admin org panel has your submission. Most reviews finish within one working day.',
      ),
      'rejected' => (
        AppColors.redSoft,
        AppColors.red,
        Icons.cancel_outlined,
        'Needs another try',
        strOf(submission['note'], 'Please resubmit clearer documents.'),
      ),
      _ => (
        theme.colorScheme.surface,
        AppColors.muted,
        Icons.badge_outlined,
        'Verify your identity',
        'Manual KYC is required before large redemptions and merchant payouts.',
      ),
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('KYC verification'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          AppCard(
            color: bg,
            border: bg,
            child: Row(
              children: [
                Icon(icon, color: fg, size: 30),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(color: fg),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        message,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: fg.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (status == 'approved' || status == 'pending')
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Submitted details', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  KeyValueRow(
                    'Legal name',
                    strOf(submission['legalName'], _legalName.text),
                  ),
                  KeyValueRow(
                    'ID type',
                    strOf(submission['idType'], _idType).replaceAll('_', ' '),
                  ),
                  KeyValueRow(
                    'ID number',
                    _mask(strOf(submission['idNumber'], _idNumber.text)),
                  ),
                  KeyValueRow(
                    'Address',
                    strOf(submission['address'], _address.text),
                  ),
                  KeyValueRow(
                    'Submitted',
                    shortDate(strOf(submission['createdAt'])),
                  ),
                  if (asList(submission['riskFlags']).isNotEmpty)
                    KeyValueRow(
                      'Review flags',
                      asList(submission['riskFlags']).join(', '),
                    ),
                ],
              ),
            )
          else ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Identity details', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _legalName,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Full legal name',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _idType,
                    decoration: const InputDecoration(labelText: 'ID type'),
                    items: const [
                      DropdownMenuItem(
                        value: 'national_id',
                        child: Text('National ID'),
                      ),
                      DropdownMenuItem(
                        value: 'passport',
                        child: Text('Passport'),
                      ),
                      DropdownMenuItem(
                        value: 'driver_license',
                        child: Text('Driver license'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _idType = v ?? _idType),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _idNumber,
                    decoration: const InputDecoration(labelText: 'ID number'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _dob,
                    decoration: const InputDecoration(
                      labelText: 'Date of birth (YYYY-MM-DD)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _address,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Residential address',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Documents', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    'Documents stay in the private admin review queue. They are never shown in the community.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  _DocTile(
                    label: 'ID front',
                    image: _front,
                    icon: Icons.credit_card_outlined,
                    onTap: () => _pick('front'),
                  ),
                  const SizedBox(height: 10),
                  _DocTile(
                    label: 'ID back',
                    image: _back,
                    icon: Icons.credit_card_rounded,
                    onTap: () => _pick('back'),
                  ),
                  const SizedBox(height: 10),
                  _DocTile(
                    label: 'Selfie with ID',
                    image: _selfie,
                    icon: Icons.face_retouching_natural_outlined,
                    onTap: () => _pick('selfie'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: status == 'rejected'
                  ? 'Resubmit for review'
                  : 'Submit for manual review',
              icon: Icons.send_rounded,
              loading: state.busy,
              onPressed: () async {
                if (_legalName.text.trim().length < 3 ||
                    _idNumber.text.trim().length < 4 ||
                    _address.text.trim().length < 5) {
                  showSnack(
                    context,
                    'Complete your name, ID number, and address',
                    error: true,
                  );
                  return;
                }
                final result = await state.submitKyc({
                  'legalName': _legalName.text.trim(),
                  'idType': _idType,
                  'idNumber': _idNumber.text.trim(),
                  'dob': _dob.text.trim(),
                  'address': _address.text.trim(),
                  'documentFront': _front ?? '',
                  'documentBack': _back ?? '',
                  'selfie': _selfie ?? '',
                });
                if (context.mounted) {
                  showSnack(
                    context,
                    result != null
                        ? 'KYC submitted to the admin org panel'
                        : (state.error ?? 'Submission failed'),
                  );
                }
              },
            ),
            const SizedBox(height: 12),
            Text(
              'By submitting you confirm the documents are yours. Fraudulent KYC can lead to a permanent ban.',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ],
      ),
    );
  }

  String _mask(String value) {
    if (value.length <= 4) return value;
    return '${value.substring(0, 2)}••••${value.substring(value.length - 3)}';
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile({
    required this.label,
    required this.image,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String? image;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: image == null
                  ? Container(
                      width: 46,
                      height: 46,
                      color: AppColors.mintSoft,
                      child: Icon(icon, color: AppColors.mintInk, size: 21),
                    )
                  : Image.memory(
                      base64Decode(image!.split(',').last),
                      width: 46,
                      height: 46,
                      fit: BoxFit.cover,
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                image == null ? 'Add $label' : '$label attached',
                style: theme.textTheme.labelLarge,
              ),
            ),
            const Icon(
              Icons.upload_file_outlined,
              size: 19,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
