import { Router } from 'express';
import { db, save, nextId, findUserById, audit, publicUser } from '../db.js';
import { authRequired } from '../auth.js';
import { computeImpact, mintVics } from '../economics.js';
import { verifyAction } from '../ai.js';
import { str, toNum, round, imageHash, rateLimit, dayKey, clamp } from '../util.js';

const router = Router();

const SEVERE_FLAGS = new Set([
  'possible_recycled_image',
  'recycled_image',
  'mismatch',
  'implausible_values',
  'image_unverified',
  'screen_moire',
]);

function buildMetadata(pathway, body) {
  const m = body?.metadata || {};
  const out = {};
  switch (pathway) {
    case 1:
      out.category = str(m.category || body.category, 40) || 'default';
      out.quantity = clamp(toNum(m.quantity, 1), 1, 3);
      out.repairShop = str(m.repairShop, 100);
      break;
    case 2:
      out.containers = clamp(toNum(m.containers, 1), 1, 5);
      out.merchantCode = str(m.merchantCode, 60);
      break;
    case 3:
      out.distanceKm = clamp(toNum(m.distanceKm ?? body.distanceKm, 0), 0, 80);
      out.mode = str(m.mode || body.mode, 20).toLowerCase() || 'cycle';
      out.rideSource = str(m.rideSource, 20).toLowerCase();
      out.modeDetected = str(m.modeDetected, 20).toLowerCase();
      out.avgSpeedKmh = clamp(toNum(m.avgSpeedKmh, 0), 0, 120);
      out.maxSpeedKmh = clamp(toNum(m.maxSpeedKmh, 0), 0, 160);
      out.durationSec = clamp(toNum(m.durationSec, 0), 0, 8 * 3600);
      out.routePoints = clamp(toNum(m.routePoints, 0), 0, 5000);
      if (m.weather && typeof m.weather === 'object') {
        out.weather = {
          tempC: clamp(toNum(m.weather.tempC, 0), -30, 60),
          rainfallMm: clamp(toNum(m.weather.rainfallMm, 0), 0, 5000),
          source: str(m.weather.source, 30),
        };
      }
      break;
    case 4:
      out.billDeltaKwh = clamp(toNum(m.billDeltaKwh ?? body.billDeltaKwh, 0), 0, 500);
      out.utility = str(m.utility || body.utility, 40);
      break;
    case 5:
      out.hazardType = str(m.hazardType || body.hazardType, 40) || 'other';
      out.severity = str(m.severity || body.severity, 20).toLowerCase() || 'medium';
      break;
    case 6:
      out.foodKg = clamp(toNum(m.foodKg ?? body.foodKg, 0), 0, 500);
      out.recipient = str(m.recipient, 100);
      break;
    case 7:
      out.weightKg = clamp(toNum(m.weightKg ?? body.weightKg, 0), 0, 200);
      out.material = str(m.material || body.material, 30).toLowerCase() || 'plastic';
      out.center = str(m.center, 100);
      break;
    default:
      break;
  }
  return out;
}

function validatePathway(pathway, metadata) {
  if (pathway === 3 && metadata.distanceKm <= 0) return 'Distance in km is required for commute claims';
  if (pathway === 4 && metadata.billDeltaKwh <= 0) return 'Verified kWh reduction is required';
  if (pathway === 6 && metadata.foodKg <= 0) return 'Food weight in kg is required';
  if (pathway === 7 && metadata.weightKg <= 0) return 'Material weight in kg is required';
  return null;
}

router.get('/', authRequired, (req, res) => {
  const isAdmin = req.user.role === 'admin';
  const status = str(req.query.status, 20);
  let items = isAdmin ? [...db.actions] : db.actions.filter((a) => a.userId === req.user.id);
  if (status) items = items.filter((a) => a.status === status);
  items = items
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, 200)
    .map((a) => ({ ...a, user: isAdmin ? publicUser(findUserById(a.userId)) : undefined }));
  res.json({ actions: items });
});

