import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/ui.dart';

class AdminUsers extends StatefulWidget {
  const AdminUsers({super.key});

  @override
  State<AdminUsers> createState() => _AdminUsersState();
}

class _AdminUsersState extends State<AdminUsers> {
  final _search = TextEditingController();
  String _status = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = context.read<AppState>();
      if (state.adminUsers.isEmpty) state.loadAdminUsers();
      if (state.signups.isEmpty) state.loadSignups();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final query = _search.text.trim().toLowerCase();
    final users = state.adminUsers.where((u) {
      final status = strOf(u['status'], 'active');
      final okStatus = _status == 'all' || status == _status;
      final text = '${strOf(u['name'])} ${strOf(u['email'])}'.toLowerCase();
      return okStatus && (query.isEmpty || text.contains(query));
    }).toList();

    final daily = asList(state.signups['daily']);
    final recent = daily.length > 14 ? daily.sublist(daily.length - 14) : daily;
    final totals = asMap(state.signups['totals']);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('Signups & accounts'),
        actions: [
          IconButton(
            onPressed: () {
              state.loadAdminUsers();
              state.loadSignups();
              state.loadAdminDashboard();
            },
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await state.loadAdminUsers();
          await state.loadSignups();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const IconBadge(Icons.person_add_alt_1_rounded, size: 38),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Signup velocity',
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              'Who joined, and where accounts are today',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Pill(
                        '+${intOf(totals['last7'])} / 7d',
                        dense: true,
                        color: AppColors.mintSoft,
                        textColor: AppColors.mintInk,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (recent.isNotEmpty)
                    MiniBars(
                      values: recent.map((d) => numOf(d['count'])).toList(),
                      labels: recent
                          .map(
                            (d) =>
                                DateTime.tryParse(
                                  strOf(d['day']),
                                )?.day.toString() ??
                                '',
                          )
                          .toList(),
                      height: 62,
                      color: AppColors.primary,
                      highlightIndex: recent.length - 1,
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _Mini(label: 'Total', value: '${intOf(totals['total'])}'),
                      _Mini(label: 'Today', value: '${intOf(totals['today'])}'),
                      _Mini(
                        label: 'KYC pending',
                        value: '${intOf(totals['kycPending'])}',
                      ),
                      _Mini(
                        label: 'Banned',
                        value: '${intOf(totals['banned'])}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search by name or email',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final s in const [
                    'all',
                    'active',
                    'suspended',
                    'banned',
                  ]) ...[
                    GestureDetector(
                      onTap: () => setState(() => _status = s),
                      child: Container(
                        margin: const EdgeInsets.only(right: 7),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _status == s
                              ? AppColors.primary
                              : theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _status == s
                                ? AppColors.primary
                                : theme.dividerColor,
                          ),
                        ),
                        child: Text(
                          '${s[0].toUpperCase()}${s.substring(1)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _status == s
                                ? Colors.white
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (users.isEmpty)
              const EmptyState(
                icon: Icons.people_outline_rounded,
                title: 'No accounts match',
                message: 'Adjust the filter or search term.',
              )
            else
              for (final user in users) ...[
                _UserCard(
                  user: user,
                  onTap: () => _userSheet(context, state, user),
                ),
                const SizedBox(height: 9),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _userSheet(
    BuildContext context,
    AppState state,
    Map<String, dynamic> user,
  ) async {
    final role = TextEditingController();
    final trust = TextEditingController(
      text: '${intOf(user['trustScore'], 50)}',
    );
    final reason = TextEditingController();
    var selectedRole = strOf(user['role'], 'user');
    var selectedKyc = strOf(user['kycStatus'], 'unverified');

    await showAppSheet(
      context,
      StatefulBuilder(
        builder: (ctx, setSheet) {
          final status = strOf(user['status'], 'active');
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AvatarCircle(strOf(user['name'], 'Member'), size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strOf(user['name'], 'Member'),
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        Text(
                          strOf(user['email']),
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Pill(
                    status,
                    dense: true,
                    color: status == 'active'
                        ? AppColors.mintSoft
                        : status == 'banned'
                        ? AppColors.redSoft
                        : AppColors.amberSoft,
                    textColor: status == 'active'
                        ? AppColors.mintInk
                        : status == 'banned'
                        ? AppColors.red
                        : const Color(0xFF95601F),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              KeyValueRow('Joined', shortDate(strOf(user['createdAt']))),
              KeyValueRow('Last login', timeAgo(strOf(user['lastLoginAt']))),
              KeyValueRow('Signup source', strOf(user['signupSource'], 'web')),
              KeyValueRow(
                'Actions',
                '${intOf(user['actionCount'])} (${intOf(user['verifiedCount'])} verified)',
              ),
              KeyValueRow(
                'Balance',
                '${fmtVic(numOf(user['vicsBalance']))} VIC',
              ),
              if (strOf(user['banReason']).isNotEmpty)
                KeyValueRow('Restriction reason', strOf(user['banReason'])),
              if (strOf(user['suspendedUntil']).isNotEmpty)
                KeyValueRow(
                  'Suspended until',
                  shortDate(strOf(user['suspendedUntil'])),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: selectedRole,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: const [
                        DropdownMenuItem(value: 'user', child: Text('Member')),
                        DropdownMenuItem(
                          value: 'merchant',
                          child: Text('Merchant'),
                        ),
                        DropdownMenuItem(value: 'ngo', child: Text('NGO')),
                        DropdownMenuItem(value: 'admin', child: Text('Admin')),
                      ],
                      onChanged: (v) =>
                          setSheet(() => selectedRole = v ?? selectedRole),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: trust,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Trust score',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selectedKyc,
                decoration: const InputDecoration(labelText: 'KYC status'),
                items: const [
                  DropdownMenuItem(
                    value: 'unverified',
                    child: Text('Unverified'),
                  ),
                  DropdownMenuItem(value: 'pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'approved', child: Text('Approved')),
                  DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                ],
                onChanged: (v) =>
                    setSheet(() => selectedKyc = v ?? selectedKyc),
              ),
              const SizedBox(height: 10),
              PrimaryButton(
                label: 'Save account changes',
                icon: Icons.save_outlined,
                loading: state.busy,
                onPressed: () async {
                  final ok = await state.updateAdminUser(strOf(user['id']), {
                    'role': selectedRole,
                    'kycStatus': selectedKyc,
                    'trustScore': int.tryParse(trust.text),
                  });
                  if (ctx.mounted && ok) {
                    Navigator.pop(ctx);
                    showSnack(context, 'Account updated');
                  }
                },
              ),
              const SizedBox(height: 18),
              Text(
                'Access controls',
                style: Theme.of(ctx).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: reason,
                decoration: const InputDecoration(
                  labelText: 'Reason (shown in audit log)',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Control(
                    label: 'Suspend 7d',
                    color: AppColors.amberSoft,
                    fg: const Color(0xFF95601F),
                    onTap: () => _apply(ctx, state, user, {
                      'status': 'suspended',
                      'suspendedDays': 7,
                      'reason': reason.text,
                    }),
                  ),
                  _Control(
                    label: 'Suspend 30d',
                    color: AppColors.amberSoft,
                    fg: const Color(0xFF95601F),
                    onTap: () => _apply(ctx, state, user, {
                      'status': 'suspended',
                      'suspendedDays': 30,
                      'reason': reason.text,
                    }),
                  ),
                  _Control(
                    label: 'Ban permanently',
                    color: AppColors.redSoft,
                    fg: AppColors.red,
                    onTap: () => _apply(ctx, state, user, {
                      'status': 'banned',
                      'reason': reason.text,
                    }),
                  ),
                  _Control(
                    label: 'Reactivate',
                    color: AppColors.mintSoft,
                    fg: AppColors.mintInk,
                    onTap: () => _apply(ctx, state, user, {'status': 'active'}),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Suspension is temporary and expires automatically. A ban is permanent until an admin reactivates the account.',
                style: Theme.of(ctx).textTheme.labelSmall,
              ),
            ],
          );
        },
      ),
    );
    role.dispose();
    trust.dispose();
    reason.dispose();
  }

  Future<void> _apply(
    BuildContext ctx,
    AppState state,
    Map<String, dynamic> user,
    Map<String, dynamic> body,
  ) async {
    final ok = await state.updateAdminUser(strOf(user['id']), body);
    if (!ok || !mounted) return;
    if (ctx.mounted) Navigator.pop(ctx);
    showSnack(context, 'Account updated');
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Theme.of(context).textTheme.titleMedium),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}

class _Control extends StatelessWidget {
  const _Control({
    required this.label,
    required this.color,
    required this.fg,
    required this.onTap,
  });

  final String label;
  final Color color;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: fg,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, required this.onTap});

  final Map<String, dynamic> user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = strOf(user['status'], 'active');
    final kyc = strOf(user['kycStatus'], 'unverified');
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          AvatarCircle(strOf(user['name'], 'Member'), size: 42),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strOf(user['name'], 'Member'),
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Pill(
                      strOf(user['role'], 'user'),
                      dense: true,
                      color: AppColors.mintSoft,
                      textColor: AppColors.mintInk,
                    ),
                    const SizedBox(width: 5),
                    if (status != 'active')
                      Pill(
                        status,
                        dense: true,
                        color: status == 'banned'
                            ? AppColors.redSoft
                            : AppColors.amberSoft,
                        textColor: status == 'banned'
                            ? AppColors.red
                            : const Color(0xFF95601F),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  strOf(user['email']),
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      kyc == 'approved'
                          ? Icons.verified_rounded
                          : Icons.badge_outlined,
                      size: 12,
                      color: kyc == 'approved'
                          ? AppColors.primary
                          : AppColors.muted,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'KYC $kyc',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9.5,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'trust ${intOf(user['trustScore'])}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9.5,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      shortDate(strOf(user['createdAt'])),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9.5,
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
