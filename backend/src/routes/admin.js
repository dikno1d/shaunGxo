import { Router } from 'express';
import { db, save, nextId, findUserById, publicUser, audit } from '../db.js';
import { adminRequired } from '../auth.js';
import { mintVics, sponsorCapacity, trancheAmount } from '../economics.js';
import { deepseekInsights, hydrateRuntimeAIConfig, verifyAction } from '../ai.js';
import { config, publicAIConfig } from '../config.js';
import { str, toNum, round, clamp, lastNDays } from '../util.js';

const router = Router();
router.use(adminRequired);

const AI_PROVIDERS = ['gemini', 'nvidia', 'openrouter', 'zhipu', 'deepseek'];

function publicSettings() {
  const { aiKeys, ...rest } = db.settings;
  return {
    ...rest,
    aiKeyStatus: Object.fromEntries(AI_PROVIDERS.map((id) => [id, Boolean(config[`${id}Key`])])),
  };
}

function reverseActionMint(action, user) {
  const minted = db.ledger.filter(
    (l) => l.referenceType === 'action' && l.referenceId === action.id && l.type === 'mint'
  );
  if (!minted.length) return 0;
  const reversedVics = round(minted.reduce((s, l) => s + toNum(l.amountVics), 0), 2);
  if (user) {
    user.vicsBalance = round(Math.max(0, toNum(user.vicsBalance) - reversedVics), 2);
    user.totalVicsEarned = round(Math.max(0, toNum(user.totalVicsEarned) - reversedVics), 2);
    user.totalCo2eSaved = round(
      Math.max(0, toNum(user.totalCo2eSaved) - toNum(action.co2eKg)),
      2
    );
    let remaining = reversedVics;
    for (let i = db.sponsors.length - 1; i >= 0 && remaining > 0; i -= 1) {
      const sponsor = db.sponsors[i];
      const take = Math.min(toNum(sponsor.allocatedVics), remaining);
      sponsor.allocatedVics = round(toNum(sponsor.allocatedVics) - take, 2);
      remaining = round(remaining - take, 2);
    }
  }
  db.ledger = db.ledger.filter(
    (l) => !(l.referenceType === 'action' && l.referenceId === action.id)
  );
  return reversedVics;
}

