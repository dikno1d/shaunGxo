import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/ui.dart';

class AdminProducts extends StatefulWidget {
  const AdminProducts({super.key});

  @override
  State<AdminProducts> createState() => _AdminProductsState();
}

class _AdminProductsState extends State<AdminProducts> {
  final _search = TextEditingController();
  String _status = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.read<AppState>().adminListings.isEmpty) {
        context.read<AppState>().loadAdminListings();
      }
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
    final items = state.adminListings.where((l) {
      final status = strOf(l['status'], 'active');
      final okStatus = _status == 'all' || status == _status;
      final text =
          '${strOf(l['title'])} ${strOf(l['category'])} ${strOf(asMap(l['seller'])['name'])}'
              .toLowerCase();
      return okStatus && (query.isEmpty || text.contains(query));
    }).toList();

    final active = state.adminListings
        .where((l) => l['status'] == 'active')
        .length;
    final sold = state.adminListings.where((l) => l['status'] == 'sold').length;
    final removed = state.adminListings
        .where((l) => strOf(l['status']).startsWith('removed'))
        .length;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('Product updates'),
        actions: [
          IconButton(
            onPressed: () {
              state.loadAdminListings();
              state.loadAdminDashboard();
            },
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.loadAdminListings(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            AppCard(
              child: Row(
                children: [
                  _Metric(
                    label: 'Listings',
                    value: '${state.adminListings.length}',
                  ),
                  _Metric(
                    label: 'Active',
                    value: '$active',
                    color: AppColors.mintInk,
                  ),
                  _Metric(
                    label: 'Sold',
                    value: '$sold',
                    color: const Color(0xFF2E5FA8),
                  ),
                  _Metric(
                    label: 'Removed',
                    value: '$removed',
                    color: AppColors.red,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search offers, categories, or sellers',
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
                    'sold',
                    'removed',
                    'removed_by_admin',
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
                          s.replaceAll('_', ' '),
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
            if (items.isEmpty)
              const EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'No offers match',
                message:
                    'Change the filter or search term to see other listings.',
              )
            else
              for (final listing in items) ...[
                _ListingCard(
                  listing: listing,
                  onTap: () => _editSheet(context, state, listing),
                ),
                const SizedBox(height: 9),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _editSheet(
    BuildContext context,
    AppState state,
    Map<String, dynamic> listing,
  ) async {
    final title = TextEditingController(text: strOf(listing['title']));
    final desc = TextEditingController(text: strOf(listing['description']));
    final price = TextEditingController(
      text: fmtVic(numOf(listing['priceLocal'])),
    );
    final bonus = TextEditingController(
      text: fmtVic(numOf(listing['vicsBonus'])),
    );
    final image = TextEditingController(text: strOf(listing['image']));
    var selectedStatus = strOf(listing['status'], 'active');
    var selectedCategory = strOf(listing['category'], 'general');

    final categories = {
      'general',
      'electronics',
      'appliance',
      'textile',
      'food',
      'furniture',
      'repair',
      ...state.adminListings.map((l) => strOf(l['category'], 'general')),
    }.toList();

    await showAppSheet(
      context,
      StatefulBuilder(
        builder: (ctx, setSheet) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const IconBadge(Icons.inventory_2_outlined, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strOf(listing['title'], 'Listing'),
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        Text(
                          'Sold by ${strOf(asMap(listing['seller'])['name'], 'member')}',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Pill(
                    selectedStatus,
                    dense: true,
                    color: _statusColor(selectedStatus),
                    textColor: _statusFg(selectedStatus),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: desc,
                maxLines: 3,
                minLines: 2,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: price,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Price (local)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: bonus,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'VIC bonus'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: categories.contains(selectedCategory)
                    ? selectedCategory
                    : categories.first,
                decoration: const InputDecoration(labelText: 'Category'),
                items: categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) =>
                    setSheet(() => selectedCategory = v ?? selectedCategory),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selectedStatus,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'active', child: Text('Active')),
                  DropdownMenuItem(value: 'sold', child: Text('Sold')),
                  DropdownMenuItem(
                    value: 'removed',
                    child: Text('Removed (seller)'),
                  ),
                  DropdownMenuItem(
                    value: 'removed_by_admin',
                    child: Text('Removed by admin'),
                  ),
                ],
                onChanged: (v) =>
                    setSheet(() => selectedStatus = v ?? selectedStatus),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: image,
                decoration: const InputDecoration(
                  labelText: 'Image URL (optional)',
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Save product updates',
                icon: Icons.save_outlined,
                loading: state.busy,
                onPressed: () async {
                  final ok = await state
                      .updateAdminListing(strOf(listing['id']), {
                        'title': title.text.trim(),
                        'description': desc.text.trim(),
                        'category': selectedCategory,
                        'priceLocal': numOf(price.text),
                        'vicsBonus': numOf(bonus.text),
                        'image': image.text.trim(),
                        'status': selectedStatus,
                      });
                  if (ctx.mounted && ok) {
                    Navigator.pop(ctx);
                    showSnack(context, 'Product updated');
                  }
                },
              ),
              const SizedBox(height: 10),
              GhostButton(
                label: 'Remove listing',
                icon: Icons.delete_outline_rounded,
                color: AppColors.red,
                onPressed: () async {
                  final ok = await state.deleteListing(strOf(listing['id']));
                  if (ctx.mounted && ok) {
                    Navigator.pop(ctx);
                    showSnack(context, 'Listing removed by admin');
                  }
                },
              ),
            ],
          );
        },
      ),
    );
    title.dispose();
    desc.dispose();
    price.dispose();
    bonus.dispose();
    image.dispose();
  }
}

Color _statusColor(String status) {
  if (status == 'active') return AppColors.mintSoft;
  if (status == 'sold') return AppColors.blueSoft;
  return AppColors.redSoft;
}

Color _statusFg(String status) {
  if (status == 'active') return AppColors.mintInk;
  if (status == 'sold') return const Color(0xFF2E5FA8);
  return AppColors.red;
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontSize: 20, color: color),
          ),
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

class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.listing, required this.onTap});

  final Map<String, dynamic> listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = strOf(listing['status'], 'active');
    final seller = asMap(listing['seller']);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBadge(
            Icons.sell_outlined,
            size: 42,
            background: _statusColor(status),
            color: _statusFg(status),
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
                        strOf(listing['title'], 'Listing'),
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Pill(
                      status.replaceAll('_', ' '),
                      dense: true,
                      color: _statusColor(status),
                      textColor: _statusFg(status),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${strOf(listing['category'], 'general')} · ${strOf(seller['name'], 'member')}',
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '${fmtVic(numOf(listing['priceLocal']))} local',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '+${fmtVic(numOf(listing['vicsBonus']))} VIC',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.mintInk,
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.edit_outlined,
                      size: 14,
                      color: AppColors.muted,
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
