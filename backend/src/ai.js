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
  return `You are the BioPulse Ledger Proof-of-Action verifier. Assess whether the submitted evidence plausibly supports the user's claimed climate action.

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

async function callGemini({ prompt, image }) {
  if (!config.geminiKey) throw new Error('Gemini not configured');
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(
    config.geminiModel
  )}:generateContent?key=${encodeURIComponent(config.geminiKey)}`;
  const parts = [{ text: prompt }];
  const parsed = parseDataUrl(image);
  if (parsed) parts.push({ inline_data: { mime_type: parsed.mimeType, data: parsed.data } });
  const res = await fetchWithTimeout(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      contents: [{ role: 'user', parts }],
      generationConfig: {
        temperature: 0.15,
        maxOutputTokens: 900,
        responseMimeType: 'application/json',
      },
    }),
  });
  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    throw new Error(`Gemini ${res.status}: ${errText.slice(0, 160)}`);
  }
  const json = await res.json();
  const text =
    json?.candidates?.[0]?.content?.parts?.map((p) => p.text).filter(Boolean).join('\n') || '';
  return { data: extractJson(text), raw: text, provider: 'gemini' };
}

const PROVIDERS = [
  {
    id: 'deepseek',
    name: 'DeepSeek',
    key: () => config.deepseekKey,
    baseUrl: () => config.deepseekBaseUrl,
    model: () => config.deepseekModel,
  },
  {
    id: 'openrouter',
    name: 'OpenRouter',
    key: () => config.openrouterKey,
    baseUrl: () => config.openrouterBaseUrl,
    model: () => config.openrouterModel,
    extraHeaders: { 'HTTP-Referer': 'https://biopulse.ledger', 'X-Title': 'BioPulse Ledger' },
  },
  {
    id: 'nvidia',
    name: 'NVIDIA NIM',
    key: () => config.nvidiaKey,
    baseUrl: () => config.nvidiaBaseUrl,
    model: () => config.nvidiaModel,
  },
  {
    id: 'zhipu',
    name: 'Zhipu GLM',
    key: () => config.zhipuKey,
    baseUrl: () => config.zhipuBaseUrl,
    model: () => config.zhipuModel,
  },
];

export function configuredProviders() {
  return PROVIDERS.filter((p) => Boolean(p.key())).map((p) => p.id);
}

async function callOpenAICompatible(provider, prompt, { json = true } = {}) {
  const body = {
    model: provider.model(),
    temperature: 0.15,
    max_tokens: 900,
    messages: [
      {
        role: 'system',
        content:
          'You are a strict climate-action fraud analyst. Respond with valid JSON only. Never fabricate measurements.',
      },
      { role: 'user', content: prompt },
    ],
  };
  if (json) body.response_format = { type: 'json_object' };

  const doCall = async (includeFormat) => {
    const payload = { ...body };
    if (!includeFormat) delete payload.response_format;
    return fetchWithTimeout(`${provider.baseUrl()}/chat/completions`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${provider.key()}`,
        ...(provider.extraHeaders || {}),
      },
      body: JSON.stringify(payload),
    });
  };

  let res = await doCall(true);
  if (!res.ok && json) res = await doCall(false);
  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    throw new Error(`${provider.name} ${res.status}: ${errText.slice(0, 160)}`);
  }
  const data = await res.json();
  const text = data?.choices?.[0]?.message?.content || '';
  return { data: extractJson(text), raw: text, provider: provider.id };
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
  confidence = Math.min(confidence, image ? 0.86 : 0.62);
  return {
    matchesPathway: true,
    pathwayDetected: pathway,
    confidence: round(confidence, 2),
    observations: ['Heuristic assessment only — no external model configured.'],
    riskFlags: [...new Set(risks)],
    suggestedCategory: String(metadata?.category || metadata?.mode || metadata?.material || pathway),
    humanReviewNeeded: confidence < config.aiConfidenceThreshold,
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
  const prompt = verificationPrompt(input);

  if (config.aiEnabled) {
    if (config.geminiKey && input.image) {
      try {
        const result = await callGemini({ prompt, image: input.image });
        if (result.data && typeof result.data.confidence === 'number') {
          return normalizeVerdict(result.data, result.provider, flags);
        }
      } catch (err) {
        console.warn('[ai] Gemini verification failed:', err.message);
        flags.push('gemini_unavailable');
      }
    }

    for (const provider of PROVIDERS) {
      if (!provider.key()) continue;
      try {
        const note = input.image
          ? `${prompt}\n\nNote: the user attached an image but this text model cannot see it. Be conservative and flag "image_unverified".`
          : prompt;
        const result = await callOpenAICompatible(provider, note);
        if (result.data && typeof result.data.confidence === 'number') {
          if (input.image) flags.push('image_unverified');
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
  const prompt = `Analyze this BioPulse Ledger platform snapshot and produce a concise operational briefing.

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