function buildStats() {
  const users = db.users;
  const actions = db.actions;
  const verified = actions.filter((a) => a.status === 'verified');
  const todayKey = new Date().toISOString().slice(0, 10);
  const logins = Array.isArray(db.logins) ? db.logins : [];
  const weekAgo = Date.now() - 7 * 86400000;
  const loggedIn = (u) => Boolean(u.lastLoginAt);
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
      banned: users.filter((u) => u.status === 'banned').length,
      activeUsers: users.filter((u) => u.status === 'active').length,
      kycVerified: users.filter((u) => u.kycStatus === 'approved').length,
      kycPending: users.filter((u) => u.kycStatus === 'pending').length,
      newToday: users.filter((u) => String(u.createdAt).slice(0, 10) === new Date().toISOString().slice(0, 10)).length,
      new7d: users.filter((u) => new Date(u.createdAt).getTime() >= Date.now() - 7 * 86400000).length,
      loggedInTotal: users.filter(loggedIn).length,
      loggedInToday: users.filter((u) => String(u.lastLoginAt || '').slice(0, 10) === todayKey).length,
      loggedIn7d: users.filter((u) => loggedIn(u) && new Date(u.lastLoginAt).getTime() >= weekAgo).length,
    },
    logins: {
      events: logins.length,
      today: logins.filter((l) => String(l.at).slice(0, 10) === todayKey).length,
      last7d: logins.filter((l) => new Date(l.at).getTime() >= weekAgo).length,
      uniqueToday: new Set(logins.filter((l) => String(l.at).slice(0, 10) === todayKey).map((l) => l.userId)).size,
      unique7d: new Set(logins.filter((l) => new Date(l.at).getTime() >= weekAgo).map((l) => l.userId)).size,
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
      vicsCirculating: round(users.reduce((s, u) => s + toNum(u.vicsBalance), 0), 2),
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
    kyc: {
      total: db.kyc.length,
      pending: db.kyc.filter((k) => k.status === 'pending').length,
      approved: db.kyc.filter((k) => k.status === 'approved').length,
      rejected: db.kyc.filter((k) => k.status === 'rejected').length,
    },
    community: {
      posts: db.community.length,
      comments: db.community.reduce((s, p) => s + (p.comments || []).length, 0),
      likes: db.community.reduce((s, p) => s + (p.likes || []).length, 0),
    },
    payouts: {
      count: (db.payouts || []).length,
      vics: round((db.payouts || []).reduce((s, p) => s + toNum(p.vics), 0), 2),
      thisMonth: round(
        (db.payouts || [])
          .filter((p) => String(p.createdAt).slice(0, 7) === new Date().toISOString().slice(0, 7))
          .reduce((s, p) => s + toNum(p.vics), 0),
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
    if (!['active', 'suspended', 'banned'].includes(req.body.status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }
    if (user.id === req.user.id && req.body.status !== 'active') {
      return res.status(400).json({ error: 'You cannot restrict your own admin account' });
    }
    user.status = req.body.status;
    if (req.body.status === 'suspended') {
      const days = clamp(toNum(req.body?.suspendedDays, 7), 1, 365);
      user.suspendedUntil = new Date(Date.now() + days * 86400000).toISOString();
      user.banReason = str(req.body?.reason, 240) || `Suspended for ${days} day(s)`;
    } else if (req.body.status === 'banned') {
      user.suspendedUntil = null;
      user.banReason = str(req.body?.reason, 240) || 'Permanent ban by admin';
    } else {
      user.suspendedUntil = null;
      user.banReason = '';
    }
  }
  if (req.body?.kycStatus !== undefined) {
    if (!['unverified', 'pending', 'approved', 'rejected'].includes(req.body.kycStatus)) {
      return res.status(400).json({ error: 'Invalid KYC status' });
    }
    user.kycStatus = req.body.kycStatus;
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
  const user = findUserById(action.userId);
  const wasVerified = action.status === 'verified';
  const reversedVics = wasVerified ? reverseActionMint(action, user) : 0;
  action.status = 'rejected';
  action.reviewedBy = req.user.id;
  action.reviewedAt = new Date().toISOString();
  action.decisionReason =
    str(req.body?.note, 240) ||
    (wasVerified ? 'Verification revoked by admin.' : 'Rejected by admin after manual review.');
  if (user) user.trustScore = Math.max(0, toNum(user.trustScore) - 4);
  audit(
    req.user.id,
    wasVerified ? 'action.revoke' : 'action.reject',
    `${action.id} ${wasVerified ? 'verification revoked' : 'rejected'}${reversedVics ? `, reversed ${reversedVics} VIC` : ''}`
  );
  save();
  res.json({ action, reversedVics });
});

router.delete('/actions/:id', (req, res) => {
  const idx = db.actions.findIndex((a) => a.id === req.params.id);
  if (idx === -1) return res.status(404).json({ error: 'Action not found' });
  const action = db.actions[idx];
  const user = findUserById(action.userId);
  const reversedVics = reverseActionMint(action, user);
  db.actions.splice(idx, 1);
  audit(
    req.user.id,
    'action.delete',
    `Deleted action ${action.id} (${action.status})${reversedVics ? `, reversed ${reversedVics} VIC` : ''}`
  );
  save();
  res.json({ ok: true, deleted: action.id, reversedVics });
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

function updateListing(req, res) {
  const listing = db.listings.find((l) => l.id === req.params.id);
  if (!listing) return res.status(404).json({ error: 'Listing not found' });
  if (req.body?.title !== undefined) listing.title = str(req.body.title, 120) || listing.title;
  if (req.body?.description !== undefined) listing.description = str(req.body.description, 800);
  if (req.body?.category !== undefined) listing.category = str(req.body.category, 30) || listing.category;
  if (req.body?.priceLocal !== undefined)
    listing.priceLocal = clamp(toNum(req.body.priceLocal, listing.priceLocal), 0, 10_000_000);
  if (req.body?.vicsBonus !== undefined)
    listing.vicsBonus = clamp(toNum(req.body.vicsBonus, listing.vicsBonus), 0, 100);
  if (req.body?.image !== undefined && typeof req.body.image === 'string') listing.image = req.body.image;
  if (req.body?.status !== undefined) {
    if (!['active', 'sold', 'removed', 'removed_by_admin'].includes(req.body.status)) {
      return res.status(400).json({ error: 'Invalid listing status' });
    }
    listing.status = req.body.status;
  }
  audit(req.user.id, 'listing.update', `Updated listing ${listing.id}`);
  save();
  res.json({ listing: { ...listing, seller: publicUser(findUserById(listing.sellerId)) } });
}

router.get('/products', (_req, res) => {
  res.json({
    listings: db.listings.map((l) => ({ ...l, seller: publicUser(findUserById(l.sellerId)) })),
  });
});

router.post('/products', (req, res) => {
  const title = str(req.body?.title, 120);
  const description = str(req.body?.description, 800);
  const category = str(req.body?.category, 30) || 'shaun';
  const priceLocal = clamp(toNum(req.body?.priceLocal, 0), 0, 10_000_000);
  const vicsBonus = clamp(toNum(req.body?.vicsBonus, 0), 0, 100);
  if (title.length < 3) return res.status(400).json({ error: 'Product title is too short' });
  const image = typeof req.body?.image === 'string' && req.body.image.length < 400000 ? req.body.image : '';
  const listing = {
    id: nextId('lst'),
    sellerId: req.user.id,
    title,
    description,
    category,
    priceLocal: round(priceLocal, 2),
    vicsBonus: round(vicsBonus, 2),
    image,
    status: 'active',
    source: 'shaun',
    createdAt: new Date().toISOString(),
  };
  db.listings.unshift(listing);
  audit(req.user.id, 'product.create', `Added product ${title}`);
  save();
  res.status(201).json({ listing: { ...listing, seller: publicUser(req.user) } });
});

router.patch('/products/:id', updateListing);
router.patch('/listings/:id', updateListing);

router.get('/kyc', (req, res) => {
  const status = str(req.query.status, 20);
  let items = [...db.kyc];
  if (status) items = items.filter((k) => k.status === status);
  items = items
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .map((k) => ({ ...k, user: publicUser(findUserById(k.userId)) }));
  res.json({ kyc: items });
});

function kycDecision(req, res, decision) {
  const submission = db.kyc.find((k) => k.id === req.params.id);
  if (!submission) return res.status(404).json({ error: 'KYC submission not found' });
  const user = findUserById(submission.userId);
  if (!user) return res.status(404).json({ error: 'Submitter not found' });
  submission.status = decision;
  submission.note =
    str(req.body?.note, 300) ||
    (decision === 'approved'
      ? 'Manual KYC review passed.'
      : 'KYC rejected. Please resubmit clearer documents.');
  submission.reviewedBy = req.user.id;
  submission.reviewedAt = new Date().toISOString();
  user.kycStatus = decision;
  if (decision === 'approved') {
    user.trustScore = clamp(toNum(user.trustScore) + 8, 0, 100);
  } else {
    user.trustScore = clamp(toNum(user.trustScore) - 5, 0, 100);
  }
  audit(req.user.id, `kyc.${decision}`, `${submission.legalName} (${user.email}) ${decision}`);
  save();
  res.json({ kyc: submission, user: publicUser(user) });
}

router.post('/kyc/:id/approve', (req, res) => kycDecision(req, res, 'approved'));
router.post('/kyc/:id/reject', (req, res) => kycDecision(req, res, 'rejected'));

router.get('/signups', (req, res) => {
  const days = clamp(toNum(req.query.days, 30), 7, 90);
  const keys = lastNDays(days);
  const todayKey = new Date().toISOString().slice(0, 10);
  const weekAgo = Date.now() - 7 * 86400000;
  const logins = Array.isArray(db.logins) ? db.logins : [];
  const daily = keys.map((day) => ({
    day,
    count: db.users.filter((u) => String(u.createdAt).slice(0, 10) === day).length,
  }));
  const loginDaily = keys.map((day) => ({
    day,
    count: logins.filter((l) => String(l.at).slice(0, 10) === day).length,
  }));
  const sources = {};
  for (const u of db.users) {
    const src = u.signupSource || 'web';
    sources[src] = (sources[src] || 0) + 1;
  }
  const recent = [...db.users]
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, 40)
    .map((u) => {
      const mine = db.actions.filter((a) => a.userId === u.id);
      return {
        ...publicUser(u),
        actionCount: mine.length,
        verifiedCount: mine.filter((a) => a.status === 'verified').length,
      };
    });
  res.json({
    daily,
    loginDaily,
    sources,
    recent,
    totals: {
      total: db.users.length,
      today: daily[daily.length - 1]?.count || 0,
      last7: db.users.filter((u) => new Date(u.createdAt).getTime() >= Date.now() - 7 * 86400000).length,
      kycPending: db.users.filter((u) => u.kycStatus === 'pending').length,
      banned: db.users.filter((u) => u.status === 'banned').length,
      suspended: db.users.filter((u) => u.status === 'suspended').length,
      loggedInEver: db.users.filter((u) => Boolean(u.lastLoginAt)).length,
      loggedInToday: db.users.filter((u) => String(u.lastLoginAt || '').slice(0, 10) === todayKey).length,
      loggedIn7d: db.users.filter((u) => u.lastLoginAt && new Date(u.lastLoginAt).getTime() >= weekAgo).length,
      loginEventsToday: logins.filter((l) => String(l.at).slice(0, 10) === todayKey).length,
      loginEvents7d: logins.filter((l) => new Date(l.at).getTime() >= weekAgo).length,
    },
  });
});

router.get('/logins', (req, res) => {
  const days = clamp(toNum(req.query.days, 30), 7, 90);
  const logins = Array.isArray(db.logins) ? db.logins : [];
  const keys = lastNDays(days);
  const daily = keys.map((day) => ({
    day,
    count: logins.filter((l) => String(l.at).slice(0, 10) === day).length,
  }));
  const events = [...logins]
    .sort((a, b) => new Date(b.at) - new Date(a.at))
    .slice(0, 120)
    .map((l) => ({ ...l, user: publicUser(findUserById(l.userId)) }));
  res.json({ daily, events });
});

router.get('/payouts', (_req, res) => {
  const payouts = (db.payouts || [])
    .slice()
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .map((p) => ({ ...p, user: publicUser(findUserById(p.userId)) }));
  res.json({
    payouts,
    totals: {
      count: payouts.length,
      vics: round(payouts.reduce((s, p) => s + toNum(p.vics), 0), 2),
      thisMonth: round(
        payouts
          .filter((p) => String(p.createdAt).slice(0, 7) === new Date().toISOString().slice(0, 7))
          .reduce((s, p) => s + toNum(p.vics), 0),
        2
      ),
    },
  });
});

router.post('/payouts', (req, res) => {
  const user = findUserById(str(req.body?.userId, 40));
  if (!user) return res.status(404).json({ error: 'Member not found' });
  if (user.role === 'admin') return res.status(400).json({ error: 'Payouts go to members, not operators' });
  if (user.status !== 'active') {
    return res.status(400).json({ error: 'Member is restricted. Reactivate the account first.' });
  }
  const vics = round(toNum(req.body?.vics, 0), 2);
  if (!(vics > 0)) return res.status(400).json({ error: 'Payout amount must be positive' });
  const methods = ['instant_wallet', 'upi', 'bank', 'cash'];
  const method = methods.includes(str(req.body?.method, 30)) ? str(req.body?.method, 30) : 'instant_wallet';
  const note = str(req.body?.note, 240) || 'Operator payout';
  const payout = {
    id: nextId('pay'),
    userId: user.id,
    vics,
    method,
    note,
    status: 'paid',
    actorId: req.user.id,
    createdAt: new Date().toISOString(),
  };
  try {
    const entry = mintVics({
      user,
      vics,
      co2eKg: 0,
      referenceType: 'payout',
      referenceId: payout.id,
      note,
      actorId: req.user.id,
    });
    payout.ledgerId = entry.id;
    db.payouts.unshift(payout);
    audit(req.user.id, 'payout.issue', `${vics} VIC paid to ${user.email} (${method})`);
    save();
    res.status(201).json({ payout: { ...payout, user: publicUser(user) }, balance: user.vicsBalance });
  } catch (err) {
    res.status(400).json({ error: err.message, code: err.code });
  }
});

router.get('/token-flow', (req, res) => {
  const days = clamp(toNum(req.query.days, 30), 7, 90);
  const keys = lastNDays(days);
  const ledger = db.ledger;
  const sum = (items) => round(items.reduce((s, l) => s + Math.abs(toNum(l.amountVics)), 0), 2);
  const inRange = (l) => new Date(l.createdAt).getTime() >= Date.now() - days * 86400000;
  const byType = {};
  for (const l of ledger) {
    const key = l.type || 'other';
    byType[key] = byType[key] || { count: 0, vics: 0 };
    byType[key].count += 1;
    byType[key].vics = round(byType[key].vics + Math.abs(toNum(l.amountVics)), 2);
  }
  const redeemedByType = {};
  for (const l of ledger.filter((l) => l.type === 'redeem')) {
    const key = l.referenceId || l.referenceType || 'cashback';
    redeemedByType[key] = round((redeemedByType[key] || 0) + Math.abs(toNum(l.amountVics)), 2);
  }
  const daily = keys.map((day) => {
    const dayItems = ledger.filter((l) => String(l.createdAt).slice(0, 10) === day);
    return {
      day,
      minted: sum(dayItems.filter((l) => l.type === 'mint')),
      redeemed: sum(dayItems.filter((l) => l.type === 'redeem')),
      allocated: sum(dayItems.filter((l) => l.type === 'allocate')),
    };
  });
  const topEarners = [...db.users]
    .sort((a, b) => toNum(b.totalVicsEarned) - toNum(a.totalVicsEarned))
    .slice(0, 8)
    .map((u) => ({
      id: u.id,
      name: u.name,
      email: u.email,
      totalVicsEarned: round(u.totalVicsEarned, 2),
      vicsBalance: round(u.vicsBalance, 2),
    }));
  const spentByUser = {};
  for (const l of ledger.filter((l) => ['redeem', 'allocate'].includes(l.type))) {
    spentByUser[l.userId] = round((spentByUser[l.userId] || 0) + Math.abs(toNum(l.amountVics)), 2);
  }
  const topSpenders = Object.entries(spentByUser)
    .sort((a, b) => b[1] - a[1])
    .slice(0, 8)
    .map(([id, vics]) => {
      const u = findUserById(id);
      return { id, name: u?.name || 'Unknown', email: u?.email || '', spentVics: vics };
    });
  const projectsFunded = db.ledger
    .filter((l) => l.type === 'allocate')
    .reduce((acc, l) => {
      const key = l.referenceId || 'unassigned';
      acc[key] = round((acc[key] || 0) + Math.abs(toNum(l.amountVics)), 2);
      return acc;
    }, {});
  res.json({
    windowDays: days,
    totals: {
      minted: sum(ledger.filter((l) => l.type === 'mint')),
      redeemed: sum(ledger.filter((l) => l.type === 'redeem')),
      allocated: sum(ledger.filter((l) => l.type === 'allocate')),
      protocolFees: round(
        (sum(ledger.filter((l) => l.type === 'redeem')) * toNum(db.settings.protocolFeePct, 5)) / 100,
        2
      ),
      inWindow: sum(ledger.filter(inRange)),
      circulating: round(db.users.reduce((s, u) => s + toNum(u.vicsBalance), 0), 2),
    },
    byType,
    redeemedByType,
    daily,
    topEarners,
    topSpenders,
    projectsFunded,
    sponsors: sponsorCapacity(),
  });
});

router.get('/settings', (_req, res) => {
  res.json({ settings: publicSettings(), ai: publicAIConfig() });
});

router.post('/ai-keys', (req, res) => {
  const body = req.body || {};
  const keys = db.settings.aiKeys || (db.settings.aiKeys = {});
  const models = db.settings.aiModels || (db.settings.aiModels = {});
  const saved = [];
  for (const provider of AI_PROVIDERS) {
    const rawKey = body[`${provider}Key`];
    if (typeof rawKey === 'string' && rawKey.trim()) {
      const value = rawKey.trim().slice(0, 300);
      keys[provider] = value;
      config[`${provider}Key`] = value;
      saved.push(provider);
    }
    const rawModels = body[`${provider}Models`];
    const list = (Array.isArray(rawModels) ? rawModels : String(rawModels || '').split(','))
      .map((m) => String(m).trim())
      .filter(Boolean)
      .slice(0, 6);
    if (list.length) models[provider] = list;
  }
  hydrateRuntimeAIConfig();
  save();
  audit(
    req.user.id,
    'ai.connect',
    saved.length ? `AI keys updated: ${saved.join(', ')}` : 'AI model lists updated'
  );
  res.json({ ok: true, saved, ai: publicAIConfig(), aiKeyStatus: publicSettings().aiKeyStatus });
});

router.post('/verify-image', async (req, res) => {
  const pathway = Number(req.body?.pathway);
  if (!Number.isInteger(pathway) || pathway < 1 || pathway > 7) {
    return res.status(400).json({ error: 'Pathway must be between 1 and 7' });
  }
  const description = str(req.body?.description, 1200);
  if (description.length < 8) {
    return res.status(400).json({ error: 'Describe the claim (at least 8 characters)' });
  }
  const image =
    typeof req.body?.image === 'string' && req.body.image.startsWith('data:image/')
      ? req.body.image
      : '';
  if (image.length > 6_000_000) {
    return res.status(413).json({ error: 'Image too large' });
  }
  const metadata =
    req.body?.metadata && typeof req.body.metadata === 'object' ? req.body.metadata : {};
  try {
    const verdict = await verifyAction({ pathway, description, metadata, image });
    res.json({ verdict, scope: verdict.inScope === false ? 'out_of_scope' : 'in_scope' });
  } catch (err) {
    console.error('[admin] verify-image failed:', err);
    res.status(500).json({ error: 'AI verification failed' });
  }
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
  res.json({ settings: publicSettings() });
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
    settings: publicSettings(),
    users: db.users.map(publicUser),
    actions: db.actions,
    ledger: db.ledger,
    projects: db.projects,
    listings: db.listings,
    sponsors: db.sponsors,
  };
  res.setHeader('Content-Disposition', `attachment; filename="shaun-export-${Date.now()}.json"`);
  res.json(snapshot);
});

export default router;