router.get('/mine', authRequired, (req, res) => {
  const items = db.actions
    .filter((a) => a.userId === req.user.id)
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, 100);
  res.json({ actions: items });
});

router.get('/leaderboard', (_req, res) => {
  const rows = [...db.users]
    .filter((u) => u.role === 'user')
    .sort((a, b) => b.totalCo2eSaved - a.totalCo2eSaved)
    .slice(0, 10)
    .map((u, i) => ({
      rank: i + 1,
      name: u.name,
      co2eSaved: round(u.totalCo2eSaved, 1),
      vicsEarned: round(u.totalVicsEarned, 1),
      trustScore: u.trustScore,
    }));
  res.json({ leaderboard: rows });
});

router.post('/', authRequired, async (req, res) => {
  try {
    const pathway = Number(req.body?.pathway);
    if (!Number.isInteger(pathway) || pathway < 1 || pathway > 7) {
      return res.status(400).json({ error: 'Pathway must be between 1 and 7' });
    }

    const image = typeof req.body?.image === 'string' && req.body.image.startsWith('data:image/')
      ? req.body.image
      : '';
    if (image.length > 6_000_000) {
      return res.status(413).json({ error: 'Image too large. Please retry with a smaller photo.' });
    }

    const description = str(req.body?.description, 1200);
    if (description.length < 8) {
      return res.status(400).json({ error: 'Please describe the action (at least 8 characters)' });
    }

    const metadata = buildMetadata(pathway, req.body);
    const metaError = validatePathway(pathway, metadata);
    if (metaError) return res.status(400).json({ error: metaError });

    const key = dayKey();
    const todayCount = db.actions.filter(
      (a) => a.userId === req.user.id && String(a.createdAt).slice(0, 10) === key
    ).length;
    if (todayCount >= 30) {
      return res.status(429).json({ error: 'Daily verification limit reached (30 actions).' });
    }
    const burst = rateLimit(`action:${req.user.id}`, 6, 60 * 1000);
    if (!burst.ok) return res.status(429).json({ error: 'Slow down — too many submissions per minute.' });

    const hash = image ? imageHash(image) : null;
    if (hash) {
      const duplicate = db.actions.find((a) => a.imageHash === hash && a.status !== 'rejected');
      if (duplicate) {
        return res.status(409).json({
          error: 'This exact image has already been submitted. Perceptual duplicate detection blocked it.',
          code: 'DUPLICATE_IMAGE',
        });
      }
    }

    const impact = computeImpact({ pathway, metadata, description, settings: db.settings });
    const verification = await verifyAction({
      pathway,
      description,
      metadata,
      image,
      user: req.publicUser,
    });

    const riskFlags = [...new Set([...(verification.riskFlags || [])])];
    if (hash && db.actions.some((a) => a.imageHash === hash)) riskFlags.push('duplicate_history');
    const severe = riskFlags.some((f) => SEVERE_FLAGS.has(f));
    if (!impact.vics || impact.vics <= 0) riskFlags.push('zero_impact');

    const threshold = Number(db.settings.aiConfidenceThreshold ?? 0.6);
    const outOfScope = riskFlags.includes('out_of_scope_topic');
    const rideModeMismatch =
      pathway === 3 &&
      metadata.rideSource === 'gps' &&
      ((metadata.modeDetected && metadata.modeDetected !== 'cycling') ||
        metadata.avgSpeedKmh > 45);
    if (rideModeMismatch && !riskFlags.includes('ride_mode_mismatch')) {
      riskFlags.push('ride_mode_mismatch');
    }
    let status = 'pending';
    let decisionReason = '';
    if (outOfScope) {
      status = 'rejected';
      decisionReason = 'Out of scope: Shaun only verifies climate, nature, CO2, pollution and circular actions.';
    } else if (rideModeMismatch) {
      status = 'rejected';
      decisionReason = 'GPS telemetry shows motorised travel. Only pedalled kilometres earn VICs.';
    } else if (!verification.matchesPathway && verification.confidence < 0.35) {
      status = 'rejected';
      decisionReason = 'Evidence does not match the claimed pathway.';
    } else if (
      verification.matchesPathway &&
      verification.confidence >= threshold &&
      !severe &&
      impact.vics > 0
    ) {
      status = 'verified';
      decisionReason = 'AI verification passed; impact computed server-side.';
    } else if (verification.confidence < 0.25 || impact.vics <= 0) {
      status = 'rejected';
      decisionReason = 'Confidence too low to award Verified Impact Credits.';
    } else {
      status = 'pending';
      decisionReason = 'Queued for manual admin review.';
    }

    const action = {
      id: nextId('act'),
      userId: req.user.id,
      pathway,
      title: str(req.body?.title, 160) || `Pathway ${pathway} action`,
      description,
      image,
      imageHash: hash,
      lat: toNum(req.body?.lat, 0) || null,
      lng: toNum(req.body?.lng, 0) || null,
      metadata,
      status,
      verifier: verification.provider,
      confidence: verification.confidence,
      co2eKg: impact.co2eKg,
      vics: impact.vics,
      impactCategory: impact.category,
      impactDetail: impact.detail,
      aiReason:
        verification.observations?.join(' ') || decisionReason,
      riskFlags,
      decisionReason,
      reviewedBy: status === 'verified' ? 'system' : null,
      reviewedAt: status === 'verified' ? new Date().toISOString() : null,
      createdAt: new Date().toISOString(),
    };

    if (status === 'verified') {
      try {
        const ledgerEntry = mintVics({
          user: req.user,
          vics: impact.vics,
          co2eKg: impact.co2eKg,
          referenceType: 'action',
          referenceId: action.id,
          note: `${action.title} — ${impact.category}`,
        });
        action.ledgerId = ledgerEntry.id;
        req.user.trustScore = Math.min(100, (req.user.trustScore || 50) + 1);
      } catch (err) {
        if (err.code === 'SPONSOR_CAPACITY') {
          action.status = 'pending';
          action.decisionReason = err.message;
          action.riskFlags = [...new Set([...riskFlags, 'sponsor_capacity'])];
        } else {
          throw err;
        }
      }
    } else if (status === 'rejected') {
      req.user.trustScore = Math.max(0, (req.user.trustScore || 50) - 3);
    }

    db.actions.unshift(action);
    audit(req.user.id, 'action.submit', `${action.title} → ${action.status} (${impact.vics} VIC)`);
    save();

    res.status(201).json({
      action,
      verification: {
        provider: verification.provider,
        inScope: verification.inScope !== false,
        confidence: verification.confidence,
        matchesPathway: verification.matchesPathway,
        observations: verification.observations,
        riskFlags,
      },
      impact,
      balance: req.user.vicsBalance,
      trustScore: req.user.trustScore,
    });
  } catch (err) {
    console.error('[actions] submit failed:', err);
    res.status(500).json({ error: 'Verification engine error. Please try again.' });
  }
});

router.get('/:id', authRequired, (req, res) => {
  const action = db.actions.find((a) => a.id === req.params.id);
  if (!action) return res.status(404).json({ error: 'Action not found' });
  if (req.user.role !== 'admin' && action.userId !== req.user.id) {
    return res.status(403).json({ error: 'Not allowed' });
  }
  res.json({ action });
});

router.delete('/:id', authRequired, (req, res) => {
  const idx = db.actions.findIndex((a) => a.id === req.params.id);
  if (idx === -1) return res.status(404).json({ error: 'Action not found' });
  const action = db.actions[idx];
  if (req.user.role !== 'admin' && action.userId !== req.user.id) {
    return res.status(403).json({ error: 'Not allowed' });
  }
  if (action.status === 'verified' && req.user.role !== 'admin') {
    return res.status(400).json({ error: 'Verified actions cannot be deleted' });
  }
  db.actions.splice(idx, 1);
  audit(req.user.id, 'action.delete', `Deleted action ${action.id}`);
  save();
  res.json({ ok: true });
});

export default router;
