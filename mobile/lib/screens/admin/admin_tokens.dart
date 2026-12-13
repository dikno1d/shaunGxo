import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/ui.dart';

class AdminTokens extends StatefulWidget {
  const AdminTokens({super.key});

  @override
  State<AdminTokens> createState() => _AdminTokensState();
}

class _AdminTokensState extends State<AdminTokens> {
  int _days = 30;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.read<AppState>().tokenFlow.isEmpty) {
        context.read<AppState>().loadTokenFlow(days: _days);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final flow = state.tokenFlow;
    final totals = asMap(flow['totals']);
    final daily = asList(flow['daily']);
    final byType = asMap(flow['byType']);
    final redeemed = asMap(flow['redeemedByType']);
    final sponsors = asMap(flow['sponsors']);
    final earners = asList(flow['topEarners']);
    final spenders = asList(flow['topSpenders']);
    final projectsFunded = asMap(flow['projectsFunded']);

    final net =
        numOf(totals['minted']) -
        numOf(totals['redeemed']) -
        numOf(totals['allocated']);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('Token flow'),
        actions: [
          IconButton(
            onPressed: () => state.loadTokenFlow(days: _days),
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.loadTokenFlow(days: _days),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            Row(
              children: [
                for (final d in const [30, 90]) ...[
                  GestureDetector(
                    onTap: () {
                      setState(() => _days = d);
                      state.loadTokenFlow(days: d);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _days == d
                            ? AppColors.ink
                            : theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _days == d
                              ? AppColors.ink
                              : theme.dividerColor,
                        ),
                      ),
                      child: Text(
                        '$d days',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _days == d
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                Text(
                  'as of ${shortDate(DateTime.now().toIso8601String())}',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.darkBg,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.darkLine),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CIRCULATING VIC',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 10.5,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    fmtVic(numOf(totals['circulating'])),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _FlowStat(
                        label: 'Minted',
                        value: numOf(totals['minted']),
                        color: AppColors.mint,
                      ),
                      _FlowStat(
                        label: 'Redeemed',
                        value: numOf(totals['redeemed']),
                        color: const Color(0xFFFFD08A),
                      ),
                      _FlowStat(
                        label: 'Allocated',
                        value: numOf(totals['allocated']),
                        color: const Color(0xFF9CC8FF),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Net in wallets ${fmtVic(net)} VIC · protocol fees ${fmtVic(numOf(totals['protocolFees']))} VIC',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 10.5,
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
                  Row(
                    children: [
                      Text('Daily issuance', style: theme.textTheme.titleSmall),
                      const Spacer(),
                      Text('minted VIC', style: theme.textTheme.labelSmall),
                    ],
                  ),
                  const SizedBox(height: 12),
                  MiniBars(
                    values: daily.map((d) => numOf(d['minted'])).toList(),
                    height: 84,
                    color: AppColors.mint,
                    highlightIndex: daily.isEmpty ? null : daily.length - 1,
                    showGrid: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sponsor capacity',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 10),
                        KeyValueRow(
                          'Committed',
                          fmtVic(numOf(sponsors['committed'])),
                        ),
                        KeyValueRow(
                          'Allocated',
                          fmtVic(numOf(sponsors['allocated'])),
                        ),
                        KeyValueRow(
                          'Available',
                          fmtVic(numOf(sponsors['available'])),
                        ),
                        const SizedBox(height: 6),
                        ProgressLine(
                          numOf(sponsors['committed']) == 0
                              ? 0
                              : numOf(sponsors['allocated']) /
                                    numOf(sponsors['committed']),
                          height: 7,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Movement by type', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 10),
                  if (byType.isEmpty)
                    Text(
                      'No ledger movement yet.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final entry in byType.entries)
                      KeyValueRow(
                        '${entry.key} (${intOf(asMap(entry.value)['count'])} entries)',
                        '${fmtVic(numOf(asMap(entry.value)['vics']))} VIC',
                      ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Where redeemed credits went',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                  if (redeemed.isEmpty)
                    Text(
                      'No redemptions yet.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final entry in redeemed.entries)
                      KeyValueRow(
                        entry.key.toString().replaceAll('_', ' '),
                        '${fmtVic(numOf(entry.value))} VIC',
                      ),
                  if (projectsFunded.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Project allocations',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    for (final entry in projectsFunded.entries)
                      KeyValueRow(
                        entry.key.toString(),
                        '${fmtVic(numOf(entry.value))} VIC',
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Top earners', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        if (earners.isEmpty)
                          Text('No data', style: theme.textTheme.bodySmall)
                        else
                          for (var i = 0; i < earners.take(5).length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: Row(
                                children: [
                                  Text(
                                    '${i + 1}.',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      strOf(earners[i]['name']),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                  Text(
                                    fmtVic(
                                      numOf(earners[i]['totalVicsEarned']),
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Top spenders', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        if (spenders.isEmpty)
                          Text('No data', style: theme.textTheme.bodySmall)
                        else
                          for (var i = 0; i < spenders.take(5).length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: Row(
                                children: [
                                  Text(
                                    '${i + 1}.',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      strOf(spenders[i]['name']),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                  Text(
                                    fmtVic(numOf(spenders[i]['spentVics'])),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FlowStat extends StatelessWidget {
  const _FlowStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            fmtVic(value),
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
