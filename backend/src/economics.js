import { db, save, nextId, audit } from './db.js';
import { clamp, round, toNum, str } from './util.js';

const REPAIR_FACTORS = {
  smartphone: 28,
  tablet: 24,
  laptop: 45,
  computer: 45,
  tv: 35,
  appliance: 22,
  refrigerator: 40,
  washing: 30,
  fan: 8,
  ac: 38,
  garment: 6,
  textile: 6,
  shoe: 4,
  furniture: 15,
  bicycle: 12,
  default: 10,
};

const MATERIAL_WORDS = [
  ['ewaste', ['ewaste', 'e-waste', 'charger', 'cable', 'battery', 'circuit', 'electronic']],
  ['metal', ['metal', 'aluminium', 'aluminum', 'steel', 'iron', 'copper', 'can', 'tin']],
  ['plastic', ['plastic', 'pet', 'hdpe', 'bottle', 'polymer', 'packaging']],
  ['paper', ['paper', 'cardboard', 'newspaper', 'carton']],
  ['glass', ['glass', 'jar']],
  ['textile', ['textile', 'fabric', 'cloth', 'garment', 'cotton']],
  ['organic', ['organic', 'compost', 'food scrap', 'kitchen waste', 'vegetable']],
];

function categoryFromText(text, fallback) {
  const lower = String(text || '').toLowerCase();
  for (const [key, words] of MATERIAL_WORDS) {
    if (words.some((w) => lower.includes(w))) return key;
  }
  for (const key of Object.keys(REPAIR_FACTORS)) {
    if (key !== 'default' && lower.includes(key)) return key;
  }
  return fallback;
}

export function computeImpact({ pathway, metadata = {}, description = '', settings }) {
  const ef = settings.emissionFactors;
  let co2eKg = 0;
  let category = '';
  let detail = {};

  switch (Number(pathway)) {
    case 1: {
      category = metadata.category || categoryFromText(`${description} ${metadata.device || ''}`, 'default');
      const base = REPAIR_FACTORS[category] ?? REPAIR_FACTORS.default;
      co2eKg = clamp(base * toNum(metadata.quantity, 1), 5, 40);
      detail = { category, baseFactor: base };
      break;
    }
    case 2: {
      const containers = clamp(toNum(metadata.containers, 1), 1, 5);
      co2eKg = 1.2 * containers;
      category = 'refill';
      detail = { containers };
      break;
    }
    case 3: {
      const distanceKm = clamp(toNum(metadata.distanceKm, 0), 0, 80);
      const mode = String(metadata.mode || 'cycle').toLowerCase();
      const factor =
        mode === 'walk'
          ? ef.walkKgPerKm
          : mode === 'cycle'
            ? ef.cycleKgPerKm
            : mode === 'bus' || mode === 'metro' || mode === 'transit'
              ? ef.busKgPerKm
              : mode === 'ev'
                ? 0.11
                : mode === 'carpool'
                  ? 0.08
                  : 0.12;
      co2eKg = clamp(distanceKm * factor, 0.1, 20);
      category = mode;
      detail = { distanceKm, mode, factor };
      break;
    }
    case 4: {
      const deltaKwh = clamp(toNum(metadata.billDeltaKwh, 0), 0, 500);
      co2eKg = clamp(deltaKwh * ef.gridKgPerKwh, 1, 200);
      category = 'energy';
      detail = { deltaKwh, gridFactor: ef.gridKgPerKwh };
      break;
    }
    case 5: {
      const severity = String(metadata.severity || 'medium').toLowerCase();
      const bounty = { low: 2, medium: 4, high: 8, critical: 12 }[severity] ?? 4;
      co2eKg = bounty;
      category = metadata.hazardType || 'hazard';
      detail = { severity, bounty };
      break;
    }
    case 6: {
      const foodKg = clamp(toNum(metadata.foodKg, 0), 0, 500);
      co2eKg = clamp(foodKg * ef.foodWasteKgPerKg, 1, 100);
      category = 'food';
      detail = { foodKg, methaneFactor: ef.foodWasteKgPerKg };
      break;
    }
    case 7: {
      const weightKg = clamp(toNum(metadata.weightKg, 0), 0, 200);
      const material = metadata.material || categoryFromText(description, 'plastic');
      const factor = ef.materials[material] ?? ef.materials.plastic;
      co2eKg = clamp(weightKg * factor, 0.5, 120);
      category = material;
      detail = { weightKg, material, factor };
      break;
    }
    default:
      co2eKg = 0;
  }

  co2eKg = round(co2eKg, 2);
  const vics = round(co2eKg * settings.vicsPerKg, 2);
  return { co2eKg, vics, category, detail };
}

export function sponsorCapacity() {
  const committed = db.sponsors.reduce((s, x) => s + toNum(x.committedVics), 0);
  const allocated = db.sponsors.reduce((s, x) => s + toNum(x.allocatedVics), 0);
  return { committed: round(committed, 2), allocated: round(allocated, 2), available: round(committed - allocated, 2) };
}

