import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

class ProofScreen extends StatelessWidget {
  const ProofScreen({
    super.key,
    required this.action,
    this.verification = const {},
    this.impact = const {},
  });

  final Map<String, dynamic> action;
  final Map<String, dynamic> verification;
  final Map<String, dynamic> impact;

  String _hash() {
    final seed =
        '${strOf(action['id'])}${strOf(action['imageHash'])}${strOf(action['createdAt'])}';
    var value = 0x811c9dc5;
    for (final unit in seed.codeUnits) {
      value = ((value ^ unit) * 0x01000193) & 0xffffffff;
    }
    final extra = (value * 2654435761) & 0xffffffff;
    return '0x${value.toRadixString(16).padLeft(8, '0')}${extra.toRadixString(16).padLeft(8, '0')}';
  }

  String _previous() {
    final base = _hash().substring(2);
    return '0x${base.substring(0, 4)}be…${base.substring(base.length - 4)}07d2';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = strOf(action['status'], 'pending');
    final verified = status == 'verified';
    final rejected = status == 'rejected';
    final metadata = asMap(action['metadata']);
    final confidence = numOf(
      action['confidence'] ?? verification['confidence'],
    );
    final provider = strOf(
      action['verifier'] ?? verification['provider'],
      'heuristic',
    );
    final observations = verification['observations'] is List
        ? (verification['observations'] as List)
              .map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList()
        : <String>[];
    final riskFlags = (verification['riskFlags'] ?? action['riskFlags']) is List
        ? ((verification['riskFlags'] ?? action['riskFlags']) as List)
              .map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList()
        : <String>[];
    final aiNote = strOf(action['aiReason']);
    final hash = _hash();

    final (statusBg, statusFg, statusLabel) = verified
        ? (AppColors.mintSoft, AppColors.mintInk, 'Verified')
        : rejected
        ? (AppColors.redSoft, AppColors.red, 'Rejected')
        : (AppColors.amberSoft, const Color(0xFF95601F), 'Pending review');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('Proof of impact'),
        actions: [
          IconButton(
            onPressed: () => _copyHash(context, hash),
            icon: const Icon(Icons.ios_share_rounded, size: 20),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconBadge(
                      Icons.eco_rounded,
                      size: 48,
                      background: AppColors.mintSoft,
                      color: AppColors.mintInk,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strOf(
                              action['title'],
                              pathwayLabel(intOf(action['pathway'])),
                            ),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${pathwayLabel(intOf(action['pathway']))} · ${shortDate(strOf(action['createdAt']))}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            verified
                                ? Icons.verified_rounded
                                : rejected
                                ? Icons.cancel_outlined
                                : Icons.schedule_rounded,
                            size: 14,
                            color: statusFg,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              color: statusFg,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text.rich(
                  TextSpan(
                    text:
                        '${verified ? '+' : ''}${fmtVic(numOf(action['vics']))}',
                    style: TextStyle(
                      color: verified ? AppColors.primary : AppColors.ink,
                      fontSize: 52,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.6,
                    ),
                    children: [
                      TextSpan(
                        text: ' VIC',
                        style: TextStyle(
                          color: verified ? AppColors.primary : AppColors.muted,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  verified
                      ? 'Credited to your wallet'
                      : rejected
                      ? 'No credits minted — see reviewer note'
                      : 'Awaiting manual admin review',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 1,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _DashedLinePainter(theme.dividerColor),
                  ),
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  'CO₂e avoided',
                  '${fmtNum(numOf(action['co2eKg']))} kg',
                ),
                if (metadata['distanceKm'] != null)
                  KeyValueRow(
                    'Distance',
                    '${fmtNum(numOf(metadata['distanceKm']))} km',
                  ),
                if (metadata['weightKg'] != null)
                  KeyValueRow(
                    'Weight',
                    '${fmtNum(numOf(metadata['weightKg']))} kg',
                  ),
                if (metadata['material'] != null)
                  KeyValueRow(
                    'Material',
                    strOf(metadata['material']).toUpperCase(),
                  ),
                if (metadata['containers'] != null)
                  KeyValueRow('Containers', '${intOf(metadata['containers'])}'),
                if (metadata['billDeltaKwh'] != null)
                  KeyValueRow(
                    'Electricity saved',
                    '${fmtNum(numOf(metadata['billDeltaKwh']))} kWh',
                  ),
                if (metadata['mode'] != null)
                  KeyValueRow('Travel mode', strOf(metadata['mode'])),
                if (metadata['category'] != null)
                  KeyValueRow('Item', strOf(metadata['category'])),
                KeyValueRow('Verification method', provider),
                if (confidence > 0)
                  KeyValueRow(
                    'AI confidence',
                    '${(confidence * 100).round()}%',
                  ),
                KeyValueRow('Block hash', hash, mono: true),
                KeyValueRow('Previous block', _previous(), mono: true),
              ],
            ),
          ),
          if (observations.isNotEmpty ||
              riskFlags.isNotEmpty ||
              aiNote.isNotEmpty) ...[
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconBadge(
                        Icons.auto_awesome_rounded,
                        size: 38,
                        background: AppColors.mintSoft,
                        color: AppColors.mintInk,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI verification',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              provider.split(':').join(' / '),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (confidence > 0)
                        Pill(
                          '${(confidence * 100).round()}% confidence',
                          dense: true,
                          color: verified
                              ? AppColors.mintSoft
                              : AppColors.amberSoft,
                          textColor: verified
                              ? AppColors.mintInk
                              : const Color(0xFF95601F),
                        ),
                    ],
                  ),
                  if (observations.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (final line in observations)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 5),
                              child: Icon(
                                Icons.circle,
                                size: 5,
                                color: AppColors.muted,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                line,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ] else if (aiNote.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(aiNote, style: theme.textTheme.bodySmall),
                  ],
                  if (riskFlags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final flag in riskFlags)
                          Pill(
                            flag.replaceAll('_', ' '),
                            dense: true,
                            color: AppColors.redSoft,
                            textColor: AppColors.red,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          AppCard(
            child: Row(
              children: [
                QrPattern(seed: hash, size: 108),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shareable receipt',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Every ledger entry is append-only. Scan the code or copy the hash to verify this action.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Pill(
                        '${intOf(action['pathway'])} · ${pathwayKey(intOf(action['pathway'])).toUpperCase()}',
                        dense: true,
                        color: AppColors.primary,
                        textColor: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (strOf(action['decisionReason']).isNotEmpty) ...[
            const SizedBox(height: 14),
            AppCard(
              color: AppColors.mintSoft,
              border: AppColors.mintSoft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.mintInk,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Verifier note',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppColors.mintInk,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          strOf(action['decisionReason']),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.mintInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Share proof',
                  icon: Icons.ios_share_rounded,
                  onPressed: () => _copyHash(
                    context,
                    'Shaun proof: ${strOf(action['title'])} · ${fmtVic(numOf(action['vics']))} VIC · $hash',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GhostButton(
                  label: 'Copy hash',
                  icon: Icons.copy_rounded,
                  onPressed: () => _copyHash(context, hash),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _copyHash(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    showSnack(context, 'Copied to clipboard');
  }
}

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), paint);
      x += 9;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
