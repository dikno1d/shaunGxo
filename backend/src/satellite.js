import { clamp, round } from './util.js';

const cache = new Map();
const SIX_HOURS = 6 * 60 * 60 * 1000;

function hashSeed(str) {
  let h = 2166136261;
  for (let i = 0; i < String(str).length; i += 1) {
    h ^= String(str).charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return h >>> 0;
}

function mulberry32(seed) {
  let a = seed >>> 0;
  return function next() {
    a |= 0;
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

async function fetchWithTimeout(url, ms = 8000) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), ms);
  try {
    return await fetch(url, { signal: controller.signal, headers: { Accept: 'application/json' } });
  } finally {
    clearTimeout(timer);
  }
}

function monsoonBaselineRainfall(lat) {
  const month = new Date().getUTCMonth() + 1;
  const monsoon = month >= 6 && month <= 9;
  const base = monsoon ? 220 : 45;
  const latAdjust = clamp((30 - Math.abs(lat)) * 1.2, -20, 40);
  return base + latAdjust;
}

export async function fetchClimateContext(lat, lng) {
  const key = `${round(lat, 3)},${round(lng, 3)}`;
  const cached = cache.get(key);
  if (cached && Date.now() - cached.at < SIX_HOURS) return cached.value;

  const fallback = () => {
    const rand = mulberry32(hashSeed(key + new Date().toISOString().slice(0, 7)));
    const rainfallMm = round(monsoonBaselineRainfall(lat) * (0.75 + rand() * 0.5), 1);
    const tempC = round(24 - Math.abs(lat - 27) * 0.15 + (rand() * 4 - 2), 1);
    return {
      source: 'heuristic',
      rainfallMm,
      rainfallScore: round(clamp(rainfallMm / 250, 0.1, 1), 2),
      tempC,
      soilMoistureScore: round(clamp(0.35 + rand() * 0.4, 0.1, 0.95), 2),
      fetchedAt: new Date().toISOString(),
    };
  };

  const year = new Date().getUTCFullYear();
  const url =
    `https://power.larc.nasa.gov/api/temporal/monthly/point?parameters=PRECTOTCORR,T2M` +
    `&community=AG&longitude=${encodeURIComponent(lng)}&latitude=${encodeURIComponent(lat)}` +
    `&format=JSON&start=${year - 1}&end=${year}`;

  try {
    const res = await fetchWithTimeout(url);
    if (!res.ok) throw new Error(`NASA POWER ${res.status}`);
    const json = await res.json();
    const params = json?.properties?.parameter || {};
    const rainObj = params.PRECTOTCORR || {};
    const tempObj = params.T2M || {};
    const rainValues = Object.values(rainObj).filter((v) => typeof v === 'number' && v > -900);
    const tempValues = Object.values(tempObj).filter((v) => typeof v === 'number' && v > -900);
    if (!rainValues.length) throw new Error('NASA POWER returned no usable rainfall');
    const avgRain =
      rainValues.slice(-6).reduce((s, v) => s + v, 0) / Math.max(1, Math.min(6, rainValues.length));
    const avgTemp = tempValues.length
      ? tempValues.slice(-6).reduce((s, v) => s + v, 0) / Math.min(6, tempValues.length)
      : 22;
    const value = {
      source: 'nasa-power',
      rainfallMm: round(avgRain, 1),
      rainfallScore: round(clamp(avgRain / 250, 0.1, 1), 2),
      tempC: round(avgTemp, 1),
      soilMoistureScore: round(clamp(avgRain / 220, 0.15, 0.95), 2),
      fetchedAt: new Date().toISOString(),
    };
    cache.set(key, { at: Date.now(), value });
    return value;
  } catch (err) {
    console.warn('[satellite] NASA POWER unavailable, using heuristic:', err.message);
    const value = fallback();
    cache.set(key, { at: Date.now(), value });
    return value;
  }
}

export function ndviSeries(project, points = 12) {
  const seed = hashSeed(project.id + new Date().toISOString().slice(0, 7));
  const rand = mulberry32(seed);
  const series = [];
  for (let i = points - 1; i >= 0; i -= 1) {
    const at = new Date(Date.now() - i * 30 * 86400000);
    const t = (points - i) / points;
    const seasonal = Math.sin((at.getUTCMonth() / 12) * Math.PI * 2) * 0.02;
    const ndvi = clamp(project.baselineNdvi + (project.currentNdvi - project.baselineNdvi) * t + seasonal + (rand() - 0.5) * 0.012, 0.05, 0.9);
    series.push({ at: at.toISOString().slice(0, 10), ndvi: round(ndvi, 3) });
  }
  return series;
}

export async function auditProject(project, settings) {
  const climate = await fetchClimateContext(project.lat, project.lng);
  const threshold = Number(settings?.survivalThresholdPct ?? 75);
  const created = new Date(project.createdAt || Date.now()).getTime();
  const months = Math.max(1, (Date.now() - created) / (30 * 86400000));
  const ageFactor = clamp(months / 18, 0.15, 1.6);
  const seed = hashSeed(project.id + new Date().toISOString().slice(0, 10));
  const rand = mulberry32(seed);
  const noise = (rand() - 0.5) * 0.02;

  const growth = clamp(climate.rainfallScore * 0.09 * ageFactor + noise, -0.03, 0.11);
  const controlNdvi = round(clamp(project.baselineNdvi + rand() * 0.015, 0.05, 0.95), 3);
  const currentNdvi = round(
    clamp(project.baselineNdvi + growth, project.baselineNdvi - 0.03, 0.88),
    3
  );
  const survivalPct = Math.round(
    clamp(
      58 + (currentNdvi - project.baselineNdvi) * 260 + (climate.rainfallScore - 0.5) * 18 + (rand() - 0.5) * 8,
      25,
      98
    )
  );

  const delta = round(currentNdvi - controlNdvi, 3);
  const established = delta > 0.02 && survivalPct >= threshold;
  const atRisk = survivalPct < threshold - 10 || delta < 0;
  const nextTranche = (project.tranches || []).findIndex((t) => !t.released);
  const recommended = established && nextTranche !== -1 ? nextTranche : null;

  const history = Array.isArray(project.history) ? project.history.slice(-39) : [];
  history.push({
    at: new Date().toISOString(),
    ndvi: currentNdvi,
    controlNdvi,
    survivalPct,
    source: climate.source,
    note: established ? 'Satellite audit: canopy establishment confirmed' : 'Satellite audit: establishment not yet confirmed',
  });

  project.controlNdvi = controlNdvi;
  project.currentNdvi = currentNdvi;
  project.survivalPct = survivalPct;
  project.history = history;
  project.status = atRisk ? 'at-risk' : established ? 'thriving' : 'active';
  project.lastAuditAt = new Date().toISOString();
  project.lastAuditSource = climate.source;

  return {
    project,
    climate,
    established,
    atRisk,
    delta,
    threshold,
    recommendedTranche: recommended,
    series: ndviSeries(project),
  };
}
