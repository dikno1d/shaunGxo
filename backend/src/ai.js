import { config } from './config.js';
import { db } from './db.js';
import { parseDataUrl, round } from './util.js';

const RUNTIME_KEY_FIELDS = {
  gemini: 'geminiKey',
  nvidia: 'nvidiaKey',
  openrouter: 'openrouterKey',
  zhipu: 'zhipuKey',
  deepseek: 'deepseekKey',
};

const RUNTIME_MODEL_FIELDS = {
  gemini: ['geminiModels', 'geminiModel'],
  nvidia: ['nvidiaModels', 'nvidiaModel'],
  openrouter: ['openrouterModels', 'openrouterModel'],
  zhipu: ['zhipuModels', 'zhipuModel'],
  deepseek: ['deepseekModels', 'deepseekModel'],
};

export function hydrateRuntimeAIConfig() {
  const settings = db?.settings || {};
  const keys = settings.aiKeys || {};
  for (const [provider, field] of Object.entries(RUNTIME_KEY_FIELDS)) {
    const value = typeof keys[provider] === 'string' ? keys[provider].trim() : '';
    if (value) config[field] = value;
  }
  const models = settings.aiModels || {};
  for (const [provider, [listField, firstField]] of Object.entries(RUNTIME_MODEL_FIELDS)) {
    const list = Array.isArray(models[provider])
      ? models[provider].map((m) => String(m).trim()).filter(Boolean).slice(0, 6)
      : [];
    if (list.length) {
      config[listField] = list;
      config[firstField] = list[0];
    }
  }
}

const PATHWAY_INFO = {
  1: 'Circular Repair & Part Rescue — user repaired a broken appliance/phone/garment/shoe instead of buying new',
  2: 'Zero-Packaging Refill Check-In — user refilled goods in a reusable container at a partner store',
  3: 'Low-Carbon Commute & Carpool — user walked, cycled, used public transport, EV, or carpooled instead of a solo fossil-fuel trip',
  4: 'Household Electricity & LPG Reduction — user uploaded a utility bill showing verified usage reduction',
  5: 'Civic Climate & Hazard Scouting — user reported a hazard (blocked drain, illegal burning, heat spot, fire/landslide risk)',
  6: 'Surplus Food & Crop Rescue — user rescued surplus edible food or compostable organic waste before spoilage',
  7: 'Verified Recycling & E-Waste Drop — user sorted and dropped clean recyclables/e-waste at a verified collector',
};

function extractJson(text) {
  if (!text) return null;
  let cleaned = String(text).trim();
  cleaned = cleaned.replace(/^```(?:json)?/i, '').replace(/```$/, '').trim();
  const first = cleaned.indexOf('{');
  const last = cleaned.lastIndexOf('}');
  if (first !== -1 && last !== -1 && last > first) cleaned = cleaned.slice(first, last + 1);
  try {
    return JSON.parse(cleaned);
  } catch {
    return null;
  }
}

async function fetchWithTimeout(url, options, ms = config.aiTimeoutMs) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), ms);
  try {
    return await fetch(url, { ...options, signal: controller.signal });
  } finally {
    clearTimeout(timer);
  }
}

