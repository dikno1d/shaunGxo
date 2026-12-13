import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';
import 'community_screen.dart';
import 'insights_screen.dart';
import 'projects_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onTab});

  final ValueChanged<int> onTab;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final summary = state.summary;
    final daily = asList(summary['daily']);
    final week = daily.length > 7 ? daily.sublist(daily.length - 7) : daily;
    final values = week.map((d) => numOf(d['co2e'])).toList();
    final labels = week
        .map(
          (d) =>
              [
                'M',
                'T',
                'W',
                'T',
                'F',
                'S',
                'S',
              ][DateTime.tryParse(strOf(d['day']))?.weekday == null
                  ? 0
                  : DateTime.parse(strOf(d['day'])).weekday - 1],
        )
        .toList();
    final userInfo = asMap(summary['user']);
    final counts = asMap(summary['counts']);
    final posts = state.community.take(2).toList();
    final project = state.projects.isNotEmpty ? state.projects.first : null;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: state.refreshAll,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          state.userName,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontSize: 25,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CommunityScreen(),
                      ),
                    ),
                    child: Container(
                      width: 44,
                      height: 44,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: const Icon(Icons.forum_outlined, size: 21),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => onTab(4),
                    child: AvatarCircle(state.userName, size: 44),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _BalanceHero(
                state: state,
                onEarn: () => onTab(1),
                onWallet: () => onTab(2),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'CO₂e avoided',
                      value:
                          '${fmtNum(numOf(userInfo['totalCo2eSaved'] ?? summary['user']?['totalCo2eSaved']))} kg',
                      icon: Icons.cloud_outlined,
                      color: AppColors.mintInk,
                      background: AppColors.mintSoft,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                      label: 'Actions verified',
                      value: '${intOf(counts['verified'])}',
                      icon: Icons.verified_outlined,
                      color: const Color(0xFF7A5318),
                      background: AppColors.amberSoft,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                      label: 'Leaderboard',
                      value: summary['rank'] == null
                          ? '—'
                          : '#${intOf(summary['rank'])}',
                      icon: Icons.leaderboard_outlined,
                      color: const Color(0xFF5547B8),
                      background: AppColors.purpleSoft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const SectionTitle('Quick actions'),
              Row(
                children: [
                  Expanded(child: _QuickDark(onTap: () => onTab(1))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        _QuickAction(
                          icon: Icons.directions_bike_rounded,
                          label: 'Log commute',
                          color: const Color(0xFF5547B8),
                          background: AppColors.purpleSoft,
                          onTap: () => onTab(1),
                        ),
                        const SizedBox(height: 12),
                        _QuickAction(
                          icon: Icons.forum_rounded,
                          label: 'Community',
                          color: AppColors.mintInk,
                          background: AppColors.mintSoft,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const CommunityScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        _QuickAction(
                          icon: Icons.storefront_rounded,
                          label: 'Market',
                          color: const Color(0xFF95601F),
                          background: AppColors.amberSoft,
                          onTap: () => onTab(3),
                        ),
                        const SizedBox(height: 12),
                        _QuickAction(
                          icon: Icons.savings_outlined,
                          label: 'Wallet',
                          color: const Color(0xFF2E5FA8),
                          background: AppColors.blueSoft,
                          onTap: () => onTab(2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'This week',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 3),
                              Text.rich(
                                TextSpan(
                                  text:
                                      '${fmtNum(values.fold(0.0, (a, b) => a + b))} ',
                                  style: theme.textTheme.headlineLarge,
                                  children: [
                                    TextSpan(
                                      text: 'kg CO₂e',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: AppColors.mintInk,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const InsightsScreen(),
                            ),
                          ),
                          child: const Text('Insights'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (values.isEmpty)
                      Text(
                        'No verified actions yet — your first one lands here.',
                        style: theme.textTheme.bodySmall,
                      )
                    else
                      MiniBars(
                        values: values,
                        labels: labels,
                        height: 82,
                        color: AppColors.mint,
                        highlightIndex: values.length - 1,
                        showGrid: true,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SectionTitle(
                'Community',
                action: 'Open',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CommunityScreen()),
                ),
              ),
              if (posts.isEmpty)
                const EmptyState(
                  icon: Icons.forum_outlined,
                  title: 'No community updates yet',
                  message:
                      'Share your first verified action with the neighbourhood.',
                )
              else
                for (final post in posts) ...[
                  _HomePost(post: post),
                  const SizedBox(height: 10),
                ],
              if (project != null) ...[
                const SizedBox(height: 18),
                SectionTitle(
                  'Restoration',
                  action: 'Support',
                  onAction: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProjectsScreen()),
                  ),
                ),
                AppCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProjectsScreen()),
                  ),
                  color: AppColors.primary,
                  border: AppColors.primary,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: AppColors.mint.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.forest_rounded,
                              color: AppColors.mint,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strOf(
                                    project['name'],
                                    'Community forest project',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${strOf(project['location'])} · satellite audited',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: AppColors.mint,
                            size: 14,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text(
                            '${fmtNum(numOf(project['survivalPct']), dp: 0)}% survival',
                            style: const TextStyle(
                              color: AppColors.mint,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${fmtVic(numOf(project['escrowVics']))} VIC escrow',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: (numOf(project['survivalPct']) / 100).clamp(
                            0.0,
                            1.0,
                          ),
                          minHeight: 7,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.mint,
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
      ),
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({
    required this.state,
    required this.onEarn,
    required this.onWallet,
  });

  final AppState state;
  final VoidCallback onEarn;
  final VoidCallback onWallet;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1B4B), AppColors.primaryDeep, Color(0xFF4338CA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'YOUR VERIFIED BALANCE',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 10.5,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TrustPill(state.trust, dark: true),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                fmtVic(state.balance),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 46,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.6,
                ),
              ),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 5),
                child: Text(
                  'VIC',
                  style: TextStyle(
                    color: AppColors.mint,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${fmtNum(numOf(asMap(state.summary['user'])['totalCo2eSaved']))} kg',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    'CO₂e avoided',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _HeroButton(
                  label: 'Earn VIC',
                  icon: Icons.add_circle_outline_rounded,
                  filled: true,
                  onTap: onEarn,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeroButton(
                  label: 'Wallet',
                  icon: Icons.account_balance_wallet_outlined,
                  filled: false,
                  onTap: onWallet,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: filled ? AppColors.mint : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: filled
                ? AppColors.mint
                : Colors.white.withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: filled ? AppColors.darkBg : Colors.white,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: filled ? AppColors.darkBg : Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickDark extends StatelessWidget {
  const _QuickDark({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 148,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.darkBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.darkLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.mint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                color: AppColors.mint,
                size: 22,
              ),
            ),
            const Spacer(),
            const Text(
              'Scan & Earn',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Recycle · refill · repair',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        radius: 22,
        child: Row(
          children: [
            IconBadge(icon, size: 34, color: color, background: background),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontSize: 12.5),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomePost extends StatelessWidget {
  const _HomePost({required this.post});

  final Map<String, dynamic> post;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final author = asMap(post['author']);
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => CommunityScreen(initialPost: post)),
      ),
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvatarCircle(
            strOf(author['name'], strOf(post['authorName'], 'Member')),
            size: 38,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strOf(
                          author['name'],
                          strOf(post['authorName'], 'Member'),
                        ),
                        style: theme.textTheme.labelLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      timeAgo(strOf(post['createdAt'])),
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  strOf(post['body']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TagChip(strOf(post['tag'], 'general')),
                    const Spacer(),
                    Icon(
                      Icons.favorite_rounded,
                      size: 14,
                      color: AppColors.red.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${intOf(post['likeCount'])}',
                      style: theme.textTheme.labelSmall,
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      Icons.mode_comment_outlined,
                      size: 14,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${intOf(post['commentCount'])}',
                      style: theme.textTheme.labelSmall,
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
