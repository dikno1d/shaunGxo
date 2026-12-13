import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/ui.dart';

class AdminKyc extends StatefulWidget {
  const AdminKyc({super.key});

  @override
  State<AdminKyc> createState() => _AdminKycState();
}

class _AdminKycState extends State<AdminKyc> {
  String _status = 'pending';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppState>().loadAdminKyc(status: _status);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('KYC submissions'),
        actions: [
          IconButton(
            onPressed: () => state.loadAdminKyc(status: _status),
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.loadAdminKyc(status: _status),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            Row(
              children: [
                for (final s in const ['pending', 'approved', 'rejected']) ...[
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _status = s);
                        state.loadAdminKyc(status: s);
                      },
                      child: Container(
                        margin: EdgeInsets.only(right: s == 'rejected' ? 0 : 8),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _status == s
                              ? AppColors.ink
                              : theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _status == s
                                ? AppColors.ink
                                : theme.dividerColor,
                          ),
                        ),
                        child: Text(
                          '${s[0].toUpperCase()}${s.substring(1)}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _status == s
                                ? Colors.white
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            if (state.adminKyc.isEmpty)
              EmptyState(
                icon: Icons.badge_outlined,
                title: 'No $_status submissions',
                message: _status == 'pending'
                    ? 'New KYC submissions from the app land here for manual review.'
                    : 'Nothing in this state right now.',
              )
            else
              for (final submission in state.adminKyc) ...[
                _KycCard(
                  submission: submission,
                  onTap: () => _review(context, state, submission),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _review(
    BuildContext context,
    AppState state,
    Map<String, dynamic> submission,
  ) async {
    final note = TextEditingController(text: strOf(submission['note']));
    final user = asMap(submission['user']);
    final status = strOf(submission['status'], 'pending');
    await showAppSheet(
      context,
      StatefulBuilder(
        builder: (ctx, setSheet) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AvatarCircle(
                    strOf(
                      user['name'],
                      strOf(submission['legalName'], 'Member'),
                    ),
                    size: 44,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strOf(user['name'], 'Applicant'),
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        Text(
                          '${strOf(user['email'])} · trust ${intOf(user['trustScore'])}',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Pill(
                    status,
                    dense: true,
                    color: status == 'approved'
                        ? AppColors.mintSoft
                        : status == 'rejected'
                        ? AppColors.redSoft
                        : AppColors.amberSoft,
                    textColor: status == 'approved'
                        ? AppColors.mintInk
                        : status == 'rejected'
                        ? AppColors.red
                        : const Color(0xFF95601F),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              KeyValueRow('Legal name', strOf(submission['legalName'])),
              KeyValueRow(
                'ID type',
                strOf(submission['idType']).replaceAll('_', ' '),
              ),
              KeyValueRow('ID number', strOf(submission['idNumber'])),
              KeyValueRow('Date of birth', strOf(submission['dob'], '—')),
              KeyValueRow('Address', strOf(submission['address'])),
              KeyValueRow(
                'Submitted',
                shortDate(strOf(submission['createdAt'])),
              ),
              if (asList(submission['riskFlags']).isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final flag in asList(submission['riskFlags']))
                      Pill(
                        flag.toString().replaceAll('_', ' '),
                        dense: true,
                        color: AppColors.redSoft,
                        textColor: AppColors.red,
                        icon: Icons.flag_outlined,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Text('Documents', style: Theme.of(ctx).textTheme.titleSmall),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _Doc(
                      label: 'ID front',
                      data: strOf(submission['documentFront']),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Doc(
                      label: 'ID back',
                      data: strOf(submission['documentBack']),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Doc(
                      label: 'Selfie',
                      data: strOf(submission['selfie']),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: note,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Reviewer note (visible to the applicant)',
                ),
              ),
              const SizedBox(height: 16),
              if (status == 'pending')
                Row(
                  children: [
                    Expanded(
                      child: GhostButton(
                        label: 'Reject',
                        icon: Icons.close_rounded,
                        color: AppColors.red,
                        onPressed: state.busy
                            ? null
                            : () async {
                                final ok = await state.decideKyc(
                                  strOf(submission['id']),
                                  false,
                                  note: note.text.trim(),
                                );
                                if (ctx.mounted && ok) {
                                  Navigator.pop(ctx);
                                  showSnack(context, 'KYC rejected');
                                }
                              },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Approve KYC',
                        icon: Icons.verified_rounded,
                        loading: state.busy,
                        onPressed: () async {
                          final ok = await state.decideKyc(
                            strOf(submission['id']),
                            true,
                            note: note.text.trim(),
                          );
                          if (ctx.mounted && ok) {
                            Navigator.pop(ctx);
                            showSnack(
                              context,
                              'KYC approved. Trust score boosted.',
                            );
                          }
                        },
                      ),
                    ),
                  ],
                )
              else
                KeyValueRow(
                  'Reviewed',
                  shortDate(strOf(submission['reviewedAt'])),
                ),
            ],
          );
        },
      ),
    );
    note.dispose();
  }
}

class _Doc extends StatelessWidget {
  const _Doc({required this.label, required this.data});

  final String label;
  final String data;

  @override
  Widget build(BuildContext context) {
    final hasImage = data.startsWith('data:image');
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.mintSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasImage
                ? Image.memory(
                    base64Decode(data.split(',').last),
                    fit: BoxFit.cover,
                  )
                : const Icon(
                    Icons.image_not_supported_outlined,
                    color: AppColors.muted,
                    size: 24,
                  ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(fontSize: 9.5),
        ),
      ],
    );
  }
}

class _KycCard extends StatelessWidget {
  const _KycCard({required this.submission, required this.onTap});

  final Map<String, dynamic> submission;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final user = asMap(submission['user']);
    final theme = Theme.of(context);
    final status = strOf(submission['status'], 'pending');
    final flags = asList(submission['riskFlags']);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          AvatarCircle(
            strOf(user['name'], strOf(submission['legalName'], 'Member')),
            size: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strOf(submission['legalName'], 'Applicant'),
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Pill(
                      status,
                      dense: true,
                      color: status == 'approved'
                          ? AppColors.mintSoft
                          : status == 'rejected'
                          ? AppColors.redSoft
                          : AppColors.amberSoft,
                      textColor: status == 'approved'
                          ? AppColors.mintInk
                          : status == 'rejected'
                          ? AppColors.red
                          : const Color(0xFF95601F),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${strOf(user['email'])} · ${strOf(submission['idType']).replaceAll('_', ' ')}',
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      timeAgo(strOf(submission['createdAt'])),
                      style: theme.textTheme.labelSmall,
                    ),
                    if (flags.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.flag_outlined, size: 12, color: AppColors.red),
                      const SizedBox(width: 3),
                      Text(
                        '${flags.length} flag${flags.length == 1 ? '' : 's'}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.red,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.muted,
            size: 20,
          ),
        ],
      ),
    );
  }
}
