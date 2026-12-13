import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { db, save, findUserByEmail, publicUser, nextId, audit } from '../db.js';
import { signToken, authRequired, blockReason } from '../auth.js';
import { str, rateLimit, round } from '../util.js';
import { publicAIConfig } from '../config.js';
import { sponsorCapacity } from '../economics.js';

const router = Router();

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function recordLogin(user, source) {
  const at = new Date().toISOString();
  user.lastLoginAt = at;
  user.loginCount = Number(user.loginCount || 0) + 1;
  if (!Array.isArray(db.logins)) db.logins = [];
  db.logins.push({
    id: nextId('lgn'),
    userId: user.id,
    role: user.role,
    source: source || 'app',
    at,
  });
  if (db.logins.length > 3000) db.logins.splice(0, db.logins.length - 3000);
}

router.post('/register', (req, res) => {
  const limiter = rateLimit(`register:${req.ip}`, 10, 60 * 60 * 1000);
  if (!limiter.ok) return res.status(429).json({ error: 'Too many registrations from this IP. Try later.' });

  const name = str(req.body?.name, 80);
  const email = str(req.body?.email, 160).toLowerCase();
  const password = String(req.body?.password || '');
  const requestedRole = str(req.body?.role, 20) || 'user';
  const role = ['user', 'merchant', 'ngo'].includes(requestedRole) ? requestedRole : 'user';

  if (name.length < 2) return res.status(400).json({ error: 'Name must be at least 2 characters' });
  if (!EMAIL_RE.test(email)) return res.status(400).json({ error: 'Invalid email address' });
  if (password.length < 8) return res.status(400).json({ error: 'Password must be at least 8 characters' });
  if (findUserByEmail(email)) return res.status(409).json({ error: 'An account with this email already exists' });

  const user = {
    id: nextId('usr'),
    name,
    email,
    passwordHash: bcrypt.hashSync(password, 10),
    role,
    status: 'active',
    trustScore: 50,
    vicsBalance: 0,
    totalCo2eSaved: 0,
    totalVicsEarned: 0,
    phone: str(req.body?.phone, 30),
    kycStatus: 'unverified',
    signupSource: str(req.body?.source, 30) || 'app',
    suspendedUntil: null,
    banReason: '',
    lastLoginAt: new Date().toISOString(),
    loginCount: 0,
    createdAt: new Date().toISOString(),
  };
  db.users.push(user);
  recordLogin(user, user.signupSource);
  audit(user.id, 'user.register', `New ${role} account: ${email}`);
  save();
  res.status(201).json({ token: signToken(user), user: publicUser(user) });
});

router.post('/login', (req, res) => {
  const limiter = rateLimit(`login:${req.ip}:${str(req.body?.email, 160)}`, 12, 15 * 60 * 1000);
  if (!limiter.ok) return res.status(429).json({ error: 'Too many login attempts. Try again later.' });

  const email = str(req.body?.email, 160).toLowerCase();
  const password = String(req.body?.password || '');
  const scope = str(req.body?.scope, 20);
  const user = findUserByEmail(email);
  if (!user || !bcrypt.compareSync(password, user.passwordHash)) {
    return res.status(401).json({ error: 'Invalid email or password' });
  }
  if (scope === 'admin' && user.role !== 'admin') {
    return res.status(403).json({
      error: 'This portal is for BioPulse operators only. Member accounts sign in on the mobile app.',
    });
  }
  if (user.status === 'suspended' && user.suspendedUntil && new Date(user.suspendedUntil) <= new Date()) {
    user.status = 'active';
    user.suspendedUntil = null;
  }
  const blocked = blockReason(user);
  if (blocked) {
    const code = user.status === 'banned' ? 'ACCOUNT_BANNED' : 'ACCOUNT_SUSPENDED';
    return res.status(403).json({ error: blocked, code, suspendedUntil: user.suspendedUntil || null });
  }
  recordLogin(user, str(req.body?.source, 20) || 'web');
  save();
  res.json({ token: signToken(user), user: publicUser(user) });
});

router.get('/me', authRequired, (req, res) => {
  res.json({ user: req.publicUser });
});

router.post('/change-password', authRequired, (req, res) => {
  const current = String(req.body?.currentPassword || '');
  const next = String(req.body?.newPassword || '');
  if (!bcrypt.compareSync(current, req.user.passwordHash)) {
    return res.status(400).json({ error: 'Current password is incorrect' });
  }
  if (next.length < 8) return res.status(400).json({ error: 'New password must be at least 8 characters' });
  req.user.passwordHash = bcrypt.hashSync(next, 10);
  audit(req.user.id, 'user.password', 'Password changed');
  save();
  res.json({ ok: true });
});

router.get('/config', (_req, res) => {
  const { pathways, ...rest } = db.settings;
  res.json({
    platform: {
      name: rest.platformName,
      protocolFeePct: rest.protocolFeePct,
      merchantCommissionPct: rest.merchantCommissionPct,
      vicsPerKg: rest.vicsPerKg,
      survivalThresholdPct: rest.survivalThresholdPct,
      tranches: rest.tranches,
    },
    pathways,
    ai: publicAIConfig(),
    sponsors: sponsorCapacity(),
    stats: {
      users: db.users.length,
      actions: db.actions.length,
      projects: db.projects.length,
      listings: db.listings.filter((l) => l.status === 'active').length,
      co2eSaved: round(db.users.reduce((s, u) => s + Number(u.totalCo2eSaved || 0), 0), 1),
      vicsMinted: round(db.ledger.filter((l) => l.type === 'mint').reduce((s, l) => s + l.amountVics, 0), 1),
    },
  });
});

export default router;
