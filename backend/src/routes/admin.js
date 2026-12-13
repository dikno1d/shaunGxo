import { Router } from 'express';
import { db, save, nextId, findUserById, publicUser, audit } from '../db.js';
import { adminRequired } from '../auth.js';
import { mintVics, sponsorCapacity, trancheAmount } from '../economics.js';
import { deepseekInsights } from '../ai.js';
import { publicAIConfig } from '../config.js';
import { str, toNum, round, clamp, lastNDays } from '../util.js';

const router = Router();
router.use(adminRequired);

function buildStats() {
  const users = db.users;
  const actions = db.actions;
  const verified = actions.filter((a) => a.status === 'verified');
  const totalCo2e = round(
    verified.reduce((s, a) => s + toNum(a.co2eKg), 0),
    2
  );
  const days = lastNDays(30);
  const daily = days.map((day) => ({
    day,
    actions: verified.filter((a) => String(a.createdAt).slice(0, 10) === day).length,
    co2e: round(
      verified
        .filter((a) => String(a.createdAt).slice(0, 10) === day)
        .reduce((s, a) => s + toNum(a.co2eKg), 0),
      2
    ),
  }));
  const pathwayCounts = {};
  for (const a of verified) {
    const k = a.pathway;
    pathwayCounts[k] = (pathwayCounts[k] || 0) + 1;
  }
  return {
    users: {
      total: users.length,
      byRole: users.reduce((acc, u) => {
        acc[u.role] = (acc[u.role] || 0) + 1;
        return acc;
      }, {}),
      suspended: users.filter((u) => u.status === 'suspended').length,
      activeUsers: users.filter((u) => u.status === 'active').length,
    },
    actions: {
      total: actions.length,
      verified: verified.length,
      pending: actions.filter((a) => a.status === 'pending').length,
      rejected: actions.filter((a) => a.status === 'rejected').length,
      flagged: actions.filter((a) => (a.riskFlags || []).length > 0).length,
    },
    climate: {
      co2eVerified: totalCo2e,
      vicsMinted: round(
        db.ledger.filter((l) => l.type === 'mint').reduce((s, l) => s + toNum(l.amountVics), 0),
        2
      ),
      vicsRedeemed: round(
        db.ledger
          .filter((l) => ['redeem', 'allocate'].includes(l.type))
          .reduce((s, l) => s + Math.abs(toNum(l.amountVics)), 0),
        2
      ),
    },
    sponsors: sponsorCapacity(),
    projects: {
      total: db.projects.length,
      atRisk: db.projects.filter((p) => p.status === 'at-risk').length,
      escrowVics: round(db.projects.reduce((s, p) => s + toNum(p.escrowVics), 0), 2),
      releasedVics: round(db.projects.reduce((s, p) => s + toNum(p.releasedVics), 0), 2),
    },
    marketplace: {
      listings: db.listings.length,
      active: db.listings.filter((l) => l.status === 'active').length,
      sold: db.listings.filter((l) => l.status === 'sold').length,
      gmvLocal: round(
        db.listings.filter((l) => l.status === 'sold').reduce((s, l) => s + toNum(l.priceLocal), 0),
        2
      ),
    },
    daily,
    pathwayCounts,
    ai: publicAIConfig(),
    generatedAt: new Date().toISOString(),
  };
}

router.get('/stats', (_req, res) => {
  res.json({ stats: buildStats() });
});

router.get('/insights', async (_req, res) => {
  const stats = buildStats();
  const snapshot = {
    activeUsers: stats.users.activeUsers,
    totalUsers: stats.users.total,
    actionsVerified: stats.actions.verified,
    pendingActions: stats.actions.pending,
    rejectedActions: stats.actions.rejected,
    flaggedActions: stats.actions.flagged,
    co2eVerified: stats.climate.co2eVerified,
    vicsMinted: stats.climate.vicsMinted,
    sponsorAvailable: stats.sponsors.available,
    projectsAtRisk: stats.projects.atRisk,
    pathwayCounts: stats.pathwayCounts,
    marketplaceActive: stats.marketplace.active,
  };
  const insights = await deepseekInsights(snapshot);
  res.json({ insights, snapshot });
});

