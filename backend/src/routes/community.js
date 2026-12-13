import { Router } from 'express';
import { db, save, nextId, findUserById, publicUser, audit } from '../db.js';
import { authRequired, optionalAuth } from '../auth.js';
import { str, rateLimit } from '../util.js';

const router = Router();

const TAGS = [
  'general',
  'commute',
  'refill',
  'repair',
  'recycle',
  'food',
  'energy',
  'hazard',
  'restoration',
  'market',
];

function decorate(post, viewer) {
  const author = findUserById(post.userId);
  const likes = Array.isArray(post.likes) ? post.likes : [];
  const comments = Array.isArray(post.comments) ? post.comments : [];
  return {
    ...post,
    likes,
    comments: comments.map((c) => {
      const cu = findUserById(c.userId);
      return { ...c, authorName: cu?.name || 'Member', authorTrust: cu?.trustScore ?? null };
    }),
    author: publicUser(author) || { id: post.userId, name: 'Member' },
    authorName: author?.name || 'Member',
    authorTrust: author?.trustScore ?? null,
    authorKyc: author?.kycStatus || 'unverified',
    likeCount: likes.length,
    commentCount: comments.length,
    likedByMe: Boolean(viewer && likes.includes(viewer.id)),
  };
}

router.get('/', optionalAuth, (req, res) => {
  const tag = str(req.query.tag, 30);
  const sort = str(req.query.sort, 20) || 'new';
  let items = [...db.community];
  if (tag && tag !== 'all') items = items.filter((p) => p.tag === tag);
  items = items.sort((a, b) => {
    if (sort === 'hot') {
      const score = (p) => (p.likes || []).length * 2 + (p.comments || []).length * 3;
      return score(b) - score(a);
    }
    return new Date(b.createdAt) - new Date(a.createdAt);
  });
  res.json({
    posts: items.slice(0, 100).map((p) => decorate(p, req.user)),
    tags: TAGS,
    myId: req.user?.id || null,
  });
});

router.get('/:id', optionalAuth, (req, res) => {
  const post = db.community.find((p) => p.id === req.params.id);
  if (!post) return res.status(404).json({ error: 'Post not found' });
  res.json({ post: decorate(post, req.user) });
});

router.post('/', authRequired, (req, res) => {
  const limiter = rateLimit(`community:${req.user.id}`, 8, 10 * 60 * 1000);
  if (!limiter.ok) return res.status(429).json({ error: 'Slow down — too many posts in a short time.' });

  const body = str(req.body?.body, 700);
  const tag = str(req.body?.tag, 30) || 'general';
  const image = typeof req.body?.image === 'string' && req.body.image.startsWith('data:image/')
    ? req.body.image
    : '';

  if (body.length < 8) return res.status(400).json({ error: 'Write at least a short update (8 characters)' });
  if (!TAGS.includes(tag)) return res.status(400).json({ error: 'Unknown community tag' });
  if (image.length > 4_000_000) return res.status(413).json({ error: 'Image too large' });

  const post = {
    id: nextId('post'),
    userId: req.user.id,
    body,
    tag,
    image,
    likes: [],
    comments: [],
    createdAt: new Date().toISOString(),
  };
  db.community.unshift(post);
  audit(req.user.id, 'community.post', `Posted in #${tag}`);
  save();
  res.status(201).json({ post: decorate(post, req.user) });
});

router.post('/:id/like', authRequired, (req, res) => {
  const post = db.community.find((p) => p.id === req.params.id);
  if (!post) return res.status(404).json({ error: 'Post not found' });
  post.likes = Array.isArray(post.likes) ? post.likes : [];
  const idx = post.likes.indexOf(req.user.id);
  if (idx === -1) post.likes.push(req.user.id);
  else post.likes.splice(idx, 1);
  save();
  res.json({ post: decorate(post, req.user) });
});

router.post('/:id/comments', authRequired, (req, res) => {
  const post = db.community.find((p) => p.id === req.params.id);
  if (!post) return res.status(404).json({ error: 'Post not found' });
  const body = str(req.body?.body, 400);
  if (body.length < 2) return res.status(400).json({ error: 'Comment is too short' });
  post.comments = Array.isArray(post.comments) ? post.comments : [];
  post.comments.push({
    id: nextId('cmt'),
    userId: req.user.id,
    body,
    createdAt: new Date().toISOString(),
  });
  audit(req.user.id, 'community.comment', `Commented on ${post.id}`);
  save();
  res.status(201).json({ post: decorate(post, req.user) });
});

router.delete('/:id', authRequired, (req, res) => {
  const idx = db.community.findIndex((p) => p.id === req.params.id);
  if (idx === -1) return res.status(404).json({ error: 'Post not found' });
  const post = db.community[idx];
  if (post.userId !== req.user.id && req.user.role !== 'admin') {
    return res.status(403).json({ error: 'Not allowed' });
  }
  db.community.splice(idx, 1);
  audit(req.user.id, 'community.delete', `Deleted post ${post.id}`);
  save();
  res.json({ ok: true });
});

export default router;
