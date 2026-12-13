import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  String _period = 'week';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final now = DateTime.now();
    final windowDays = switch (_period) {
      'month' => 30,
      'year' => 365,
      _ => 7,
    };
    final verified = state.actions
        .where((a) => strOf(a['status']) == 'verified')
        .toList();
    final inWindow = verified.where((a) {
      final at = DateTime.tryParse(strOf(a['createdAt']));
      return at != null && now.difference(at).inDays < windowDays;
    }).toList();
    final total = inWindow.fold(0.0, (a, e) => a + numOf(e['co2eKg']));

    final (values, labels) = _series(inWindow, verified);
    final goal = switch (_period) {
      'month' => 10.0,
      'year' => 100.0,
      _ => 2.0,
    };
    final progress = (total / goal).clamp(0.0, 1.0);
    final streak = _streak(verified);
    final byPathway = asMap(state.summary['byPathway']);
    final pathwayEntries =
        byPathway.entries
            .map((e) => (intOf(e.key), numOf(e.value)))
            .where((e) => e.$2 > 0)
            .toList()
          ..sort((a, b) => b.$2.compareTo(a.$2));
    final pathwayTotal = pathwayEntries.fold(0.0, (a, b) => a + b.$2);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('Insights'),
        actions: [
          IconButton(
            onPressed: () => showAppSheet(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How insights work',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Only verified actions count. CO₂e is computed server-side from emission factors, not from your input alone. Manual approvals are included once an admin signs off.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  const KeyValueRow('Window', 'Week, month, rolling year'),
                  const KeyValueRow('Source', 'Server-side verified ledger'),
                  KeyValueRow('Actions in view', '${inWindow.length}'),
                ],
              ),
            ),
            icon: const Icon(Icons.info_outline_rounded, size: 20),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Row(
                children: [
                  for (final p in const ['week', 'month', 'year'])
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _period = p),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _period == p
                                ? AppColors.ink
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${p[0].toUpperCase()}${p.substring(1)}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _period == p
                                  ? Colors.white
                                  : theme.colorScheme.onSurface,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('This $_period', style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                text: fmtNum(total, dp: 2),
                style: theme.textTheme.displayLarge,
                children: [
                  TextSpan(
                    text: '  kg CO₂e',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.mintInk,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AppCard(
              child: Column(
                children: [
                  MiniBars(
                    values: values,
                    labels: labels,
                    height: 130,
                    color: AppColors.mint,
                    highlightIndex: values.length - 1,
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
                        const IconBadge(
                          Icons.local_fire_department_rounded,
                          size: 38,
                          background: AppColors.amberSoft,
                          color: Color(0xFF95601F),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '$streak day${streak == 1 ? '' : 's'}',
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          'Current streak',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IconBadge(
                          Icons.adjust_rounded,
                          size: 38,
                          background: AppColors.mintSoft,
                          color: AppColors.mintInk,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${(progress * 100).round()}%',
                          style: theme.textTheme.headlineSmall,
                        ),
                        ProgressLine(progress, height: 6),
                        const SizedBox(height: 5),
                        Text(
                          '${fmtNum(total)} of ${fmtNum(goal)} kg goal',
                          style: theme.textTheme.labelSmall,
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
                  Row(
                    children: [
                      Text('By category', style: theme.textTheme.titleSmall),
                      const Spacer(),
                      Text('kg CO₂e', style: theme.textTheme.labelSmall),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (pathwayEntries.isEmpty)
                    Text(
                      'Verified actions will be split by category here.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final entry in pathwayEntries) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.purple,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 112,
                              child: Text(
                                pathwayLabel(entry.$1),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            Expanded(
                              child: ProgressLine(
                                pathwayTotal == 0 ? 0 : entry.$2 / pathwayTotal,
                                height: 9,
                                color: AppColors.purple,
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 60,
                              child: Text(
                                fmtNum(entry.$2),
                                textAlign: TextAlign.right,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              color: AppColors.mintSoft,
              border: AppColors.mintSoft,
              child: Row(
                children: [
                  const Icon(
                    Icons.tips_and_updates_outlined,
                    color: AppColors.mintInk,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add a refill or a repair',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppColors.mintInk,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'A second category fills the split and lifts your trust score.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.mintInk.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  (List<double>, List<String>) _series(
    List<Map<String, dynamic>> inWindow,
    List<Map<String, dynamic>> all,
  ) {
    const weekday = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
    final now = DateTime.now();
    if (_period == 'week') {
      final values = <double>[];
      final labels = <String>[];
      for (var i = 6; i >= 0; i--) {
        final day = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: i));
        final sum = inWindow.fold(0.0, (a, e) {
          final at = DateTime.tryParse(strOf(e['createdAt']));
          if (at == null) return a;
          return at.year == day.year &&
                  at.month == day.month &&
                  at.day == day.day
              ? a + numOf(e['co2eKg'])
              : a;
        });
        values.add(sum);
        labels.add(weekday[day.weekday - 1].substring(0, 1));
      }
      return (values, labels);
    }
    if (_period == 'month') {
      final values = List<double>.filled(4, 0);
      final labels = ['W1', 'W2', 'W3', 'W4'];
      for (final e in inWindow) {
        final at = DateTime.tryParse(strOf(e['createdAt']));
        if (at == null) continue;
        final week = ((now.difference(at).inDays) / 7)
            .floor()
            .clamp(0, 3)
            .toInt();
        values[3 - week] += numOf(e['co2eKg']);
      }
      return (values, labels);
    }
    final values = List<double>.filled(12, 0);
    for (final e in inWindow) {
      final at = DateTime.tryParse(strOf(e['createdAt']));
      if (at == null) continue;
      values[at.month - 1] += numOf(e['co2eKg']);
    }
    return (values, months);
  }

  int _streak(List<Map<String, dynamic>> verified) {
    final days = <String>{};
    for (final a in verified) {
      final at = DateTime.tryParse(strOf(a['createdAt']));
      if (at != null) days.add('${at.year}-${at.month}-${at.day}');
    }
    var streak = 0;
    var cursor = DateTime.now();
    while (true) {
      final key = '${cursor.year}-${cursor.month}-${cursor.day}';
      if (days.contains(key)) {
        streak += 1;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }
}