router.get('/users', (req, res) => {
  const search = str(req.query.search, 80).toLowerCase();
  const role = str(req.query.role, 20);
  const status = str(req.query.status, 20);
  let users = db.users.map(publicUser);
  if (role) users = users.filter((u) => u.role === role);
  if (status) users = users.filter((u) => u.status === status);
  if (search) {
    users = users.filter(
      (u) => u.name.toLowerCase().includes(search) || u.email.toLowerCase().includes(search)
    );
  }
  users = users
    .map((u) => {
      const mine = db.actions.filter((a) => a.userId === u.id);
      return {
        ...u,
        actionCount: mine.length,
        verifiedCount: mine.filter((a) => a.status === 'verified').length,
        pendingCount: mine.filter((a) => a.status === 'pending').length,
      };
    })
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));
  res.json({ users });
});

router.patch('/users/:id', (req, res) => {
  const user = findUserById(req.params.id);
  if (!user) return res.status(404).json({ error: 'User not found' });
  if (req.body?.role !== undefined) {
    if (!['user', 'merchant', 'ngo', 'admin'].includes(req.body.role)) {
      return res.status(400).json({ error: 'Invalid role' });
    }
    if (user.id === req.user.id && req.body.role !== 'admin') {
      return res.status(400).json({ error: 'You cannot remove your own admin role' });
    }
    user.role = req.body.role;
  }
  if (req.body?.status !== undefined) {
    if (!['active', 'suspended'].includes(req.body.status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }
    if (user.id === req.user.id && req.body.status === 'suspended') {
      return res.status(400).json({ error: 'You cannot suspend yourself' });
    }
    user.status = req.body.status;
  }
  if (req.body?.trustScore !== undefined) {
    user.trustScore = clamp(toNum(req.body.trustScore, user.trustScore), 0, 100);
  }
  if (req.body?.name !== undefined) user.name = str(req.body.name, 80);
  audit(req.user.id, 'admin.user.update', `Updated ${user.email}`);
  save();
  res.json({ user: publicUser(user) });
});

router.get('/actions', (req, res) => {
  const status = str(req.query.status, 20);
  const pathway = Number(req.query.pathway);
  let items = [...db.actions];
  if (status) items = items.filter((a) => a.status === status);
  if (Number.isInteger(pathway) && pathway > 0) items = items.filter((a) => a.pathway === pathway);
  items = items
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, 300)
    .map((a) => ({ ...a, user: publicUser(findUserById(a.userId)) }));
  res.json({ actions: items });
});

router.post('/actions/:id/approve', (req, res) => {
  const action = db.actions.find((a) => a.id === req.params.id);
  if (!action) return res.status(404).json({ error: 'Action not found' });
  if (action.status === 'verified') return res.status(400).json({ error: 'Action is already verified' });
  const user = findUserById(action.userId);
  if (!user) return res.status(404).json({ error: 'Action owner not found' });

  const vics = req.body?.vics !== undefined ? round(toNum(req.body.vics), 2) : action.vics;
  const co2eKg = req.body?.co2eKg !== undefined ? round(toNum(req.body.co2eKg), 2) : action.co2eKg;
  if (vics <= 0) return res.status(400).json({ error: 'VIC amount must be positive' });

  try {
    const entry = mintVics({
      user,
      vics,
      co2eKg,
      referenceType: 'action',
      referenceId: action.id,
      note: action.title,
      actorId: req.user.id,
    });
    action.status = 'verified';
    action.vics = vics;
    action.co2eKg = co2eKg;
    action.reviewedBy = req.user.id;
    action.reviewedAt = new Date().toISOString();
    action.decisionReason = str(req.body?.note, 240) || 'Approved by admin after manual review.';
    action.ledgerId = entry.id;
    user.trustScore = Math.min(100, toNum(user.trustScore) + 2);
    audit(req.user.id, 'action.approve', `${action.id} approved (${vics} VIC)`);
    save();
    res.json({ action, ledger: entry, balance: user.vicsBalance });
  } catch (err) {
    res.status(400).json({ error: err.message, code: err.code });
  }
});

router.post('/actions/:id/reject', (req, res) => {
  const action = db.actions.find((a) => a.id === req.params.id);
  if (!action) return res.status(404).json({ error: 'Action not found' });
  if (action.status === 'verified') return res.status(400).json({ error: 'Cannot reject a verified action' });
  action.status = 'rejected';
  action.reviewedBy = req.user.id;
  action.reviewedAt = new Date().toISOString();
  action.decisionReason = str(req.body?.note, 240) || 'Rejected by admin after manual review.';
  const user = findUserById(action.userId);
  if (user) user.trustScore = Math.max(0, toNum(user.trustScore) - 4);
  audit(req.user.id, 'action.reject', `${action.id} rejected`);
  save();
  res.json({ action });
});