function verificationPrompt({ pathway, description, metadata }) {
  const info = PATHWAY_INFO[pathway] || 'Unknown pathway';
  return `You are the Shaun Proof-of-Action verifier. Shaun ONLY accepts evidence about climate action, nature, CO2 reduction, pollution, waste and circular economy.

TOPIC SCOPE (strict):
- Allowed: recycling, e-waste, repair, refill, low-carbon transport, energy/LPG savings, civic hazards (burning, blocked drains, floods, heat), surplus food rescue, composting, tree/forest/mangrove restoration, biodiversity, pollution, air/water quality, cleanups, sustainable products.
- NOT allowed: selfies or people photos that do not evidence an action, pets, food unrelated to waste rescue, gadgets/fashion/shopping unrelated to repair/recycling, entertainment, sports, politics, religion, stock/crypto, ads, NSFW, random indoor/outdoor scenes, or any other off-topic content.
- The image must itself show the claimed climate action or its direct evidence. A caption claiming climate action does not make an unrelated photo valid.

CLAIMED PATHWAY ${pathway}: ${info}

USER DESCRIPTION:
${description || '(none)'}

SUBMITTED METADATA (JSON):
${JSON.stringify(metadata || {}, null, 2)}

Return ONLY valid JSON with this exact shape:
{
  "inScope": true,
  "scopeReason": "why the evidence is or is not about Shaun's climate theme",
  "matchesPathway": true,
  "pathwayDetected": ${pathway},
  "confidence": 0.0,
  "observations": ["short factual observations about the evidence"],
  "riskFlags": ["e.g. no_image, vague_description, implausible_values, possible_recycled_image, ocr_unreadable, mismatch, out_of_scope_topic"],
  "suggestedCategory": "short category label",
  "humanReviewNeeded": false
}

Rules:
- First classify TOPIC SCOPE. If the photo or claim is not about climate/nature/CO2/pollution/waste/circular action, set inScope=false, matchesPathway=false, confidence <= 0.05, add "out_of_scope_topic", and humanReviewNeeded=true.
- For pathway 3 rides with rideSource="gps": treat modeDetected, avgSpeedKmh and durationSec as live telemetry evidence. If telemetry indicates motorised travel (vehicle speeds, modeDetected=vehicle) set matchesPathway=false, confidence <= 0.15 and add "mismatch". Cycling telemetry with plausible speeds supports the claim.
- Be skeptical: if the image or metadata does not actually evidence the claimed action, set matchesPathway=false and lower confidence.
- confidence is your honest probability that the action is genuine, in scope, and matches the pathway (0 to 1).
- Never invent weights, distances, kWh, or prices. Only describe what is visible/claimed.
- Do not output VIC or CO2 numbers. The server computes those deterministically.
- Keep observations to at most 4 short strings.`;
}

async function callGemini({ prompt, image, model, timeoutMs }) {
  if (!config.geminiKey) throw new Error('Gemini not configured');
  const chosenModel = model || config.geminiModel;
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(
    chosenModel
  )}:generateContent?key=${encodeURIComponent(config.geminiKey)}`;
  const parts = [{ text: prompt }];
  const parsed = parseDataUrl(image);
  if (parsed) parts.push({ inline_data: { mime_type: parsed.mimeType, data: parsed.data } });
  const res = await fetchWithTimeout(
    url,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        contents: [{ role: 'user', parts }],
        generationConfig: {
          temperature: 0.15,
          maxOutputTokens: image ? 1600 : 900,
          responseMimeType: 'application/json',
        },
      }),
    },
    timeoutMs
  );
  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    throw new Error(`Gemini ${res.status}: ${errText.slice(0, 160)}`);
  }
  const json = await res.json();
  const text =
    json?.candidates?.[0]?.content?.parts?.map((p) => p.text).filter(Boolean).join('\n') || '';
  return { data: extractJson(text), raw: text, provider: `gemini:${chosenModel}` };
}

const PROVIDERS = [
  {
    id: 'deepseek',
    name: 'DeepSeek',
    key: () => config.deepseekKey,
    baseUrl: () => config.deepseekBaseUrl,
    model: () => config.deepseekModel,
    models: () => config.deepseekModels,
  },
  {
    id: 'openrouter',
    name: 'OpenRouter',
    key: () => config.openrouterKey,
    baseUrl: () => config.openrouterBaseUrl,
    model: () => config.openrouterModel,
    models: () => config.openrouterModels,
    extraHeaders: { 'HTTP-Referer': 'https://shaun.app', 'X-Title': 'Shaun' },
  },
  {
    id: 'nvidia',
    name: 'NVIDIA NIM',
    key: () => config.nvidiaKey,
    baseUrl: () => config.nvidiaBaseUrl,
    model: () => config.nvidiaModel,
    models: () => config.nvidiaModels,
  },
  {
    id: 'zhipu',
    name: 'Zhipu GLM',
    key: () => config.zhipuKey,
    baseUrl: () => config.zhipuBaseUrl,
    model: () => config.zhipuModel,
    models: () => config.zhipuModels,
  },
];

function isVisionModel(model) {
  return /(\bvl\b|vision|gemma-3|glm-4(?:\.\d+)?v|muse-ember|llava|qwen.*vl|pixtral)/i.test(String(model));
}

export function configuredProviders() {
  return PROVIDERS.filter((p) => Boolean(p.key())).map((p) => p.id);
}

async function callOpenAICompatible(
  provider,
  prompt,
  { json = true, image = null, model = null, timeoutMs } = {}
) {
  const chosenModel = model || provider.model();
  const userContent = image
    ? [
        { type: 'text', text: prompt },
        { type: 'image_url', image_url: { url: image } },
      ]
    : prompt;
  const body = {
    model: chosenModel,
    temperature: 0.15,
    max_tokens: image ? 1600 : 900,
    messages: [
      {
        role: 'system',
        content:
          "You are Shaun's strict climate-only verifier. Shaun accepts evidence only about climate action, nature, CO2, pollution, waste and the circular economy. Reject photos or claims about any other topic. Respond with valid JSON only. Never fabricate measurements.",
      },
      { role: 'user', content: userContent },
    ],
  };
  if (json) body.response_format = { type: 'json_object' };

  const doCall = async (includeFormat) => {
    const payload = { ...body };
    if (!includeFormat) delete payload.response_format;
    return fetchWithTimeout(
      `${provider.baseUrl()}/chat/completions`,
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${provider.key()}`,
          ...(provider.extraHeaders || {}),
        },
        body: JSON.stringify(payload),
      },
      timeoutMs
    );
  };

  let res = await doCall(true);
  if (!res.ok && json) res = await doCall(false);
  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    throw new Error(`${provider.name} ${res.status}: ${errText.slice(0, 160)}`);
  }
  const data = await res.json();
  const text = data?.choices?.[0]?.message?.content || '';
  return { data: extractJson(text), raw: text, provider: `${provider.id}:${chosenModel}` };
}

