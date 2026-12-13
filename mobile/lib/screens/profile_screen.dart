import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';
import 'kyc_screen.dart';
import 'proof_screen.dart';
import 'trust_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notifications = true;
  String _language = 'English';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final kyc = state.kycStatus;
    final verified = state.actions
        .where((a) => strOf(a['status']) == 'verified')
        .toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Text('Profile', style: theme.textTheme.headlineLarge),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.darkBg,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.darkLine),
              ),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      initials(state.userName),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.userName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TrustPill(state.trust, dark: true),
                            Pill(
                              kyc == 'approved'
                                  ? 'KYC verified'
                                  : kyc == 'pending'
                                  ? 'KYC pending'
                                  : kyc == 'rejected'
                                  ? 'KYC rejected'
                                  : 'KYC not started',
                              dense: true,
                              icon: Icons.badge_outlined,
                              color: Colors.white.withValues(alpha: 0.1),
                              textColor: kyc == 'approved'
                                  ? AppColors.mint
                                  : Colors.white70,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Account',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingRow(
                    icon: Icons.verified_user_outlined,
                    iconBg: AppColors.mintSoft,
                    iconFg: AppColors.mintInk,
                    label: 'Trust score',
                    trailing: '${state.trust}',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TrustScreen()),
                    ),
                  ),
                  _divider(theme),
                  _SettingRow(
                    icon: Icons.receipt_long_outlined,
                    iconBg: AppColors.purpleSoft,
                    iconFg: const Color(0xFF5547B8),
                    label: 'Proof history',
                    trailing: '${verified.length}',
                    onTap: () => _proofHistory(context, state),
                  ),
                  _divider(theme),
                  _SettingRow(
                    icon: Icons.badge_outlined,
                    iconBg: AppColors.amberSoft,
                    iconFg: const Color(0xFF95601F),
                    label: 'KYC verification',
                    trailing: kyc == 'approved'
                        ? 'Verified'
                        : kyc == 'pending'
                        ? 'In review'
                        : 'Action needed',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const KycScreen()),
                    ),
                  ),
                  _divider(theme),
                  _SettingRow(
                    icon: Icons.account_balance_outlined,
                    iconBg: AppColors.blueSoft,
                    iconFg: const Color(0xFF2E5FA8),
                    label: 'Payout method',
                    trailing: 'Not linked',
                    onTap: () => showAppSheet(
                      context,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Payout method',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Payouts are released by partner rails after verified handover. Bank and wallet linking arrives in the production build.',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 16),
                          KeyValueRow('Status', 'Not linked'),
                          KeyValueRow(
                            'KYC required',
                            kyc == 'approved' ? 'Complete' : 'Pending',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Preferences',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Row(
                      children: [
                        const IconBadge(
                          Icons.dark_mode_outlined,
                          size: 38,
                          background: AppColors.blueSoft,
                          color: Color(0xFF2E5FA8),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'Appearance',
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        _ThemeSwitch(state: state),
                      ],
                    ),
                  ),
                  _divider(theme),
                  _SettingRow(
                    icon: Icons.translate_rounded,
                    iconBg: AppColors.purpleSoft,
                    iconFg: const Color(0xFF5547B8),
                    label: 'Language',
                    trailing: _language,
                    onTap: () => _languageSheet(context),
                  ),
                  _divider(theme),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                    child: Row(
                      children: [
                        const IconBadge(
                          Icons.notifications_none_rounded,
                          size: 38,
                          background: AppColors.amberSoft,
                          color: Color(0xFF95601F),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'Notifications',
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        Switch(
                          value: _notifications,
                          activeThumbColor: AppColors.darkBg,
                          activeTrackColor: AppColors.mint,
                          onChanged: (v) => setState(() => _notifications = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Support',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingRow(
                    icon: Icons.lock_outline_rounded,
                    iconBg: AppColors.mintSoft,
                    iconFg: AppColors.mintInk,
                    label: 'Privacy and data',
                    onTap: () => showAppSheet(
                      context,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Privacy and data',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Location is stored as coarse grid cells. Photos are hashed to block duplicates and are only shown to admins during review. You can export your ledger at any time from the website admin tooling.',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  _divider(theme),
                  _SettingRow(
                    icon: Icons.help_outline_rounded,
                    iconBg: AppColors.blueSoft,
                    iconFg: const Color(0xFF2E5FA8),
                    label: 'Help',
                    onTap: () => showAppSheet(
                      context,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Help', style: theme.textTheme.titleLarge),
                          const SizedBox(height: 10),
                          Text(
                            'Create a member account with any email to start logging verified actions. Organisation admins manage KYC, accounts, token flow, and products from the web control room at shaungxo.onrender.com.',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  _divider(theme),
                  _SettingRow(
                    icon: Icons.logout_rounded,
                    iconBg: AppColors.redSoft,
                    iconFg: AppColors.red,
                    label: 'Sign out',
                    danger: true,
                    onTap: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Sign out?'),
                          content: const Text(
                            'Your local session will be cleared on this device.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.red,
                              ),
                              child: const Text('Sign out'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) await state.logout();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Shaun · v1.0.1',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider(ThemeData theme) =>
      Divider(height: 1, indent: 62, color: theme.dividerColor);

  Future<void> _proofHistory(BuildContext context, AppState state) async {
    final actions = state.actions;
    await showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Proof history', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Append-only receipts for every action you submitted.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          if (actions.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No proofs yet',
            )
          else
            for (final action in actions)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: IconBadge(
                  Icons.eco_rounded,
                  size: 40,
                  background: strOf(action['status']) == 'verified'
                      ? AppColors.mintSoft
                      : AppColors.amberSoft,
                  color: strOf(action['status']) == 'verified'
                      ? AppColors.mintInk
                      : const Color(0xFF95601F),
                ),
                title: Text(
                  strOf(action['title'], 'Action'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${strOf(action['status'])} · ${shortDate(strOf(action['createdAt']))}',
                ),
                trailing: Text(
                  '${fmtVic(numOf(action['vics']))} VIC',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProofScreen(action: action),
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }

  Future<void> _languageSheet(BuildContext context) async {
    await showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Language', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          for (final lang in ['English', 'नेपाली'])
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(lang),
              trailing: _language == lang
                  ? const Icon(Icons.check_rounded, color: AppColors.primary)
                  : null,
              onTap: () {
                setState(() => _language = lang);
                Navigator.pop(context);
              },
            ),
          const SizedBox(height: 8),
          const Text(
            'More languages are formatted for the pilot. Interface copy is English by default.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ThemeSwitch extends StatelessWidget {
  const _ThemeSwitch({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final current = state.themeMode;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Theme.of(context).dividerColor.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in const [
            (ThemeMode.light, Icons.wb_sunny_outlined),
            (ThemeMode.dark, Icons.dark_mode_outlined),
            (ThemeMode.system, Icons.smartphone_outlined),
          ])
            GestureDetector(
              onTap: () => state.setThemeMode(item.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: current == item.$1
                      ? AppColors.ink
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  item.$2,
                  size: 16,
                  color: current == item.$1 ? Colors.white : AppColors.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.label,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String label;
  final String? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            IconBadge(icon, size: 38, background: iconBg, color: iconFg),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: danger ? AppColors.red : null,
                ),
              ),
            ),
            if (trailing != null) ...[
              Text(trailing!, style: theme.textTheme.bodySmall),
              const SizedBox(width: 6),
            ],
            if (!danger)
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.muted,
              ),
          ],
        ),
      ),
    );
  }
}
