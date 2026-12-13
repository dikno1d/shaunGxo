import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
export const ROOT_DIR = path.resolve(__dirname, '..');
export const REPO_ROOT = path.resolve(ROOT_DIR, '..');
export const APP_DIR = path.resolve(REPO_ROOT, 'app');

function parseEnvFile(file) {
  if (!fs.existsSync(file)) return;
  const raw = fs.readFileSync(file, 'utf8');
  for (const line of raw.split(/\r?\n/)) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith('#')) continue;
    const eq = trimmed.indexOf('=');
    if (eq === -1) continue;
    const key = trimmed.slice(0, eq).trim();
    let value = trimmed.slice(eq + 1).trim();
    if (
      (value.startsWith('"') && value.endsWith('"')) ||
      (value.startsWith("'") && value.endsWith("'"))
    ) {
      value = value.slice(1, -1);
    }
    if (process.env[key] === undefined) process.env[key] = value;
  }
}

// Precedence: real process env > backend/.env > envcrediantials/.env > repo/.env
[
  path.join(ROOT_DIR, '.env'),
  path.join(REPO_ROOT, 'envcrediantials', '.env'),
  path.join(REPO_ROOT, '.env'),
].forEach(parseEnvFile);

const num = (v, fallback) => {
  const n = Number(v);
  return Number.isFinite(n) ? n : fallback;
};

const bool = (v, fallback = false) => {
  if (v === undefined || v === null || v === '') return fallback;
  return ['1', 'true', 'yes', 'on'].includes(String(v).toLowerCase());
};

const modelList = (single, many, fallback) => {
  const direct = String(single || '').trim();
  const rest = String(many || '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  const all = [...new Set([...(direct ? [direct] : []), ...rest])];
  return all.length ? all : [fallback];
};

export const config = {
  port: num(process.env.PORT, 3000),
  nodeEnv: process.env.NODE_ENV || 'development',
  isProd: process.env.NODE_ENV === 'production',
  clientOrigin: process.env.CLIENT_ORIGIN || '',
  jwtSecret: process.env.JWT_SECRET || 'shaun-dev-secret-change-me',
  adminEmail: (process.env.ADMIN_EMAIL || 'admin@biopulse.earth').toLowerCase(),
  adminPassword: process.env.ADMIN_PASSWORD || 'Admin@123',
  appUrl: (process.env.APP_URL || process.env.RENDER_EXTERNAL_URL || '').replace(/\/$/, ''),

  mongodbUri: process.env.MONGODB_URI || '',
  mongodbDb: process.env.MONGODB_DB || 'biopulse',

  geminiKey: process.env.GEMINI_API_KEY || '',
  geminiModels: modelList(process.env.GEMINI_MODEL, process.env.GEMINI_MODELS, 'gemini-2.0-flash'),
  geminiModel: modelList(process.env.GEMINI_MODEL, process.env.GEMINI_MODELS, 'gemini-2.0-flash')[0],
  deepseekKey: process.env.DEEPSEEK_API_KEY || '',
  deepseekModels: modelList(process.env.DEEPSEEK_MODEL, process.env.DEEPSEEK_MODELS, 'deepseek-chat'),
  deepseekModel: modelList(process.env.DEEPSEEK_MODEL, process.env.DEEPSEEK_MODELS, 'deepseek-chat')[0],
  deepseekBaseUrl: (process.env.DEEPSEEK_BASE_URL || 'https://api.deepseek.com').replace(/\/$/, ''),
  openrouterKey: process.env.OPENROUTER_API_KEY || '',
  openrouterModels: modelList(process.env.OPENROUTER_MODEL, process.env.OPENROUTER_MODELS, 'openrouter/auto'),
  openrouterModel: modelList(process.env.OPENROUTER_MODEL, process.env.OPENROUTER_MODELS, 'openrouter/auto')[0],
  openrouterBaseUrl: (process.env.OPENROUTER_BASE_URL || 'https://openrouter.ai/api/v1').replace(/\/$/, ''),
  nvidiaKey: process.env.NVIDIA_API_KEY || '',
  nvidiaModels: modelList(process.env.NVIDIA_MODEL, process.env.NVIDIA_MODELS, 'meta/llama-3.1-70b-instruct'),
  nvidiaModel: modelList(process.env.NVIDIA_MODEL, process.env.NVIDIA_MODELS, 'meta/llama-3.1-70b-instruct')[0],
  nvidiaBaseUrl: (process.env.NVIDIA_BASE_URL || 'https://integrate.api.nvidia.com/v1').replace(/\/$/, ''),
  zhipuKey: process.env.ZHIPU_API_KEY || '',
  zhipuModels: modelList(process.env.ZHIPU_MODEL, process.env.ZHIPU_MODELS, 'glm-4-flash'),
  zhipuModel: modelList(process.env.ZHIPU_MODEL, process.env.ZHIPU_MODELS, 'glm-4-flash')[0],
  zhipuBaseUrl: (process.env.ZHIPU_BASE_URL || 'https://open.bigmodel.cn/api/paas/v4').replace(/\/$/, ''),
  aiEnabled: bool(process.env.AI_ENABLED, true),
  aiTimeoutMs: num(process.env.AI_TIMEOUT_MS, 25000),
  aiConfidenceThreshold: num(process.env.AI_CONFIDENCE_THRESHOLD, 0.6),

  protocolFeePct: num(process.env.PROTOCOL_FEE_PCT, 5),
  merchantCommissionPct: num(process.env.MERCHANT_COMMISSION_PCT, 4),
  vicsPerKg: num(process.env.VICS_PER_KG_CO2E, 1),
  keepAlive: bool(process.env.KEEP_ALIVE, true),
  keepAliveIntervalMs: num(process.env.KEEP_ALIVE_INTERVAL_MS, 13 * 60 * 1000),
  dataDir: path.resolve(ROOT_DIR, process.env.DATA_DIR || 'data'),
};

export function publicAIConfig() {
  return {
    aiEnabled: config.aiEnabled,
    geminiConfigured: Boolean(config.geminiKey),
    deepseekConfigured: Boolean(config.deepseekKey),
    openrouterConfigured: Boolean(config.openrouterKey),
    nvidiaConfigured: Boolean(config.nvidiaKey),
    zhipuConfigured: Boolean(config.zhipuKey),
    geminiModel: config.geminiModel,
    geminiModels: config.geminiModels,
    deepseekModel: config.deepseekModel,
    openrouterModel: config.openrouterModel,
    openrouterModels: config.openrouterModels,
    nvidiaModel: config.nvidiaModel,
    nvidiaModels: config.nvidiaModels,
    zhipuModel: config.zhipuModel,
    zhipuModels: config.zhipuModels,
    confidenceThreshold: config.aiConfidenceThreshold,
    providers: {
      vision: [
        config.geminiKey && 'gemini',
        config.nvidiaKey && 'nvidia',
        config.openrouterKey && 'openrouter',
        config.zhipuKey && 'zhipu',
      ].filter(Boolean),
      reasoning: [
        config.deepseekKey && 'deepseek',
        config.openrouterKey && 'openrouter',
        config.nvidiaKey && 'nvidia',
        config.zhipuKey && 'zhipu',
      ].filter(Boolean),
    },
  };
}
