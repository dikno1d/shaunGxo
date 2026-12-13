import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';
import 'projects_screen.dart';
import 'proof_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final entries = state.ledger.where((e) {
      final type = strOf(e['type']);
      if (_filter == 'earned') return type == 'mint';
      if (_filter == 'spent') return type == 'redeem' || type == 'allocate';
      return true;
    }).toList();

    final minted = state.ledger
        .where((e) => strOf(e['type']) == 'mint')
        .fold(0.0, (a, e) => a + numOf(e['amountVics']).abs());
    final spent = state.ledger
        .where((e) => ['redeem', 'allocate'].contains(strOf(e['type'])))
        .fold(0.0, (a, e) => a + numOf(e['amountVics']).abs());
    final allocated = state.ledger
        .where((e) => strOf(e['type']) == 'allocate')
        .fold(0.0, (a, e) => a + numOf(e['amountVics']).abs());

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: state.refreshAll,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Wallet', style: theme.textTheme.headlineLarge),
                  ),
                  Pill(
                    '${fmtVic(state.balance)} VIC',
                    icon: Icons.savings_outlined,
                    color: AppColors.mintSoft,
                    textColor: AppColors.mintInk,
                    dense: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AVAILABLE TO SPEND',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 10.5,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text.rich(
                      TextSpan(
                        text: fmtVic(state.balance),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 46,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.5,
                        ),
                        children: const [
                          TextSpan(
                            text: ' VIC',
                            style: TextStyle(
                              color: AppColors.mint,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _WalletStat(
                            label: 'Earned',
                            value: fmtVic(minted),
                            color: AppColors.mint,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 34,
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 16),
                            child: _WalletStat(
                              label: 'Spent',
                              value: fmtVic(spent),
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 34,
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 16),
                            child: _WalletStat(
                              label: 'To nature',
                              value: fmtVic(allocated),
                              color: const Color(0xFFFFD08A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _redeemSheet(context, state),
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(
                                color: AppColors.mint,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.redeem_rounded,
                                    size: 18,
                                    color: AppColors.darkBg,
                                  ),
                                  SizedBox(width: 7),
                                  Text(
                                    'Redeem',
                                    style: TextStyle(
                                      color: AppColors.darkBg,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ProjectsScreen(),
                              ),
                            ),
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.28),
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.forest_outlined,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 7),
                                  Text(
                                    'Restore',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _TokenFlowCard(state: state),
              const SizedBox(height: 22),
              Row(
                children: [
                  Text(
                    'Activity',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  _FilterChip(
                    label: 'All',
                    value: 'all',
                    current: _filter,
                    onTap: (v) => setState(() => _filter = v),
                  ),
                  const SizedBox(width: 6),
                  _FilterChip(
                    label: 'Earned',
                    value: 'earned',
                    current: _filter,
                    onTap: (v) => setState(() => _filter = v),
                  ),
                  const SizedBox(width: 6),
                  _FilterChip(
                    label: 'Spent',
                    value: 'spent',
                    current: _filter,
                    onTap: (v) => setState(() => _filter = v),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (entries.isEmpty)
                EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No activity yet',
                  message:
                      'Verified actions and redemptions appear here with a full audit trail.',
                  action: 'Log an action',
                  onAction: () {},
                )
              else
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < entries.length; i++) ...[
                        _LedgerRow(
                          entry: entries[i],
                          onTap: () => _openEntry(context, state, entries[i]),
                        ),
                        if (i != entries.length - 1)
                          Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: theme.dividerColor,
                          ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              if (state.projects.isNotEmpty)
                AppCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProjectsScreen()),
                  ),
                  color: AppColors.mintSoft,
                  border: AppColors.mintSoft,
                  child: Row(
                    children: [
                      const IconBadge(Icons.forest_rounded, size: 46),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Send credits to restoration',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Every VIC allocated is tracked to a satellite-audited forest tranche.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: AppColors.mintInk,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openEntry(
    BuildContext context,
    AppState state,
    Map<String, dynamic> entry,
  ) async {
    final type = strOf(entry['type']);
    if (type == 'mint' &&
        strOf(entry['referenceType']) == 'action' &&
        strOf(entry['referenceId']).isNotEmpty) {
      final id = strOf(entry['referenceId']);
      Map<String, dynamic>? action;
      for (final a in state.actions) {
        if (strOf(a['id']) == id) {
          action = a;
          break;
        }
      }
      if (action == null) {
        try {
          final data = asMap(await state.api.get('/api/actions/$id'));
          action = asMap(data['action']);
        } catch (_) {
          action = null;
        }
      }
      if (action != null && context.mounted) {
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => ProofScreen(action: action!)));
        return;
      }
    }
    if (!context.mounted) return;
    await showAppSheet(
      context,
      Builder(
        builder: (ctx) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strOf(entry['note'], 'Ledger entry'),
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            KeyValueRow('Type', type),
            KeyValueRow('Amount', '${fmtVic(numOf(entry['amountVics']))} VIC'),
            KeyValueRow(
              'Balance after',
              '${fmtVic(numOf(entry['balanceAfter']))} VIC',
            ),
            KeyValueRow(
              'Reference',
              '${strOf(entry['referenceType'])} · ${strOf(entry['referenceId'])}',
            ),
            KeyValueRow('Recorded', shortDate(strOf(entry['createdAt']))),
            const SizedBox(height: 12),
            Text(
              'Every ledger row is append-only and included in the platform audit export.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _redeemSheet(BuildContext context, AppState state) async {
    final amount = TextEditingController(text: '5');
    String type = 'wallet_cashback';
    await showAppSheet(
      context,
      StatefulBuilder(
        builder: (ctx, setSheet) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Redeem VIC', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Balance ${fmtVic(state.balance)} VIC. Choose a destination for your credits.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Amount (VIC)'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in [1, 5, 10, 25])
                    GestureDetector(
                      onTap: () => setSheet(() => amount.text = '$preset'),
                      child: Pill(
                        '$preset VIC',
                        color: AppColors.mintSoft,
                        textColor: AppColors.mintInk,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Destination'),
                items: const [
                  DropdownMenuItem(
                    value: 'wallet_cashback',
                    child: Text('Wallet cashback'),
                  ),
                  DropdownMenuItem(
                    value: 'repair_discount',
                    child: Text('Repair discount'),
                  ),
                  DropdownMenuItem(
                    value: 'refill_rebate',
                    child: Text('Refill rebate'),
                  ),
                  DropdownMenuItem(
                    value: 'transit_voucher',
                    child: Text('Transit voucher'),
                  ),
                  DropdownMenuItem(
                    value: 'utility_cashback',
                    child: Text('Utility cashback'),
                  ),
                ],
                onChanged: (v) => setSheet(() => type = v ?? type),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Confirm redemption',
                icon: Icons.check_rounded,
                loading: state.busy,
                onPressed: () async {
                  final value = double.tryParse(amount.text) ?? 0;
                  if (value <= 0) {
                    showSnack(ctx, 'Enter a valid amount', error: true);
                    return;
                  }
                  final ok = await state.redeem(type, value);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    showSnack(
                      context,
                      ok
                          ? 'Redeemed ${fmtVic(value)} VIC'
                          : (state.error ?? 'Redemption failed'),
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
    amount.dispose();
  }
}

class _WalletStat extends StatelessWidget {
  const _WalletStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

class _TokenFlowCard extends StatelessWidget {
  const _TokenFlowCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final minted = state.ledger
        .where((e) => strOf(e['type']) == 'mint')
        .fold(0.0, (a, e) => a + numOf(e['amountVics']).abs());
    final redeemed = state.ledger
        .where((e) => strOf(e['type']) == 'redeem')
        .fold(0.0, (a, e) => a + numOf(e['amountVics']).abs());
    final allocated = state.ledger
        .where((e) => strOf(e['type']) == 'allocate')
        .fold(0.0, (a, e) => a + numOf(e['amountVics']).abs());
    final destination = <String, double>{};
    for (final e in state.ledger.where(
      (e) => ['redeem', 'allocate'].contains(strOf(e['type'])),
    )) {
      final key = strOf(e['type']) == 'allocate'
          ? 'Restoration'
          : strOf(e['referenceId'], 'cashback');
      destination[key] = (destination[key] ?? 0) + numOf(e['amountVics']).abs();
    }
    final total = destination.values.fold(0.0, (a, b) => a + b);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(
                Icons.route_rounded,
                size: 36,
                background: AppColors.purpleSoft,
                color: Color(0xFF5547B8),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Where your tokens go',
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      'A live view of every VIC movement',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _FlowMetric(
                  label: 'Earned',
                  value: minted,
                  color: AppColors.primary,
                ),
              ),
              Expanded(
                child: _FlowMetric(
                  label: 'Redeemed',
                  value: redeemed,
                  color: const Color(0xFF95601F),
                ),
              ),
              Expanded(
                child: _FlowMetric(
                  label: 'To nature',
                  value: allocated,
                  color: AppColors.mintInk,
                ),
              ),
            ],
          ),
          if (total > 0) ...[
            const SizedBox(height: 16),
            for (final item
                in destination.entries.toList()
                  ..sort((a, b) => b.value.compareTo(a.value)))
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        item.key.replaceAll('_', ' '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: ProgressLine(
                        item.value / total,
                        height: 7,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 9),
                    SizedBox(
                      width: 58,
                      child: Text(
                        '${fmtVic(item.value)} VIC',
                        textAlign: TextAlign.right,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Redeem or allocate credits to see where they flow.',
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _FlowMetric extends StatelessWidget {
  const _FlowMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          fmtVic(value),
          style: TextStyle(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(fontSize: 10.5),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.value,
    required this.current,
    required this.onTap,
  });

  final String label;
  final String value;
  final String current;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final selected = value == current;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.ink
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.ink : Theme.of(context).dividerColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.entry, required this.onTap});

  final Map<String, dynamic> entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = strOf(entry['type']);
    final amount = numOf(entry['amountVics']);
    final positive = amount >= 0;
    final icon = switch (type) {
      'mint' => Icons.eco_rounded,
      'redeem' => Icons.redeem_rounded,
      'allocate' => Icons.forest_rounded,
      _ => Icons.receipt_long_rounded,
    };
    final bg = switch (type) {
      'mint' => AppColors.mintSoft,
      'redeem' => AppColors.amberSoft,
      'allocate' => AppColors.blueSoft,
      _ => AppColors.purpleSoft,
    };
    final fg = switch (type) {
      'mint' => AppColors.mintInk,
      'redeem' => const Color(0xFF95601F),
      'allocate' => const Color(0xFF2E5FA8),
      _ => const Color(0xFF5547B8),
    };
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          children: [
            IconBadge(icon, size: 40, background: bg, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strOf(entry['note'], type),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${shortDate(strOf(entry['createdAt']))} · ${type.toUpperCase()}',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            Text(
              '${positive ? '+' : ''}${fmtVic(amount)} VIC',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: positive ? AppColors.mintInk : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