router.get('/ledger', (req, res) => {
  const type = str(req.query.type, 20);
  let entries = [...db.ledger];
  if (type) entries = entries.filter((l) => l.type === type);
  entries = entries
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, 500)
    .map((l) => ({ ...l, user: publicUser(findUserById(l.userId)) }));
  res.json({ ledger: entries });
});

router.get('/projects', (_req, res) => {
  res.json({
    projects: db.projects.map((p) => ({
      ...p,
      trancheAmounts: (p.tranches || []).map((t) => trancheAmount(p, t.pct)),
      remainingVics: round(toNum(p.escrowVics) - toNum(p.releasedVics), 2),
    })),
  });
});

router.post('/projects', (req, res) => {
  const name = str(req.body?.name, 140);
  if (name.length < 4) return res.status(400).json({ error: 'Project name is too short' });
  const lat = clamp(toNum(req.body?.lat, 0), -90, 90);
  const lng = clamp(toNum(req.body?.lng, 0), -180, 180);
  if (lat === 0 && lng === 0) return res.status(400).json({ error: 'Provide valid coordinates' });
  const baselineNdvi = clamp(toNum(req.body?.baselineNdvi, 0.3), 0, 1);
  const project = {
    id: nextId('prj'),
    name,
    ngoId: str(req.body?.ngoId, 40) || null,
    ngoName: str(req.body?.ngoName, 140) || 'Unassigned NGO',
    location: str(req.body?.location, 160),
    lat,
    lng,
    areaHa: clamp(toNum(req.body?.areaHa, 1), 0.1, 100000),
    nativeSpecies: str(req.body?.nativeSpecies, 300),
    baselineNdvi,
    controlNdvi: baselineNdvi,
    currentNdvi: baselineNdvi,
    survivalPct: 0,
    status: 'active',
    escrowVics: 0,
    releasedVics: 0,
    tranches: (db.settings.tranches || [30, 30, 40]).map((pct) => ({
      pct,
      released: false,
      releasedAt: null,
    })),
    history: [{ at: new Date().toISOString(), ndvi: baselineNdvi, note: 'Baseline registered' }],
    createdAt: new Date().toISOString(),
  };
  db.projects.push(project);
  audit(req.user.id, 'project.create', `Created project ${name}`);
  save();
  res.status(201).json({ project });
});

router.patch('/projects/:id', (req, res) => {
  const project = db.projects.find((p) => p.id === req.params.id);
  if (!project) return res.status(404).json({ error: 'Project not found' });
  for (const [key, max] of [
    ['name', 140],
    ['ngoName', 140],
    ['location', 160],
    ['nativeSpecies', 300],
  ]) {
    if (req.body?.[key] !== undefined) project[key] = str(req.body[key], max);
  }
  if (req.body?.lat !== undefined) project.lat = clamp(toNum(req.body.lat, project.lat), -90, 90);
  if (req.body?.lng !== undefined) project.lng = clamp(toNum(req.body.lng, project.lng), -180, 180);
  if (req.body?.areaHa !== undefined)
    project.areaHa = clamp(toNum(req.body.areaHa, project.areaHa), 0.1, 100000);
  if (req.body?.baselineNdvi !== undefined)
    project.baselineNdvi = clamp(toNum(req.body.baselineNdvi, project.baselineNdvi), 0, 1);
  if (req.body?.status !== undefined && ['active', 'at-risk', 'thriving', 'closed'].includes(req.body.status)) {
    project.status = req.body.status;
  }
  audit(req.user.id, 'project.update', `Updated project ${project.id}`);
  save();
  res.json({ project });
});

router.delete('/projects/:id', (req, res) => {
  const idx = db.projects.findIndex((p) => p.id === req.params.id);
  if (idx === -1) return res.status(404).json({ error: 'Project not found' });
  const [removed] = db.projects.splice(idx, 1);
  audit(req.user.id, 'project.delete', `Deleted project ${removed.name}`);
  save();
  res.json({ ok: true });
});

router.get('/sponsors', (_req, res) => {
  res.json({ sponsors: db.sponsors, capacity: sponsorCapacity() });
});