const visionHealth = new Map();
let preferredVision = null;
const VISION_BAD_MS = 4 * 60 * 1000;
const VISION_AUTH_BAD_MS = 30 * 60 * 1000;

function visionCandidates() {
  const out = [];
  if (config.geminiKey) {
    for (const model of config.geminiModels) {
      out.push({ kind: 'gemini', model, label: `gemini:${model}` });
    }
  }
  for (const provider of PROVIDERS) {
    if (!provider.key() || provider.id === 'deepseek') continue;
    for (const model of provider.models()) {
      if (isVisionModel(model)) {
        out.push({ kind: provider.id, provider, model, label: `${provider.id}:${model}` });
      }
    }
  }
  if (preferredVision) {
    const idx = out.findIndex((c) => c.label === preferredVision);
    if (idx > 0) out.unshift(...out.splice(idx, 1));
  }
  return out;
}

function visionDisabled(label) {
  const until = visionHealth.get(label);
  return Boolean(until && until > Date.now());
}

function markVisionFailure(candidate, err) {
  const message = String(err?.message || '');
  const status = Number(message.match(/\b(401|403|404|429|503)\b/)?.[1] || 0);
  let ms = VISION_BAD_MS;
  if (status === 401 || status === 403 || status === 404) ms = VISION_AUTH_BAD_MS;
  else if (status === 429 || status === 503) ms = 90 * 1000;
  else if (/abort|timeout/i.test(message)) ms = 60 * 1000;
  visionHealth.set(candidate.label, Date.now() + ms);
}

async function attemptVision(candidate, perCallMs) {
  try {
    const result =
      candidate.kind === 'gemini'
        ? await callGemini({
            prompt: candidate.prompt,
            image: candidate.image,
            model: candidate.model,
            timeoutMs: perCallMs,
          })
        : await callOpenAICompatible(candidate.provider, candidate.prompt, {
            image: candidate.image,
            model: candidate.model,
            timeoutMs: perCallMs,
          });
    if (result.data && typeof result.data.confidence === 'number') {
      preferredVision = candidate.label;
      visionHealth.delete(candidate.label);
      return result;
    }
    console.warn(
      `[ai] vision ${candidate.label} returned unusable JSON:`,
      String(result.raw || '').slice(0, 160)
    );
    markVisionFailure(candidate, new Error('invalid_json'));
  } catch (err) {
    console.warn(`[ai] vision ${candidate.label} failed:`, err.message);
    markVisionFailure(candidate, err);
  }
  return null;
}

function raceVision(candidates, perCallMs) {
  if (!candidates.length) return Promise.resolve(null);
  return new Promise((resolve) => {
    let left = candidates.length;
    let settled = false;
    for (const candidate of candidates) {
      attemptVision(candidate, perCallMs).then((result) => {
        if (result && !settled) {
          settled = true;
          resolve(result);
        }
        left -= 1;
        if (left === 0 && !settled) {
          settled = true;
          resolve(null);
        }
      });
    }
  });
}

