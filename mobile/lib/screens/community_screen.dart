import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/data.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key, this.initialPost});

  final Map<String, dynamic>? initialPost;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  String _tag = 'all';
  String _sort = 'new';

  @override
  void initState() {
    super.initState();
    if (widget.initialPost != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openPost(widget.initialPost!);
      });
    }
  }

  Map<String, dynamic>? _postById(AppState state, String id) {
    for (final p in state.community) {
      if (strOf(p['id']) == id) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final posts = state.community
        .where((p) => _tag == 'all' || strOf(p['tag']) == _tag)
        .toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: const Text('Community'),
        actions: [
          IconButton(
            onPressed: () => _composeSheet(context, state),
            icon: const Icon(Icons.edit_square, size: 20),
            tooltip: 'New post',
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _composeSheet(context, state),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
      body: RefreshIndicator(
        onRefresh: () => state.loadCommunity(tag: _tag, sort: _sort),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 96),
          children: [
            Text(
              'Real actions, verified neighbours, shared climate impact.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FeedChip(
                          label: 'All',
                          selected: _tag == 'all',
                          onTap: () => setState(() => _tag = 'all'),
                        ),
                        const SizedBox(width: 7),
                        for (final tag in state.communityTags) ...[
                          _FeedChip(
                            label: tagLabel(tag),
                            selected: _tag == tag,
                            onTap: () => setState(() => _tag = tag),
                          ),
                          const SizedBox(width: 7),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () =>
                      setState(() => _sort = _sort == 'new' ? 'hot' : 'new'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _sort == 'new'
                              ? Icons.schedule_rounded
                              : Icons.local_fire_department_outlined,
                          size: 14,
                          color: _sort == 'new'
                              ? AppColors.muted
                              : AppColors.amber,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _sort == 'new' ? 'New' : 'Hot',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (posts.isEmpty)
              const EmptyState(
                icon: Icons.forum_outlined,
                title: 'No posts here yet',
                message:
                    'Start the conversation with your latest verified action.',
              )
            else
              for (final post in posts) ...[
                _PostCard(
                  post: post,
                  onTap: () => _openPost(post),
                  onLike: () => state.likePost(strOf(post['id'])),
                  onComment: () => _openPost(post),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _openPost(Map<String, dynamic> initial) async {
    final state = context.read<AppState>();
    final comment = TextEditingController();
    await showAppSheet(
      context,
      StatefulBuilder(
        builder: (ctx, setSheet) {
          final post = _postById(state, strOf(initial['id'])) ?? initial;
          final author = asMap(post['author']);
          final comments = asList(post['comments']);
          final own = strOf(post['userId']) == strOf(state.user['id']);
          final canDelete = own || state.isAdmin;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AvatarCircle(
                    strOf(author['name'], strOf(post['authorName'], 'Member')),
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strOf(
                            author['name'],
                            strOf(post['authorName'], 'Member'),
                          ),
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              timeAgo(strOf(post['createdAt'])),
                              style: Theme.of(ctx).textTheme.labelSmall,
                            ),
                            const SizedBox(width: 8),
                            if (strOf(post['authorKyc']) == 'approved')
                              const Pill(
                                'KYC verified',
                                dense: true,
                                color: AppColors.mintSoft,
                                textColor: AppColors.mintInk,
                                icon: Icons.verified_outlined,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (canDelete)
                    IconButton(
                      onPressed: () async {
                        final ok = await state.deletePost(strOf(post['id']));
                        if (ctx.mounted && ok) Navigator.pop(ctx);
                      },
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.red,
                        size: 20,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TagChip(strOf(post['tag'], 'general')),
              const SizedBox(height: 12),
              Text(
                strOf(post['body']),
                style: Theme.of(ctx).textTheme.bodyLarge,
              ),
              if (strOf(post['image']).startsWith('data:image')) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    base64Decode(strOf(post['image']).split(',').last),
                    fit: BoxFit.cover,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () async {
                      await state.likePost(strOf(post['id']));
                      setSheet(() {});
                    },
                    icon: Icon(
                      boolOf(post['likedByMe'])
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 18,
                      color: boolOf(post['likedByMe'])
                          ? AppColors.red
                          : AppColors.muted,
                    ),
                    label: Text('${intOf(post['likeCount'])}'),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.mode_comment_outlined,
                    size: 17,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${comments.length}',
                    style: Theme.of(ctx).textTheme.labelMedium,
                  ),
                  const Spacer(),
                  Text(
                    '${strOf(post['likeCount'])} appreciations',
                    style: Theme.of(ctx).textTheme.labelSmall,
                  ),
                ],
              ),
              Divider(color: Theme.of(ctx).dividerColor),
              const SizedBox(height: 4),
              Text('Comments', style: Theme.of(ctx).textTheme.titleSmall),
              const SizedBox(height: 10),
              if (comments.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'No comments yet. Add the first one.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                )
              else
                for (final c in comments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AvatarCircle(
                          strOf(c['authorName'], 'Member'),
                          size: 30,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      strOf(c['authorName'], 'Member'),
                                      style: Theme.of(
                                        ctx,
                                      ).textTheme.labelMedium,
                                    ),
                                  ),
                                  Text(
                                    timeAgo(strOf(c['createdAt'])),
                                    style: Theme.of(ctx).textTheme.labelSmall,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                strOf(c['body']),
                                style: Theme.of(ctx).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: comment,
                      decoration: const InputDecoration(
                        hintText: 'Add a supportive comment…',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () async {
                      final text = comment.text.trim();
                      if (text.length < 2) return;
                      comment.clear();
                      await state.commentPost(strOf(post['id']), text);
                      setSheet(() {});
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
    comment.dispose();
  }

  Future<void> _composeSheet(BuildContext context, AppState state) async {
    final body = TextEditingController();
    String tag = 'general';
    await showAppSheet(
      context,
      StatefulBuilder(
        builder: (ctx, setSheet) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Share with the community',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Tell neighbours what you did, what you learned, or what needs attention.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: body,
                maxLines: 5,
                maxLength: 700,
                decoration: const InputDecoration(
                  hintText: 'I cycled 4.2 km today instead of driving…',
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in state.communityTags)
                    TagChip(
                      t,
                      selected: tag == t,
                      onTap: () => setSheet(() => tag = t),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Post to community',
                icon: Icons.send_rounded,
                loading: state.busy,
                onPressed: () async {
                  if (body.text.trim().length < 8) {
                    showSnack(
                      ctx,
                      'Write a little more before posting',
                      error: true,
                    );
                    return;
                  }
                  final post = await state.createPost(body.text.trim(), tag);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    showSnack(
                      context,
                      post != null
                          ? 'Posted to #$tag'
                          : (state.error ?? 'Could not post'),
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
    body.dispose();
  }
}

class _FeedChip extends StatelessWidget {
  const _FeedChip({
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
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : Theme.of(context).dividerColor,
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

class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.post,
    required this.onTap,
    required this.onLike,
    required this.onComment,
  });

  final Map<String, dynamic> post;
  final VoidCallback onTap;
  final VoidCallback onLike;
  final VoidCallback onComment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final author = asMap(post['author']);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarCircle(
                strOf(author['name'], strOf(post['authorName'], 'Member')),
                size: 40,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            strOf(
                              author['name'],
                              strOf(post['authorName'], 'Member'),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        if (strOf(post['authorKyc']) == 'approved') ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      timeAgo(strOf(post['createdAt'])),
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              TagChip(strOf(post['tag'], 'general')),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            strOf(post['body']),
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
          ),
          if (strOf(post['image']).startsWith('data:image')) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                base64Decode(strOf(post['image']).split(',').last),
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                onTap: onLike,
                borderRadius: BorderRadius.circular(99),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        boolOf(post['likedByMe'])
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 18,
                        color: boolOf(post['likedByMe'])
                            ? AppColors.red
                            : AppColors.muted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${intOf(post['likeCount'])}',
                        style: theme.textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              InkWell(
                onTap: onComment,
                borderRadius: BorderRadius.circular(99),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.mode_comment_outlined,
                        size: 17,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${intOf(post['commentCount'])}',
                        style: theme.textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Text(
                strOf(author['kycStatus']) == 'approved'
                    ? 'Identity verified'
                    : 'Community member',
                style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