function consumeSponsorVics(vics) {
  const capacity = sponsorCapacity();
  if (vics > capacity.available) {
    const err = new Error(
      `Sponsor pool capacity exceeded. Available: ${capacity.available} VICs, requested: ${vics}.`
    );
    err.code = 'SPONSOR_CAPACITY';
    throw err;
  }
  let remaining = vics;
  for (const sponsor of db.sponsors) {
    if (remaining <= 0) break;
    const free = toNum(sponsor.committedVics) - toNum(sponsor.allocatedVics);
    if (free <= 0) continue;
    const take = Math.min(free, remaining);
    sponsor.allocatedVics = round(toNum(sponsor.allocatedVics) + take, 2);
    remaining = round(remaining - take, 2);
  }
}

export function mintVics({ user, vics, co2eKg, referenceType, referenceId, note, actorId = 'system' }) {
  const amount = round(toNum(vics), 2);
  if (amount <= 0) throw new Error('VIC amount must be positive');
  consumeSponsorVics(amount);
  user.vicsBalance = round(toNum(user.vicsBalance) + amount, 2);
  user.totalCo2eSaved = round(toNum(user.totalCo2eSaved) + toNum(co2eKg), 2);
  user.totalVicsEarned = round(toNum(user.totalVicsEarned) + amount, 2);
  const entry = {
    id: nextId('led'),
    userId: user.id,
    type: 'mint',
    amountVics: amount,
    co2eKg: round(toNum(co2eKg), 2),
    referenceType,
    referenceId,
    balanceAfter: user.vicsBalance,
    note: str(note, 240),
    createdAt: new Date().toISOString(),
  };
  db.ledger.unshift(entry);
  audit(actorId, 'vics.mint', `${amount} VIC minted for ${user.email} (${referenceType} ${referenceId})`);
  save();
  return entry;
}

export function redeemVics({ user, amount, type, note }) {
  const value = round(toNum(amount), 2);
  if (value <= 0) throw new Error('Redemption amount must be positive');
  if (value > toNum(user.vicsBalance)) {
    const err = new Error('Insufficient VIC balance');
    err.code = 'INSUFFICIENT_BALANCE';
    throw err;
  }
  user.vicsBalance = round(toNum(user.vicsBalance) - value, 2);
  const entry = {
    id: nextId('led'),
    userId: user.id,
    type: 'redeem',
    amountVics: -value,
    co2eKg: 0,
    referenceType: 'redemption',
    referenceId: type || 'cashback',
    balanceAfter: user.vicsBalance,
    note: str(note || `Redeemed for ${type || 'cashback'}`, 240),
    createdAt: new Date().toISOString(),
  };
  db.ledger.unshift(entry);
  audit(user.id, 'vics.redeem', `${value} VIC redeemed (${type || 'cashback'})`);
  save();
  return entry;
}

export function allocateToProject({ user, project, amount }) {
  const value = round(toNum(amount), 2);
  if (value <= 0) throw new Error('Allocation amount must be positive');
  if (value > toNum(user.vicsBalance)) {
    const err = new Error('Insufficient VIC balance');
    err.code = 'INSUFFICIENT_BALANCE';
    throw err;
  }
  user.vicsBalance = round(toNum(user.vicsBalance) - value, 2);
  project.escrowVics = round(toNum(project.escrowVics) + value, 2);
  project.history = project.history || [];
  project.history.push({
    at: new Date().toISOString(),
    ndvi: project.currentNdvi,
    note: `+${value} VIC allocated by ${user.name}`,
  });
  const entry = {
    id: nextId('led'),
    userId: user.id,
    type: 'allocate',
    amountVics: -value,
    co2eKg: value,
    referenceType: 'project',
    referenceId: project.id,
    balanceAfter: user.vicsBalance,
    note: `Allocated to ${project.name}`,
    createdAt: new Date().toISOString(),
  };
  db.ledger.unshift(entry);
  audit(user.id, 'project.allocate', `${value} VIC allocated to ${project.name}`);
  save();
  return entry;
}

export function trancheAmount(project, pct) {
  return round((toNum(project.escrowVics) * toNum(pct)) / 100, 2);
}

export function releaseTranche({ project, index, actorId }) {
  const tranche = project.tranches?.[index];
  if (!tranche) throw new Error('Tranche not found');
  if (tranche.released) throw new Error('Tranche already released');
  const amount = trancheAmount(project, tranche.pct);
  const remaining = round(toNum(project.escrowVics) - toNum(project.releasedVics), 2);
  if (amount > remaining) {
    const err = new Error(
      `Escrow insufficient for this tranche. Remaining: ${remaining} VIC, required: ${amount} VIC.`
    );
    err.code = 'ESCROW_INSUFFICIENT';
    throw err;
  }
  tranche.released = true;
  tranche.releasedAt = new Date().toISOString();
  tranche.releasedVics = amount;
  project.releasedVics = round(toNum(project.releasedVics) + amount, 2);
  audit(
    actorId,
    'tranche.release',
    `Released tranche ${index + 1} (${tranche.pct}% = ${amount} VIC) for ${project.name}`
  );
  save();
  return { amount, project };
}