async function tryVisionVerification(input) {
  if (!config.aiEnabled || !input.image) return null;
  const prompt = verificationPrompt(input);
  const candidates = visionCandidates().map((c) => ({ ...c, prompt, image: input.image }));
  const usable = candidates.filter((c) => !visionDisabled(c.label));
  if (!usable.length) return null;

  const preferred = preferredVision ? usable.find((c) => c.label === preferredVision) : null;
  if (preferred) {
    const result = await attemptVision(preferred, 10000);
    if (result) return result;
  }

  const rest = usable.filter((c) => !preferred || c.label !== preferred.label);
  return raceVision(rest, 22000);
}

const CLIMATE_HINT_RE =
  /recycl|waste|trash|litter|plastic|bottle|metal|paper|cardboard|glass|textile|e-?waste|electronic|repair|refill|compost|organic|surplus|rescue|tree|plant|forest|mangrove|bio|nature|wildlife|river|beach|cleanup|clean\s*up|pollut|smog|smoke|burn|flood|drain|heat|energy|electric|kwh|solar|renewable|carbon|\bco2\b|emission|climate|sustain|commut|walk|cycl|bike|pedal|ridden|\bride\b|\broutes?\b|gps|telemetry|bus\b|train|metro|\bev\b|carpool|fuel|petrol|diesel|lpg|water|air\s*quality|hazard|landslide|restor|upcycl|packag|conserve|saving/i;

const OFF_TOPIC_HINT_RE =
  /\b(selfie|meme|movie|film|music|song|concert|gaming|game|football|cricket|sport|politics|election|religion|prayer|recipe|makeup|fashion|dating|porn|nsfw|nft|crypto|bitcoin|stock|casino|lottery|pet|dog|cat|wedding|birthday)\b/i;

function heuristicVerdict({ pathway, description, metadata, image, flags }) {
  const text = String(description || '');
  const words = text.trim().split(/\s+/).filter(Boolean).length;
  const risks = [...flags];
  const outOfScope =
    OFF_TOPIC_HINT_RE.test(text) || (words >= 3 && !CLIMATE_HINT_RE.test(text));
  if (outOfScope) risks.push('out_of_scope_topic');
  let confidence = 0.5;
  if (words >= 8) confidence += 0.1;
  if (words >= 20) confidence += 0.06;
  if (image) confidence += 0.12;
  else risks.push('no_image');
  if (pathway === 3 && Number(metadata?.distanceKm) > 0) confidence += 0.08;
  if (pathway === 3 && metadata?.rideSource === 'gps') {
    const detected = String(metadata.modeDetected || '').toLowerCase();
    const avgSpeed = Number(metadata.avgSpeedKmh) || 0;
    if (detected === 'cycling' && avgSpeed >= 6 && avgSpeed <= 35) {
      confidence += 0.08;
    } else if (detected === 'vehicle' || avgSpeed > 45) {
      risks.push('ride_mode_mismatch');
      confidence -= 0.2;
    }
  }
  if (pathway === 4 && Number(metadata?.billDeltaKwh) > 0) confidence += 0.08;
  if (pathway === 6 && Number(metadata?.foodKg) > 0) confidence += 0.08;
  if (pathway === 7 && Number(metadata?.weightKg) > 0) confidence += 0.08;
  if (words < 5) risks.push('vague_description');
  const imageUnverified = risks.includes('image_unverified');
  confidence = Math.min(
    confidence,
    outOfScope ? 0.05 : imageUnverified ? 0.45 : image ? 0.86 : 0.62
  );
  return {
    inScope: !outOfScope,
    matchesPathway: !outOfScope,
    pathwayDetected: outOfScope ? null : pathway,
    confidence: round(confidence, 2),
    observations: [
      outOfScope
        ? 'The claim is outside the Shaun climate, nature, CO2 and pollution theme.'
        : imageUnverified
          ? 'Heuristic assessment only - no vision model could read the attached photo.'
          : 'Heuristic assessment only - no external model configured.',
    ],
    riskFlags: [...new Set(risks)],
    suggestedCategory: outOfScope
      ? 'out_of_scope'
      : String(metadata?.category || metadata?.mode || metadata?.material || pathway),
    humanReviewNeeded: outOfScope || imageUnverified || confidence < config.aiConfidenceThreshold,
  };
}

