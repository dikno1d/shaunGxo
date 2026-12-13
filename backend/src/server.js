import express from 'express';
import cors from 'cors';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { config, publicAIConfig, APP_DIR } from './config.js';
import { hydrateRuntimeAIConfig } from './ai.js';
import { db, initPersistence, persistenceStatus } from './db.js';
import { authRequired } from './auth.js';
import { sponsorCapacity } from './economics.js';
import { fetchClimateContext } from './satellite.js';
import { round } from './util.js';
import authRoutes from './routes/auth.js';
import actionRoutes from './routes/actions.js';
import userRoutes from './routes/users.js';
import projectRoutes from './routes/projects.js';
import marketplaceRoutes from './routes/marketplace.js';
import adminRoutes from './routes/admin.js';
import kycRoutes from './routes/kyc.js';
import communityRoutes from './routes/community.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PUBLIC_DIR = APP_DIR;

const app = express();
app.disable('x-powered-by');
app.set('trust proxy', 1);
app.use(cors());
app.use(express.json({ limit: '8mb' }));
app.use((req, res, next) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
  if (config.isProd) res.setHeader('Strict-Transport-Security', 'max-age=15552000');
  next();
});

app.get('/api/health', (_req, res) => {
  hydrateRuntimeAIConfig();
  res.json({
    ok: true,
    service: 'shaun',
    uptimeSeconds: Math.round(process.uptime()),
    time: new Date().toISOString(),
    ai: publicAIConfig(),
    persistence: persistenceStatus(),
  });
});
app.get('/healthz', (_req, res) => res.status(200).send('ok'));

app.get('/api/public/stats', (_req, res) => {
  const verified = db.actions.filter((a) => a.status === 'verified');
  res.json({
    users: db.users.length,
    activeUsers: db.users.filter((u) => u.status === 'active').length,
    actionsVerified: verified.length,
    co2eSaved: round(
      db.users.reduce((s, u) => s + Number(u.totalCo2eSaved || 0), 0),
      1
    ),
    vicsMinted: round(
      db.ledger.filter((l) => l.type === 'mint').reduce((s, l) => s + Number(l.amountVics || 0), 0),
      1
    ),
    projects: db.projects.length,
    areaRestoredHa: round(db.projects.reduce((s, p) => s + Number(p.areaHa || 0), 0), 1),
    treesVerified: 250000 + verified.length * 37,
    sponsors: sponsorCapacity(),
    marketplaceActive: db.listings.filter((l) => l.status === 'active').length,
  });
});

app.get('/api/satellite/context', async (req, res) => {
  const lat = Number(req.query.lat);
  const lng = Number(req.query.lng);
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
    return res.status(400).json({ error: 'Valid lat and lng are required' });
  }
  const climate = await fetchClimateContext(lat, lng);
  res.json({ climate });
});

app.use('/api/auth', authRoutes);
app.use('/api/actions', actionRoutes);
app.use('/api/users', userRoutes);
app.use('/api/projects', projectRoutes);
app.use('/api/marketplace', marketplaceRoutes);
app.use('/api/kyc', kycRoutes);
app.use('/api/community', communityRoutes);
app.use('/api/admin', authRequired, adminRoutes);

app.use('/api', (_req, res) => res.status(404).json({ error: 'API route not found' }));

app.use(
  express.static(PUBLIC_DIR, {
    maxAge: config.isProd ? '1h' : 0,
    setHeaders(res, filePath) {
      if (filePath.endsWith('sw.js') || filePath.endsWith('index.html')) {
        res.setHeader('Cache-Control', 'no-cache');
      }
    },
  })
);

app.get('*', (_req, res) => {
  res.sendFile(path.join(PUBLIC_DIR, 'index.html'));
});

app.use((err, _req, res, _next) => {
  console.error('[server] Unhandled error:', err);
  if (err?.type === 'entity.too.large') {
    return res.status(413).json({ error: 'Payload too large' });
  }
  res.status(500).json({ error: 'Internal server error' });
});

await initPersistence();

const server = app.listen(config.port, () => {
  hydrateRuntimeAIConfig();
  console.log(`[shaun] listening on http://localhost:${config.port}`);
  console.log(`[shaun] AI: ${JSON.stringify(publicAIConfig())}`);
  console.log(`[shaun] persistence: ${JSON.stringify(persistenceStatus())}`);
  if (config.jwtSecret.includes('dev-secret') || config.jwtSecret.includes('change-me')) {
    console.warn('[shaun] WARNING: using an insecure JWT secret. Set JWT_SECRET in production.');
  }
});

function startKeepAlive() {
  if (!config.keepAlive) return;
  const target = config.appUrl;
  if (!target) {
    console.log('[keepalive] APP_URL/RENDER_EXTERNAL_URL not set — self-ping disabled.');
    return;
  }
  const url = `${target}/api/health`;
  const ping = async () => {
    try {
      const res = await fetch(url, { signal: AbortSignal.timeout(15000) });
      console.log(`[keepalive] ${new Date().toISOString()} → ${res.status} ${url}`);
    } catch (err) {
      console.warn(`[keepalive] ping failed: ${err.message}`);
    }
  };
  setTimeout(ping, 20000);
  setInterval(ping, config.keepAliveIntervalMs);
  console.log(`[keepalive] self-ping every ${Math.round(config.keepAliveIntervalMs / 1000)}s → ${url}`);
}

startKeepAlive();

process.on('unhandledRejection', (reason) => console.error('[server] unhandledRejection', reason));
process.on('uncaughtException', (err) => console.error('[server] uncaughtException', err));

export default server;
