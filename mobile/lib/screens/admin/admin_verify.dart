import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/ui.dart';

class AdminVerify extends StatefulWidget {
  const AdminVerify({super.key});

  @override
  State<AdminVerify> createState() => _AdminVerifyState();
}

class _AdminVerifyState extends State<AdminVerify> {
  String _status = 'pending';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppState>().loadAdminActions(status: _status);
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
        title: const Text('Manual verification'),
        actions: [
          IconButton(
            onPressed: () => state.loadAdminActions(status: _status),
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.loadAdminActions(status: _status),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            Row(
              children: [
                for (final s in const ['pending', 'verified', 'rejected']) ...[
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _status = s);
                        state.loadAdminActions(status: s);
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
            if (state.adminActions.isEmpty)
              EmptyState(
                icon: Icons.fact_check_outlined,
                title: 'No $_status actions',
                message:
                    'Claims that need a human decision appear here with the photo, claim, and AI confidence.',
              )
            else
              for (final action in state.adminActions) ...[
                _ActionCard(
                  action: action,
                  onTap: () => _review(context, state, action),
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
    Map<String, dynamic> action,
  ) async {
    final user = asMap(action['user']);
    final metadata = asMap(action['metadata']);
    final vics = TextEditingController(text: fmtVic(numOf(action['vics'])));
    final co2e = TextEditingController(text: fmtVic(numOf(action['co2eKg'])));
    final note = TextEditingController(text: strOf(action['decisionReason']));
    final status = strOf(action['status'], 'pending');

    await showAppSheet(
      context,
      StatefulBuilder(
        builder: (ctx, setSheet) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBadge(Icons.eco_rounded, size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strOf(action['title'], 'Claim'),
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        Text(
                          '${pathwayLabel(intOf(action['pathway']))} · ${timeAgo(strOf(action['createdAt']))}',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Pill(
                    status,
                    dense: true,
                    color: status == 'verified'
                        ? AppColors.mintSoft
                        : status == 'rejected'
                        ? AppColors.redSoft
                        : AppColors.amberSoft,
                    textColor: status == 'verified'
                        ? AppColors.mintInk
                        : status == 'rejected'
                        ? AppColors.red
                        : const Color(0xFF95601F),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (strOf(action['image']).startsWith('data:image')) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    base64Decode(strOf(action['image']).split(',').last),
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                strOf(action['description']),
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              KeyValueRow(
                'Claimant',
                '${strOf(user['name'])} · ${strOf(user['email'])}',
              ),
              KeyValueRow('Claimant trust', '${intOf(user['trustScore'])}'),
              KeyValueRow(
                'AI confidence',
                '${(numOf(action['confidence']) * 100).round()}%',
              ),
              KeyValueRow('Verifier', strOf(action['verifier'], 'heuristic')),
              if (metadata.isNotEmpty)
                KeyValueRow(
                  'Metadata',
                  metadata.entries
                      .map((e) => '${e.key}: ${e.value}')
                      .join(', '),
                ),
              if (asList(action['riskFlags']).isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final flag in asList(action['riskFlags']))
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
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: vics,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'VIC to mint',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: co2e,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'CO₂e kg'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: note,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Decision note'),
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
                                final ok = await state.rejectAction(
                                  strOf(action['id']),
                                  note: note.text.trim(),
                                );
                                if (ctx.mounted && ok) {
                                  Navigator.pop(ctx);
                                  showSnack(context, 'Claim rejected');
                                }
                              },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Approve & mint',
                        icon: Icons.verified_rounded,
                        loading: state.busy,
                        onPressed: () async {
                          final ok = await state.approveAction(
                            strOf(action['id']),
                            vics: double.tryParse(vics.text),
                            co2eKg: double.tryParse(co2e.text),
                            note: note.text.trim(),
                          );
                          if (ctx.mounted && ok) {
                            Navigator.pop(ctx);
                            showSnack(context, 'Claim approved and VIC minted');
                          }
                        },
                      ),
                    ),
                  ],
                )
              else
                KeyValueRow('Reviewed', shortDate(strOf(action['reviewedAt']))),
            ],
          );
        },
      ),
    );
    vics.dispose();
    co2e.dispose();
    note.dispose();
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.action, required this.onTap});

  final Map<String, dynamic> action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = asMap(action['user']);
    final confidence = (numOf(action['confidence']) * 100).round();
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBadge(
            Icons.eco_rounded,
            size: 42,
            background: confidence >= 60
                ? AppColors.mintSoft
                : AppColors.amberSoft,
            color: confidence >= 60
                ? AppColors.mintInk
                : const Color(0xFF95601F),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strOf(action['title'], 'Claim'),
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${strOf(user['name'], 'Member')} · ${pathwayLabel(intOf(action['pathway']))}',
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text('AI $confidence%', style: theme.textTheme.labelSmall),
                    const SizedBox(width: 10),
                    if (asList(action['riskFlags']).isNotEmpty)
                      Text(
                        '${asList(action['riskFlags']).length} flags',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.red,
                        ),
                      ),
                    const Spacer(),
                    Text(
                      '${fmtVic(numOf(action['vics']))} VIC',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
