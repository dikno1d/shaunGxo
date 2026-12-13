import { config } from './config.js';
import { parseDataUrl, round } from './util.js';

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
  return `You are the Shaun Proof-of-Action verifier. Assess whether the submitted evidence plausibly supports the user's claimed climate action.

CLAIMED PATHWAY ${pathway}: ${info}

USER DESCRIPTION:
${description || '(none)'}

SUBMITTED METADATA (JSON):
${JSON.stringify(metadata || {}, null, 2)}

Return ONLY valid JSON with this exact shape:
{
  "matchesPathway": true,
  "pathwayDetected": ${pathway},
  "confidence": 0.0,
  "observations": ["short factual observations about the evidence"],
  "riskFlags": ["e.g. no_image, vague_description, implausible_values, possible_recycled_image, ocr_unreadable, mismatch"],
  "suggestedCategory": "short category label",
  "humanReviewNeeded": false
}

Rules:
- Be skeptical: if the image or metadata does not actually evidence the claimed action, set matchesPathway=false and lower confidence.
- confidence is your honest probability that the action is genuine and matches the pathway (0 to 1).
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
          'You are a strict climate-action fraud analyst. Respond with valid JSON only. Never fabricate measurements.',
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
  const status = Number(String(err?.message || '').match(/\b(401|403|404)\b/)?.[1] || 0);
  const ms = status ? VISION_AUTH_BAD_MS : VISION_BAD_MS;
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
  const gemini = rest.filter((c) => c.kind === 'gemini');
  const others = rest.filter((c) => c.kind !== 'gemini');

  const fromGemini = await raceVision(gemini, 12000);
  if (fromGemini) return fromGemini;

  return raceVision(others, 18000);
}

function heuristicVerdict({ pathway, description, metadata, image, flags }) {
  const words = String(description || '').trim().split(/\s+/).filter(Boolean).length;
  const risks = [...flags];
  let confidence = 0.5;
  if (words >= 8) confidence += 0.1;
  if (words >= 20) confidence += 0.06;
  if (image) confidence += 0.12;
  else risks.push('no_image');
  if (pathway === 3 && Number(metadata?.distanceKm) > 0) confidence += 0.08;
  if (pathway === 4 && Number(metadata?.billDeltaKwh) > 0) confidence += 0.08;
  if (pathway === 6 && Number(metadata?.foodKg) > 0) confidence += 0.08;
  if (pathway === 7 && Number(metadata?.weightKg) > 0) confidence += 0.08;
  if (words < 5) risks.push('vague_description');
  const imageUnverified = risks.includes('image_unverified');
  confidence = Math.min(confidence, imageUnverified ? 0.45 : image ? 0.86 : 0.62);
  return {
    matchesPathway: true,
    pathwayDetected: pathway,
    confidence: round(confidence, 2),
    observations: [
      imageUnverified
        ? 'Heuristic assessment only - no vision model could read the attached photo.'
        : 'Heuristic assessment only - no external model configured.',
    ],
    riskFlags: [...new Set(risks)],
    suggestedCategory: String(metadata?.category || metadata?.mode || metadata?.material || pathway),
    humanReviewNeeded: imageUnverified || confidence < config.aiConfidenceThreshold,
  };
}

function normalizeVerdict(data, provider, extraFlags) {
  const riskFlags = [...new Set([...(Array.isArray(data.riskFlags) ? data.riskFlags : []), ...extraFlags])]
    .map((f) => String(f).slice(0, 60))
    .slice(0, 10);
  const confidence = Math.max(0, Math.min(1, Number(data.confidence) || 0));
  return {
    provider,
    matchesPathway: data.matchesPathway !== false,
    pathwayDetected: Number(data.pathwayDetected) || null,
    confidence: round(confidence, 2),
    observations: (Array.isArray(data.observations) ? data.observations : [])
      .map((o) => String(o).slice(0, 220))
      .slice(0, 4),
    riskFlags,
    suggestedCategory: String(data.suggestedCategory || '').slice(0, 60),
    humanReviewNeeded: Boolean(data.humanReviewNeeded) || confidence < config.aiConfidenceThreshold,
  };
}

export async function verifyAction(input) {
  const flags = [];

  if (config.aiEnabled && input.image) {
    const result = await tryVisionVerification(input);
    if (result) return normalizeVerdict(result.data, result.provider, flags);
    flags.push('image_unverified');
  }

  const prompt = verificationPrompt(input);

  if (config.aiEnabled) {
    for (const provider of PROVIDERS) {
      if (!provider.key()) continue;
      try {
        const note = input.image
          ? `${prompt}\n\nNote: the user attached an image but this text model cannot see it. Be conservative and flag "image_unverified".`
          : prompt;
        const result = await callOpenAICompatible(provider, note);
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