router.post('/sponsors', (req, res) => {
  const name = str(req.body?.name, 140);
  const committedVics = clamp(toNum(req.body?.committedVics, 0), 0, 1_000_000_000);
  if (name.length < 3) return res.status(400).json({ error: 'Sponsor name is too short' });
  if (committedVics <= 0) return res.status(400).json({ error: 'Commitment must be positive' });
  const sponsor = {
    id: nextId('spn'),
    name,
    type: str(req.body?.type, 60) || 'Corporate Scope-3',
    committedVics,
    allocatedVics: 0,
    contact: str(req.body?.contact, 160),
    createdAt: new Date().toISOString(),
  };
  db.sponsors.push(sponsor);
  audit(req.user.id, 'sponsor.create', `Added sponsor ${name} (${committedVics} VIC)`);
  save();
  res.status(201).json({ sponsor, capacity: sponsorCapacity() });
});

router.patch('/sponsors/:id', (req, res) => {
  const sponsor = db.sponsors.find((s) => s.id === req.params.id);
  if (!sponsor) return res.status(404).json({ error: 'Sponsor not found' });
  if (req.body?.committedVics !== undefined) {
    const next = clamp(toNum(req.body.committedVics, sponsor.committedVics), 0, 1_000_000_000);
    if (next < toNum(sponsor.allocatedVics)) {
      return res.status(400).json({ error: 'Commitment cannot be lower than already allocated VICs' });
    }
    sponsor.committedVics = next;
  }
  if (req.body?.name !== undefined) sponsor.name = str(req.body.name, 140);
  audit(req.user.id, 'sponsor.update', `Updated sponsor ${sponsor.id}`);
  save();
  res.json({ sponsor, capacity: sponsorCapacity() });
});

router.get('/listings', (_req, res) => {
  res.json({
    listings: db.listings.map((l) => ({ ...l, seller: publicUser(findUserById(l.sellerId)) })),
  });
});

router.get('/settings', (_req, res) => {
  res.json({ settings: db.settings });
});

router.put('/settings', (req, res) => {
  const s = db.settings;
  const body = req.body || {};
  if (body.protocolFeePct !== undefined)
    s.protocolFeePct = clamp(toNum(body.protocolFeePct, s.protocolFeePct), 0, 50);
  if (body.merchantCommissionPct !== undefined)
    s.merchantCommissionPct = clamp(toNum(body.merchantCommissionPct, s.merchantCommissionPct), 0, 25);
  if (body.survivalThresholdPct !== undefined)
    s.survivalThresholdPct = clamp(toNum(body.survivalThresholdPct, s.survivalThresholdPct), 1, 100);
  if (body.autoRelease !== undefined) s.autoRelease = Boolean(body.autoRelease);
  if (body.aiEnabled !== undefined) s.aiEnabled = Boolean(body.aiEnabled);
  if (body.aiConfidenceThreshold !== undefined)
    s.aiConfidenceThreshold = clamp(toNum(body.aiConfidenceThreshold, s.aiConfidenceThreshold), 0, 1);
  if (body.emissionFactors && typeof body.emissionFactors === 'object') {
    const ef = body.emissionFactors;
    if (ef.gridKgPerKwh !== undefined) s.emissionFactors.gridKgPerKwh = clamp(toNum(ef.gridKgPerKwh, 0.71), 0, 5);
    if (ef.carKgPerKm !== undefined) s.emissionFactors.carKgPerKm = clamp(toNum(ef.carKgPerKm, 0.17), 0, 5);
    if (ef.foodWasteKgPerKg !== undefined)
      s.emissionFactors.foodWasteKgPerKg = clamp(toNum(ef.foodWasteKgPerKg, 2.5), 0, 50);
    if (ef.materials && typeof ef.materials === 'object') {
      for (const [key, val] of Object.entries(ef.materials)) {
        if (typeof val === 'number' && Number.isFinite(val)) {
          s.emissionFactors.materials[key] = clamp(val, 0, 500);
        }
      }
    }
  }
  audit(req.user.id, 'settings.update', 'Platform settings updated');
  save();
  res.json({ settings: s });
});

router.get('/audit', (_req, res) => {
  res.json({
    audit: db.audit.slice(0, 200).map((a) => ({
      ...a,
      actor: a.actorId === 'system' ? { name: 'System' } : publicUser(findUserById(a.actorId)),
    })),
  });
});

router.get('/export', (_req, res) => {
  const snapshot = {
    exportedAt: new Date().toISOString(),
    settings: db.settings,
    users: db.users.map(publicUser),
    actions: db.actions,
    ledger: db.ledger,
    projects: db.projects,
    listings: db.listings,
    sponsors: db.sponsors,
  };
  res.setHeader('Content-Disposition', `attachment; filename="biopulse-export-${Date.now()}.json"`);
  res.json(snapshot);
});

export default router;
