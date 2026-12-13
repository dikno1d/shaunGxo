import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('Restoration'),
      ),
      body: RefreshIndicator(
        onRefresh: state.loadProjects,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryDeep, AppColors.primary],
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
                      const Icon(
                        Icons.forest_rounded,
                        color: AppColors.mint,
                        size: 26,
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'Satellite-audited restoration',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Send VIC to native reforestation. NGO payouts release in tranches only when Sentinel-2 vegetation checks confirm survival.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _HeroStat(
                        label: 'Projects',
                        value: '${state.projects.length}',
                      ),
                      const SizedBox(width: 26),
                      _HeroStat(
                        label: 'Hectares',
                        value: fmtNum(
                          state.projects.fold(
                            0.0,
                            (a, p) => a + numOf(p['areaHa']),
                          ),
                        ),
                      ),
                      const SizedBox(width: 26),
                      _HeroStat(
                        label: 'Escrow VIC',
                        value: fmtVic(
                          state.projects.fold(
                            0.0,
                            (a, p) => a + numOf(p['escrowVics']),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (state.projects.isEmpty)
              const EmptyState(
                icon: Icons.forest_outlined,
                title: 'No projects published',
                message:
                    'Restoration sites appear here once an NGO is onboarded.',
              )
            else
              for (final project in state.projects) ...[
                _ProjectCard(
                  project: project,
                  onTap: () => _projectSheet(context, state, project),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _projectSheet(
    BuildContext context,
    AppState state,
    Map<String, dynamic> project,
  ) async {
    final amount = TextEditingController(text: '1');
    await showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(Icons.forest_rounded, size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strOf(project['name'], 'Restoration project'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strOf(project['location']),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            strOf(project['nativeSpecies'], 'Native species'),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          KeyValueRow('Area', '${fmtNum(numOf(project['areaHa']))} ha'),
          KeyValueRow(
            'Baseline NDVI',
            fmtNum(numOf(project['baselineNdvi']), dp: 2),
          ),
          KeyValueRow(
            'Current NDVI',
            fmtNum(numOf(project['currentNdvi']), dp: 2),
          ),
          KeyValueRow(
            'Survival',
            '${fmtNum(numOf(project['survivalPct']), dp: 0)}%',
          ),
          KeyValueRow('Escrow', '${fmtVic(numOf(project['escrowVics']))} VIC'),
          KeyValueRow(
            'Remaining',
            '${fmtVic(numOf(project['remainingVics']))} VIC',
          ),
          const SizedBox(height: 8),
          ProgressLine(
            (numOf(project['survivalPct']) / 100).clamp(0.0, 1.0),
            height: 9,
          ),
          const SizedBox(height: 18),
          Text('Allocate VIC', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Balance ${fmtVic(state.balance)} VIC. Tranches release only after a satellite audit.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount (VIC)'),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Send to restoration',
            icon: Icons.forest_outlined,
            loading: state.busy,
            onPressed: () async {
              final value = double.tryParse(amount.text) ?? 0;
              if (value <= 0) {
                showSnack(context, 'Enter a valid amount', error: true);
                return;
              }
              final ok = await state.allocate(strOf(project['id']), value);
              if (context.mounted) {
                Navigator.pop(context);
                showSnack(
                  context,
                  ok
                      ? 'Allocated ${fmtVic(value)} VIC to restoration'
                      : (state.error ?? 'Allocation failed'),
                );
              }
            },
          ),
          if (asList(project['tranches']).isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Payout tranches',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            for (final t in asList(project['tranches']))
              KeyValueRow(
                'Tranche ${intOf(t['index']) + 1} · ${intOf(t['pct'])}%',
                boolOf(t['released'])
                    ? 'Released'
                    : 'Locked · ${fmtVic(numOf(t['amount']))} VIC',
              ),
          ],
        ],
      ),
    );
    amount.dispose();
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.mint,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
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

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.onTap});

  final Map<String, dynamic> project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final survival = numOf(project['survivalPct']);
    final atRisk = strOf(project['status']) == 'at-risk';
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                Icons.forest_rounded,
                size: 44,
                background: atRisk ? AppColors.amberSoft : AppColors.mintSoft,
                color: atRisk ? const Color(0xFF95601F) : AppColors.mintInk,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strOf(project['name'], 'Project'),
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${strOf(project['location'])} · ${fmtNum(numOf(project['areaHa']))} ha',
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Pill(
                atRisk ? 'At risk' : strOf(project['status'], 'active'),
                dense: true,
                color: atRisk ? AppColors.amberSoft : AppColors.mintSoft,
                textColor: atRisk ? const Color(0xFF95601F) : AppColors.mintInk,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text('Sapling survival', style: theme.textTheme.bodySmall),
              const Spacer(),
              Text(
                '${fmtNum(survival, dp: 0)}%',
                style: theme.textTheme.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: 6),
          ProgressLine(
            survival / 100,
            height: 8,
            color: atRisk ? AppColors.amber : AppColors.primary,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '${fmtVic(numOf(project['escrowVics']))} VIC escrow',
                style: theme.textTheme.labelSmall,
              ),
              const Spacer(),
              Text(
                '${fmtVic(numOf(project['remainingVics']))} VIC remaining',
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
