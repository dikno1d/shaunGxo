import { Router } from 'express';
import { db, save } from '../db.js';
import { authRequired, adminRequired } from '../auth.js';
import { allocateToProject, releaseTranche, trancheAmount } from '../economics.js';
import { auditProject, ndviSeries } from '../satellite.js';
import { str, toNum, round } from '../util.js';

const router = Router();

function projectSummary(p) {
  const nextIndex = (p.tranches || []).findIndex((t) => !t.released);
  return {
    id: p.id,
    name: p.name,
    ngoName: p.ngoName,
    location: p.location,
    lat: p.lat,
    lng: p.lng,
    areaHa: p.areaHa,
    nativeSpecies: p.nativeSpecies,
    baselineNdvi: p.baselineNdvi,
    currentNdvi: p.currentNdvi,
    controlNdvi: p.controlNdvi,
    survivalPct: p.survivalPct,
    status: p.status,
    escrowVics: round(p.escrowVics, 2),
    releasedVics: round(p.releasedVics, 2),
    remainingVics: round(toNum(p.escrowVics) - toNum(p.releasedVics), 2),
    tranches: (p.tranches || []).map((t, i) => ({
      index: i,
      pct: t.pct,
      released: t.released,
      releasedAt: t.releasedAt,
      amount: trancheAmount(p, t.pct),
    })),
    nextTranche: nextIndex === -1 ? null : nextIndex,
    lastAuditAt: p.lastAuditAt || null,
    lastAuditSource: p.lastAuditSource || null,
    createdAt: p.createdAt,
  };
}

router.get('/', (_req, res) => {
  const projects = db.projects.map(projectSummary);
  const totals = {
    escrowVics: round(db.projects.reduce((s, p) => s + toNum(p.escrowVics), 0), 2),
    releasedVics: round(db.projects.reduce((s, p) => s + toNum(p.releasedVics), 0), 2),
    areaHa: round(db.projects.reduce((s, p) => s + toNum(p.areaHa), 0), 1),
    sites: db.projects.length,
  };
  res.json({ projects, totals });
});

router.get('/:id', (req, res) => {
  const project = db.projects.find((p) => p.id === req.params.id);
  if (!project) return res.status(404).json({ error: 'Project not found' });
  res.json({
    project: projectSummary(project),
    history: project.history || [],
    series: ndviSeries(project),
  });
});

router.post('/:id/allocate', authRequired, (req, res) => {
  try {
    const project = db.projects.find((p) => p.id === req.params.id);
    if (!project) return res.status(404).json({ error: 'Project not found' });
    const amount = toNum(req.body?.amount, 0);
    if (amount <= 0) return res.status(400).json({ error: 'Enter a VIC amount greater than zero' });
    const entry = allocateToProject({ user: req.user, project, amount });
    res.json({
      entry,
      balance: req.user.vicsBalance,
      project: projectSummary(project),
    });
  } catch (err) {
    res.status(400).json({ error: err.message, code: err.code });
  }
});

router.post('/:id/verify', adminRequired, async (req, res) => {
  try {
    const project = db.projects.find((p) => p.id === req.params.id);
    if (!project) return res.status(404).json({ error: 'Project not found' });
    const result = await auditProject(project, db.settings);
    save();
    res.json({
      project: projectSummary(project),
      established: result.established,
      atRisk: result.atRisk,
      delta: result.delta,
      threshold: result.threshold,
      recommendedTranche: result.recommendedTranche,
      climate: result.climate,
      series: result.series,
    });
  } catch (err) {
    console.error('[projects] audit failed:', err);
    res.status(500).json({ error: 'Satellite audit failed' });
  }
});

router.post('/:id/release', adminRequired, (req, res) => {
  try {
    const project = db.projects.find((p) => p.id === req.params.id);
    if (!project) return res.status(404).json({ error: 'Project not found' });
    const index = Number(req.body?.index);
    if (!Number.isInteger(index)) return res.status(400).json({ error: 'Tranche index required' });
    const tranche = project.tranches?.[index];
    if (!tranche) return res.status(404).json({ error: 'Tranche not found' });
    const force = Boolean(req.body?.force);
    const verified = Number(project.survivalPct) >= Number(db.settings.survivalThresholdPct);
    if (!force && index > 0 && !verified) {
      return res.status(400).json({
        error: `Satellite survival ${project.survivalPct}% is below the ${db.settings.survivalThresholdPct}% threshold. Re-run audit or force release.`,
        code: 'NOT_VERIFIED',
      });
    }
    const result = releaseTranche({ project, index, actorId: req.user.id });
    save();
    res.json({ released: result.amount, project: projectSummary(project) });
  } catch (err) {
    res.status(400).json({ error: err.message, code: err.code });
  }
});

export default router;
