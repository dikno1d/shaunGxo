import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/ui.dart';
import 'admin_kyc.dart';
import 'admin_products.dart';
import 'admin_tokens.dart';
import 'admin_users.dart';
import 'admin_verify.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppState>().loadAdminDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final stats = state.adminStats;
    final users = asMap(stats['users']);
    final actions = asMap(stats['actions']);
    final kyc = asMap(stats['kyc']);
    final community = asMap(stats['community']);
    final tokens = asMap(state.tokenFlow['totals']);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('Admin org panel'),
        actions: [
          IconButton(
            onPressed: state.busy ? null : () => state.loadAdminDashboard(),
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.loadAdminDashboard(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            if (!state.isAdmin)
              const EmptyState(
                icon: Icons.lock_outline_rounded,
                title: 'Admin access required',
                message:
                    'Sign in with an admin org account to open this panel.',
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.darkBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.darkLine),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.mint.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: AppColors.mint,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Organisation control room',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'KYC · manual review · accounts · token flow · products',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Pill(
                      'LIVE',
                      dense: true,
                      color: AppColors.mint.withValues(alpha: 0.16),
                      textColor: AppColors.mint,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _AdminStat(
                      label: 'Members',
                      value: '${intOf(users['total'])}',
                      icon: Icons.people_outline_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AdminStat(
                      label: 'KYC pending',
                      value: '${intOf(kyc['pending'])}',
                      icon: Icons.badge_outlined,
                      alert: intOf(kyc['pending']) > 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _AdminStat(
                      label: 'Actions pending',
                      value: '${intOf(actions['pending'])}',
                      icon: Icons.fact_check_outlined,
                      alert: intOf(actions['pending']) > 0,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AdminStat(
                      label: 'Circulating VIC',
                      value: fmtVic(numOf(tokens['circulating'])),
                      icon: Icons.savings_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _AdminStat(
                      label: 'Banned',
                      value: '${intOf(users['banned'])}',
                      icon: Icons.block_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AdminStat(
                      label: 'Community posts',
                      value: '${intOf(community['posts'])}',
                      icon: Icons.forum_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const SectionTitle('Operations'),
              _AdminTile(
                icon: Icons.badge_outlined,
                background: AppColors.mintSoft,
                color: AppColors.mintInk,
                title: 'KYC submissions',
                subtitle: 'Review identity documents and approve manually',
                badge: intOf(kyc['pending']) > 0
                    ? '${intOf(kyc['pending'])} pending'
                    : null,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const AdminKyc())),
              ),
              const SizedBox(height: 10),
              _AdminTile(
                icon: Icons.fact_check_outlined,
                background: AppColors.amberSoft,
                color: const Color(0xFF95601F),
                title: 'Manual verification',
                subtitle: 'Approve or reject pending proof-of-action claims',
                badge: intOf(actions['pending']) > 0
                    ? '${intOf(actions['pending'])} queued'
                    : null,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const AdminVerify())),
              ),
              const SizedBox(height: 10),
              _AdminTile(
                icon: Icons.people_alt_outlined,
                background: AppColors.blueSoft,
                color: const Color(0xFF2E5FA8),
                title: 'Signups & accounts',
                subtitle:
                    'Suspend, ban, restore roles, see who joined and when',
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const AdminUsers())),
              ),
              const SizedBox(height: 10),
              _AdminTile(
                icon: Icons.route_rounded,
                background: AppColors.purpleSoft,
                color: const Color(0xFF5547B8),
                title: 'Token flow',
                subtitle: 'Where VIC is minted, redeemed, allocated, and held',
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const AdminTokens())),
              ),
              const SizedBox(height: 10),
              _AdminTile(
                icon: Icons.inventory_2_outlined,
                background: AppColors.amberSoft,
                color: const Color(0xFF95601F),
                title: 'Product updates',
                subtitle:
                    'Edit marketplace offers, pricing, status, and bonuses',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminProducts()),
                ),
              ),
              const SizedBox(height: 22),
              if (state.adminKyc.isNotEmpty) ...[
                SectionTitle(
                  'KYC queue',
                  action: 'Open',
                  onAction: () => Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const AdminKyc())),
                ),
                for (final submission in state.adminKyc.take(3)) ...[
                  _KycPreview(submission: submission),
                  const SizedBox(height: 9),
                ],
              ],
              const SizedBox(height: 8),
              Text(
                'All admin actions are written to the append-only audit log.',
                style: theme.textTheme.labelSmall,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AdminStat extends StatelessWidget {
  const _AdminStat({
    required this.label,
    required this.value,
    required this.icon,
    this.alert = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBadge(
            icon,
            size: 36,
            background: alert ? AppColors.amberSoft : AppColors.mintSoft,
            color: alert ? const Color(0xFF95601F) : AppColors.mintInk,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                ),
                Text(
                  label,
                  style: theme.textTheme.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminTile extends StatelessWidget {
  const _AdminTile({
    required this.icon,
    required this.background,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final Color background;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          IconBadge(icon, size: 44, background: background, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(title, style: theme.textTheme.titleSmall),
                    ),
                    if (badge != null)
                      Pill(
                        badge!,
                        dense: true,
                        color: AppColors.amberSoft,
                        textColor: const Color(0xFF95601F),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.muted,
          ),
        ],
      ),
    );
  }
}

class _KycPreview extends StatelessWidget {
  const _KycPreview({required this.submission});

  final Map<String, dynamic> submission;

  @override
  Widget build(BuildContext context) {
    final user = asMap(submission['user']);
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          AvatarCircle(
            strOf(user['name'], strOf(submission['legalName'], 'Member')),
            size: 38,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strOf(submission['legalName'], 'Submission'),
                  style: theme.textTheme.labelLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${strOf(user['email'])} · ${timeAgo(strOf(submission['createdAt']))}',
                  style: theme.textTheme.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Pill(
            strOf(submission['status'], 'pending'),
            dense: true,
            color: AppColors.amberSoft,
            textColor: const Color(0xFF95601F),
          ),
        ],
      ),
    );
  }
}
