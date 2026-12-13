import { Router } from 'express';
import { db, save, audit } from '../db.js';
import { authRequired } from '../auth.js';
import { redeemVics, sponsorCapacity } from '../economics.js';
import { str, round, toNum, lastNDays } from '../util.js';

const router = Router();

router.get('/me/summary', authRequired, (req, res) => {
  const user = req.user;
  const mine = db.actions.filter((a) => a.userId === user.id);
  const verified = mine.filter((a) => a.status === 'verified');
  const pending = mine.filter((a) => a.status === 'pending');
  const byPathway = {};
  for (const a of verified) {
    byPathway[a.pathway] = round((byPathway[a.pathway] || 0) + Number(a.co2eKg || 0), 2);
  }
  const ranked = [...db.users]
    .filter((u) => u.role === 'user')
    .sort((a, b) => b.totalCo2eSaved - a.totalCo2eSaved);
  const rank = ranked.findIndex((u) => u.id === user.id) + 1;

  const days = lastNDays(14);
  const daily = days.map((day) => ({
    day,
    co2e: round(
      verified
        .filter((a) => String(a.createdAt).slice(0, 10) === day)
        .reduce((s, a) => s + Number(a.co2eKg || 0), 0),
      2
    ),
  }));

  res.json({
    user: {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      trustScore: user.trustScore,
      vicsBalance: round(user.vicsBalance, 2),
      totalCo2eSaved: round(user.totalCo2eSaved, 2),
      totalVicsEarned: round(user.totalVicsEarned, 2),
      createdAt: user.createdAt,
    },
    counts: {
      total: mine.length,
      verified: verified.length,
      pending: pending.length,
      rejected: mine.filter((a) => a.status === 'rejected').length,
    },
    byPathway,
    daily,
    rank: rank || null,
    sponsorCapacity: sponsorCapacity(),
    recent: mine
      .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
      .slice(0, 6)
      .map((a) => ({
        id: a.id,
        title: a.title,
        pathway: a.pathway,
        status: a.status,
        co2eKg: a.co2eKg,
        vics: a.vics,
        createdAt: a.createdAt,
      })),
  });
});

router.get('/me/ledger', authRequired, (req, res) => {
  const entries = db.ledger
    .filter((l) => l.userId === req.user.id)
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, 200);
  res.json({ ledger: entries, balance: round(req.user.vicsBalance, 2) });
});

router.post('/me/redeem', authRequired, (req, res) => {
  try {
    const amount = toNum(req.body?.amount, 0);
    const type = str(req.body?.type, 40) || 'cashback';
    const allowed = [
      'repair_discount',
      'refill_rebate',
      'transit_voucher',
      'utility_cashback',
      'wallet_cashback',
      'restoration',
    ];
    if (!allowed.includes(type)) return res.status(400).json({ error: 'Unknown redemption type' });
    const entry = redeemVics({
      user: req.user,
      amount,
      type,
      note: str(req.body?.note, 200) || `Redeemed for ${type.replace(/_/g, ' ')}`,
    });
    res.json({ entry, balance: req.user.vicsBalance });
  } catch (err) {
    if (err.code === 'INSUFFICIENT_BALANCE') return res.status(400).json({ error: err.message });
    res.status(400).json({ error: err.message });
  }
});

router.patch('/me', authRequired, (req, res) => {
  if (req.body?.name !== undefined) {
    const name = str(req.body.name, 80);
    if (name.length < 2) return res.status(400).json({ error: 'Name too short' });
    req.user.name = name;
  }
  if (req.body?.phone !== undefined) req.user.phone = str(req.body.phone, 30);
  audit(req.user.id, 'user.profile', 'Profile updated');
  save();
  res.json({ ok: true, user: { name: req.user.name, phone: req.user.phone } });
});

export default router;
