import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';
import 'kyc_screen.dart';

class TrustScreen extends StatelessWidget {
  const TrustScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final score = state.trust;
    final verified = state.actions
        .where((a) => strOf(a['status']) == 'verified')
        .toList();
    final myPosts = state.community
        .where((p) => strOf(p['userId']) == strOf(state.user['id']))
        .toList();
    final myComments = state.community.fold<int>(
      0,
      (sum, p) =>
          sum +
          asList(
            p['comments'],
          ).where((c) => strOf(c['userId']) == strOf(state.user['id'])).length,
    );

    final identity = state.kycStatus == 'approved'
        ? 80
        : state.kycStatus == 'pending'
        ? 55
        : state.kycStatus == 'rejected'
        ? 25
        : 20;
    final consistency = (verified.length * 12 + 20).clamp(0, 100);
    final confidence = verified.isEmpty
        ? 0
        : (verified.fold(0.0, (a, e) => a + numOf(e['confidence'])) /
                  verified.length *
                  100)
              .round();
    final communityChecks = ((myPosts.length * 12) + (myComments * 8) + 15)
        .clamp(0, 100);

    final segments = [
      ('New', 0, 29),
      ('Basic', 30, 49),
      ('Reliable', 50, 69),
      ('Trusted', 70, 84),
      ('Verified+', 85, 100),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('Trust score'),
        actions: [
          IconButton(
            onPressed: () => showAppSheet(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How trust is calculated',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Trust is a server-side reputation score. Identity verification, consistent verified actions, evidence quality, and community participation each contribute. Admins can review and adjust scores during manual checks.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.help_outline_rounded, size: 21),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: '$score',
                          style: theme.textTheme.displayLarge?.copyWith(
                            fontSize: 64,
                          ),
                          children: [
                            TextSpan(
                              text: '/100',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    TrustPill(score),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    for (final s in segments)
                      Expanded(
                        child: Container(
                          height: 8,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                            color: score >= s.$2
                                ? AppColors.primary
                                : theme.dividerColor,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final s in segments)
                      Expanded(
                        child: Text(
                          s.$1,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 8.5,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(trustHint(score), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'What makes up your score',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 14),
                _ScoreRow('Identity', identity),
                _ScoreRow('Consistency', consistency),
                _ScoreRow('Evidence quality', confidence),
                _ScoreRow('Community checks', communityChecks),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Raise your score', style: theme.textTheme.titleSmall),
                const SizedBox(height: 6),
                _RaiseRow(
                  icon: Icons.badge_outlined,
                  label: state.kycStatus == 'approved'
                      ? 'Identity verified'
                      : 'Complete KYC verification',
                  points: state.kycStatus == 'approved' ? 'Done' : '+8',
                  onTap: state.kycStatus == 'approved'
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const KycScreen()),
                        ),
                ),
                _RaiseRow(
                  icon: Icons.local_fire_department_outlined,
                  label: 'Log 5 verified actions in a row',
                  points: '+4',
                ),
                _RaiseRow(
                  icon: Icons.forum_outlined,
                  label: 'Get one community check',
                  points: '+2',
                ),
                _RaiseRow(
                  icon: Icons.receipt_long_outlined,
                  label: 'Add a bill photo to an energy claim',
                  points: '+3',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow(this.label, this.value);

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        children: [
          Row(
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              const Spacer(),
              Text('$value', style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
          const SizedBox(height: 6),
          ProgressLine(value / 100, height: 7),
        ],
      ),
    );
  }
}

class _RaiseRow extends StatelessWidget {
  const _RaiseRow({
    required this.icon,
    required this.label,
    required this.points,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String points;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            IconBadge(icon, size: 38),
            const SizedBox(width: 11),
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
            ),
            Pill(
              points,
              dense: true,
              color: AppColors.mintSoft,
              textColor: AppColors.mintInk,
            ),
          ],
        ),
      ),
    );
  }
}
