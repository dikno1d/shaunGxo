import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final _search = TextEditingController();
  String _category = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final categories = <String>{
      'All',
      for (final l in state.listings) strOf(l['category'], 'other'),
    }.toList();

    final query = _search.text.trim().toLowerCase();
    final items = state.listings.where((l) {
      final cat = _category == 'All' || strOf(l['category']) == _category;
      final text =
          '${strOf(l['title'])} ${strOf(l['description'])} ${strOf(l['sellerName'])}'
              .toLowerCase();
      return cat && (query.isEmpty || text.contains(query));
    }).toList();
    final featured = items.isNotEmpty ? items.first : null;
    final rest = items.length > 1 ? items.sublist(1) : <Map<String, dynamic>>[];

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
                    child: Text(
                      'Marketplace',
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                  Pill(
                    '${fmtVic(state.balance)} VIC',
                    icon: Icons.account_balance_wallet_outlined,
                    color: AppColors.mintSoft,
                    textColor: AppColors.mintInk,
                    dense: true,
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _createSheet(context, state),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search offers',
                  prefixIcon: const Icon(Icons.search_rounded),
                  fillColor: theme.colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: theme.dividerColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: theme.dividerColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final cat in categories) ...[
                      _CatChip(
                        label: cat == 'All'
                            ? 'All'
                            : cat[0].toUpperCase() + cat.substring(1),
                        selected: _category == cat,
                        onTap: () => setState(() => _category = cat),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (featured != null) ...[
                _FeaturedListing(
                  listing: featured,
                  onTap: () => _listingSheet(context, state, featured),
                ),
                const SizedBox(height: 14),
              ],
              if (rest.isEmpty && featured == null)
                const EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'No offers in this category',
                  message:
                      'Try another category or list a circular offer yourself.',
                )
              else
                for (final listing in rest) ...[
                  _ListingCard(
                    listing: listing,
                    onTap: () => _listingSheet(context, state, listing),
                  ),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 6),
              Text(
                'Purchases are settled by partner payout rails in production. VIC bonuses mint after verified handover.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _listingSheet(
    BuildContext context,
    AppState state,
    Map<String, dynamic> listing,
  ) async {
    final own = strOf(listing['sellerId']) == strOf(state.user['id']);
    final active = strOf(listing['status']) == 'active';
    await showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CategoryIcon(strOf(listing['category'], 'other'), size: 54),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strOf(listing['title']),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${strOf(listing['sellerName'], 'Member')} · trust ${intOf(listing['sellerTrust'])}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            strOf(listing['description']),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          KeyValueRow('Price', '${fmtVic(numOf(listing['priceLocal']))} local'),
          KeyValueRow(
            'VIC bonus',
            '${fmtVic(numOf(listing['vicsBonus']))} VIC',
          ),
          KeyValueRow(
            'Category',
            tagLabel(strOf(listing['category'], 'other')),
          ),
          KeyValueRow('Status', strOf(listing['status'], 'active')),
          const SizedBox(height: 18),
          PrimaryButton(
            label: own
                ? 'Your listing'
                : !active
                ? 'Not available'
                : ['shaun', 'biopulse'].contains(strOf(listing['source']))
                ? 'Claim offer · ${fmtVic(numOf(listing['priceLocal']))} local'
                : 'Buy · ${fmtVic(numOf(listing['priceLocal']))} local',
            icon: own ? Icons.sell_outlined : Icons.shopping_bag_outlined,
            onPressed: own || !active
                ? null
                : () async {
                    final ok = await state.buyListing(strOf(listing['id']));
                    if (context.mounted) {
                      Navigator.pop(context);
                      showSnack(
                        context,
                        ok
                            ? [
                                    'shaun',
                                    'biopulse',
                                  ].contains(strOf(listing['source']))
                                  ? 'Offer claimed. VIC bonus minted to the seller.'
                                  : 'Purchase confirmed. VIC bonus minted to the seller.'
                            : (state.error ?? 'Purchase failed'),
                      );
                    }
                  },
          ),
        ],
      ),
    );
  }

  Future<void> _createSheet(BuildContext context, AppState state) async {
    final title = TextEditingController();
    final description = TextEditingController();
    final price = TextEditingController(text: '500');
    final bonus = TextEditingController(text: '5');
    String category = 'refill';
    String? imageData;

    await showAppSheet(
      context,
      StatefulBuilder(
        builder: (ctx, setSheet) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'List a circular offer',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Merchants and members can list refills, repairs, transit top-ups, plants, or surplus food.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: description,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: price,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Price (local)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: bonus,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'VIC bonus'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(value: 'refill', child: Text('Refill')),
                  DropdownMenuItem(value: 'repair', child: Text('Repair')),
                  DropdownMenuItem(value: 'food', child: Text('Surplus food')),
                  DropdownMenuItem(value: 'plants', child: Text('Plants')),
                  DropdownMenuItem(value: 'transit', child: Text('Transit')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (v) => setSheet(() => category = v ?? category),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final picker = ImagePicker();
                  final file = await picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 1200,
                    imageQuality: 70,
                  );
                  if (file == null) return;
                  final bytes = await file.readAsBytes();
                  setSheet(
                    () => imageData =
                        'data:${file.mimeType ?? 'image/jpeg'};base64,${base64Encode(bytes)}',
                  );
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.mintSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.add_photo_alternate_outlined,
                        color: AppColors.mintInk,
                        size: 20,
                      ),
                      const SizedBox(width: 9),
                      Text(
                        imageData == null
                            ? 'Add a product photo (optional)'
                            : 'Photo attached',
                        style: const TextStyle(
                          color: AppColors.mintInk,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Publish offer',
                icon: Icons.storefront_rounded,
                loading: state.busy,
                onPressed: () async {
                  if (title.text.trim().length < 4 ||
                      description.text.trim().length < 10) {
                    showSnack(
                      ctx,
                      'Add a title and a fuller description',
                      error: true,
                    );
                    return;
                  }
                  final ok = await state.createListing({
                    'title': title.text.trim(),
                    'description': description.text.trim(),
                    'category': category,
                    'priceLocal': double.tryParse(price.text) ?? 0,
                    'vicsBonus': double.tryParse(bonus.text) ?? 0,
                    'image': imageData ?? '',
                  });
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    showSnack(
                      context,
                      ok
                          ? 'Offer published'
                          : (state.error ?? 'Could not publish'),
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
    title.dispose();
    description.dispose();
    price.dispose();
    bonus.dispose();
  }
}

class _CatChip extends StatelessWidget {
  const _CatChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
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
            fontSize: 12.5,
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

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon(this.category, {this.size = 46});

  final String category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = switch (category) {
      'refill' => (
        Icons.water_drop_outlined,
        AppColors.blueSoft,
        const Color(0xFF2E5FA8),
      ),
      'repair' => (
        Icons.build_outlined,
        AppColors.amberSoft,
        const Color(0xFF95601F),
      ),
      'food' => (
        Icons.bakery_dining_outlined,
        AppColors.mintSoft,
        AppColors.mintInk,
      ),
      'plants' => (Icons.spa_outlined, AppColors.mintSoft, AppColors.mintInk),
      'transit' => (
        Icons.directions_bus_outlined,
        AppColors.purpleSoft,
        const Color(0xFF5547B8),
      ),
      _ => (
        Icons.inventory_2_outlined,
        AppColors.purpleSoft,
        const Color(0xFF5547B8),
      ),
    };
    return IconBadge(icon, size: size, background: bg, color: fg);
  }
}

class _FeaturedListing extends StatelessWidget {
  const _FeaturedListing({required this.listing, required this.onTap});

  final Map<String, dynamic> listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final price = numOf(listing['priceLocal']);
    final bonus = numOf(listing['vicsBonus']);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.darkBg,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.darkLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.mint.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    switch (strOf(listing['category'])) {
                      'refill' => Icons.water_drop_outlined,
                      'repair' => Icons.build_outlined,
                      'food' => Icons.bakery_dining_outlined,
                      _ => Icons.storefront_outlined,
                    },
                    color: AppColors.mint,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FEATURED OFFER',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 9.5,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        strOf(listing['title'], 'Circular offer'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_outward_rounded,
                  color: AppColors.mint,
                  size: 17,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  '${fmtVic(price)} local',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12.5,
                  ),
                ),
                const Spacer(),
                Pill(
                  '+${fmtVic(bonus)} VIC',
                  color: AppColors.mint.withValues(alpha: 0.16),
                  textColor: AppColors.mint,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (bonus <= 0 ? 0.35 : (bonus / 20).clamp(0.08, 1.0)),
                minHeight: 7,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                valueColor: const AlwaysStoppedAnimation(AppColors.mint),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Circular bonus is credited to the seller wallet after verified handover.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 10.5,
              ),
            ),
          ],
        ),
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
    final active = strOf(listing['status']) == 'active';
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          _CategoryIcon(strOf(listing['category'], 'other')),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strOf(listing['title'], 'Offer'),
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!active)
                      Pill(
                        strOf(listing['status'], 'closed'),
                        dense: true,
                        color: AppColors.redSoft,
                        textColor: AppColors.red,
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  strOf(listing['sellerName'], 'Member'),
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Text(
                      '${fmtVic(numOf(listing['priceLocal']))} local',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 11.5,
                      ),
                    ),
                    const Spacer(),
                    Pill(
                      '+${fmtVic(numOf(listing['vicsBonus']))} VIC',
                      dense: true,
                      color: AppColors.mintSoft,
                      textColor: AppColors.mintInk,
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