function normalizeVerdict(data, provider, extraFlags) {
  const rawFlags = [...new Set([...(Array.isArray(data.riskFlags) ? data.riskFlags : []), ...extraFlags])];
  const outOfScope =
    data.inScope === false ||
    rawFlags.some((f) => /out[_\s-]?of[_\s-]?scope|off[_\s-]?topic|non[_\s-]?climate|unrelated/i.test(String(f)));
  let riskFlags = rawFlags.map((f) => String(f).slice(0, 60));
  if (outOfScope) riskFlags = [...new Set([...riskFlags, 'out_of_scope_topic'])];
  riskFlags = riskFlags.slice(0, 10);
  const rawConfidence = Math.max(0, Math.min(1, Number(data.confidence) || 0));
  const confidence = outOfScope ? Math.min(rawConfidence, 0.05) : rawConfidence;
  const observations = (Array.isArray(data.observations) ? data.observations : [])
    .map((o) => String(o).slice(0, 220))
    .slice(0, 4);
  if (outOfScope) {
    const reason = String(data.scopeReason || '').slice(0, 220);
    observations.unshift(reason || 'Evidence is outside the Shaun climate scope.');
  }
  return {
    provider,
    inScope: !outOfScope,
    matchesPathway: !outOfScope && data.matchesPathway !== false,
    pathwayDetected: Number(data.pathwayDetected) || null,
    confidence: round(confidence, 2),
    observations: observations.slice(0, 4),
    riskFlags,
    suggestedCategory: String(data.suggestedCategory || '').slice(0, 60),
    humanReviewNeeded: outOfScope || Boolean(data.humanReviewNeeded) || confidence < config.aiConfidenceThreshold,
  };
}

export async function verifyAction(input) {
  hydrateRuntimeAIConfig();
  const flags = [];

  if (config.aiEnabled && input.image) {
    const result = await tryVisionVerification(input);
    if (result) return normalizeVerdict(result.data, result.provider, flags);
    flags.push('image_unverified');
    return normalizeVerdict(heuristicVerdict({ ...input, flags }), 'heuristic', flags);
  }

  const prompt = verificationPrompt(input);

  if (config.aiEnabled) {
    for (const provider of PROVIDERS) {
      if (!provider.key()) continue;
      try {
        const result = await callOpenAICompatible(provider, prompt);
        if (result.data && typeof result.data.confidence === 'number') {
          return normalizeVerdict(result.data, result.provider, flags);
        }
      } catch (err) {
        console.warn(`[ai] ${provider.name} verification failed:`, err.message);
        flags.push(`${provider.id}_unavailable`);
      }
    }
  }

  return normalizeVerdict(heuristicVerdict({ ...input, flags }), 'heuristic', flags);
}

export async function deepseekInsights(stats) {
  hydrateRuntimeAIConfig();
  const prompt = `Analyze this Shaun platform snapshot and produce a concise operational briefing.

SNAPSHOT:
${JSON.stringify(stats, null, 2)}

Return ONLY JSON:
{
  "headline": "one sentence",
  "risks": ["up to 3 short risks"],
  "opportunities": ["up to 3 short opportunities"],
  "recommendedActions": ["up to 3 concrete admin actions"],
  "fraudWatch": "one sentence on fraud signals"
}`;

  if (config.aiEnabled) {
    for (const provider of PROVIDERS) {
      if (!provider.key()) continue;
      try {
        const result = await callOpenAICompatible(provider, prompt);
        if (result.data) return { provider: result.provider, ...result.data };
      } catch (err) {
        console.warn(`[ai] ${provider.name} insights failed:`, err.message);
      }
    }
  }

  const pending = stats?.pendingActions ?? 0;
  return {
    provider: 'heuristic',
    headline: `Platform is operating with ${stats?.activeUsers ?? 0} active users and ${stats?.actionsVerified ?? 0} verified actions.`,
    risks: pending > 5 ? [`${pending} actions are waiting for manual review.`] : ['No major backlog detected.'],
    opportunities: [
      'Onboard more repair merchants to deepen the circular graph.',
      'Promote project allocation to increase restoration escrow.',
    ],
    recommendedActions: [
      pending > 0 ? 'Review pending actions in the admin queue.' : 'Monitor AI confidence thresholds.',
      'Check NDVI audits for at-risk restoration sites.',
    ],
    fraudWatch: `${stats?.flaggedActions ?? 0} action(s) currently carry fraud or risk flags.`,
  };
}
