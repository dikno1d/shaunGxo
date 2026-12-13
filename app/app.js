import {
  state,
  $,
  $$,
  esc,
  fmt,
  fmtVic,
  initials,
  roleLabel,
  icon,
  api,
  toast,
  navigate,
} from './lib.js';
import { buildDashboard } from './views/dashboard.js';
import { buildSubmit } from './views/submit.js';
import { buildMarketplace } from './views/marketplace.js';
import { buildProjects } from './views/projects.js';
import { buildLedger } from './views/ledger.js';
import { buildAdmin } from './views/admin.js';

const NAV = [
  { hash: '#/dashboard', label: 'Dashboard', icon: 'dashboard', title: 'Impact dashboard', sub: 'Your verified climate account' },
  { hash: '#/submit', label: 'Submit action', icon: 'camera', title: 'Submit an action', sub: 'AI verifies, then credits mint' },
  { hash: '#/marketplace', label: 'Marketplace', icon: 'store', title: 'Circular marketplace', sub: 'Repair, refill, reuse' },
  { hash: '#/projects', label: 'Restoration', icon: 'tree', title: 'Restoration vaults', sub: 'Satellite-audited NGO projects' },
  { hash: '#/ledger', label: 'Ledger', icon: 'ledger', title: 'VIC ledger', sub: 'Mint, redeem and allocate' },
];
const ADMIN_NAV = { hash: '#/admin', label: 'Admin panel', icon: 'admin', title: 'Admin control room', sub: 'Operate the platform' };

const META = {
  dashboard: { title: 'Impact dashboard', sub: 'Your verified climate account' },
  submit: { title: 'Submit an action', sub: 'AI verifies, then credits mint' },
  marketplace: { title: 'Circular marketplace', sub: 'Repair, refill, reuse' },
  projects: { title: 'Restoration vaults', sub: 'Satellite-audited NGO projects' },
  ledger: { title: 'VIC ledger', sub: 'Mint, redeem and allocate' },
  admin: { title: 'Admin control room', sub: 'Operate the platform' },
};

const BUILDERS = {
  dashboard: () => buildDashboard(),
  submit: (params) => buildSubmit(params),
  marketplace: (params) => buildMarketplace(params),
  projects: () => buildProjects(),
  ledger: () => buildLedger(),
  admin: () => buildAdmin(),
};

function parseRoute() {
  const raw = window.location.hash || '#/dashboard';
  const [pathPart, query = ''] = raw.split('?');
  const path = pathPart.replace(/^#\/?/, '').replace(/\/$/, '') || 'dashboard';
  return { path, params: new URLSearchParams(query) };
}

/* ---------------- Auth ---------------- */
async function renderAuth(mode = state.authMode) {
  state.authMode = mode;
  let stats = null;
  try {
    stats = await api('/public/stats', { token: false });
  } catch {
    stats = null;
  }
  const isRegister = mode === 'register';
  $('#app').innerHTML = `
    <div class="auth-wrap">
      <aside class="auth-hero">
        <div class="brand"><span class="logo">${icon('leaf')}</span> BioPulse Ledger</div>
        <div>
          <span class="pill plain">${icon('spark')} AI-verified · satellite-audited</span>
          <h1>Every action <span class="grad-text">verified.</span> Every tree <span class="grad-text">audited.</span></h1>
          <p class="lede">
            Turn repairs, refills, clean commutes, energy savings and waste rescues into Verified Impact Credits —
            then route real funding to restoration that satellites prove is alive.
          </p>
          <div class="hero-points">
            <div class="hero-point">${icon('camera')}<span>Multi-modal AI checks photos, bills and metadata against physics and fraud signals.</span></div>
            <div class="hero-point">${icon('recycle')}<span>Seven earning pathways reward reduction — never unnecessary shopping.</span></div>
            <div class="hero-point">${icon('globe')}<span>NGO payouts release only when vegetation indices confirm survival.</span></div>
          </div>
          <div class="auth-stats">
            <div class="stat"><b>${stats ? fmt(stats.co2eSaved, 1) : '—'}</b><span>kg CO₂e verified</span></div>
            <div class="stat"><b>${stats ? fmt(stats.actionsVerified) : '—'}</b><span>actions verified</span></div>
            <div class="stat"><b>${stats ? fmt(stats.projects) : '—'}</b><span>restoration sites</span></div>
          </div>
        </div>
        <div class="small faint">1 VIC = 1 kg CO₂e avoided · escrow-backed, never speculative.</div>
      </aside>
      <main class="auth-side">
        <div class="auth-card">
          <h2>${isRegister ? 'Create your account' : 'Welcome back'}</h2>
          <p class="muted small">${isRegister ? 'Join the verified circular economy in under a minute.' : 'Sign in to track impact, submit actions and redeem credits.'}</p>
          <div class="auth-tabs">
            <button data-mode="login" class="${!isRegister ? 'active' : ''}">Sign in</button>
            <button data-mode="register" class="${isRegister ? 'active' : ''}">Register</button>
          </div>
          <form class="auth-form" id="auth-form">
            ${isRegister ? `<div class="field"><label>Full name</label><input class="input" name="name" required placeholder="Aarav Sharma" /></div>` : ''}
            <div class="field"><label>Email</label><input class="input" name="email" type="email" required placeholder="you@example.com" autocomplete="email" /></div>
            <div class="field"><label>Password</label><input class="input" name="password" type="password" required minlength="8" placeholder="At least 8 characters" autocomplete="${isRegister ? 'new-password' : 'current-password'}" /></div>
            ${isRegister ? `<div class="field"><label>Account type</label>
              <select class="select" name="role">
                <option value="user">Citizen — earn and redeem credits</option>
                <option value="merchant">Circular merchant — repair / refill / resale</option>
                <option value="ngo">NGO partner — restoration projects</option>
              </select></div>` : ''}
            <div class="auth-error" id="auth-error"></div>
            <button class="btn primary block" type="submit" id="auth-submit">${isRegister ? 'Create account' : 'Sign in'}</button>
          </form>
          <div class="demo-box">
            <b>Demo accounts</b><br />
            Citizen: demo@biopulse.earth / Demo@123<br />
            Admin: admin@biopulse.earth / Admin@123<br />
            <button type="button" id="demo-user">Fill citizen demo</button>
            <span class="faint"> · </span>
            <button type="button" id="demo-admin">Fill admin demo</button>
          </div>
        </div>
      </main>
    </div>`;

  $$('[data-mode]').forEach((btn) => btn.addEventListener('click', () => renderAuth(btn.dataset.mode)));
  const form = $('#auth-form');
  const errorEl = $('#auth-error');
  const submit = $('#auth-submit');
  const fill = (email, password) => {
    form.email.value = email;
    form.password.value = password;
    form.requestSubmit();
  };
  $('#demo-user')?.addEventListener('click', () => fill('demo@biopulse.earth', 'Demo@123'));
  $('#demo-admin')?.addEventListener('click', () => fill('admin@biopulse.earth', 'Admin@123'));

  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    errorEl.textContent = '';
    const payload = Object.fromEntries(new FormData(form).entries());
    submit.disabled = true;
    submit.textContent = isRegister ? 'Creating…' : 'Signing in…';
    try {
      const data = await api(isRegister ? '/auth/register' : '/auth/login', {
        method: 'POST',
        body: payload,
        token: false,
      });
      localStorage.setItem('bp_token', data.token);
      state.user = data.user;
      try {
        state.config = await api('/auth/config', { token: false });
      } catch {
        state.config = null;
      }
      toast('Welcome, ' + data.user.name.split(' ')[0], 'success');
      navigate('#/dashboard');
    } catch (err) {
      errorEl.textContent = err.message;
      submit.disabled = false;
      submit.textContent = isRegister ? 'Create account' : 'Sign in';
    }
  });
}

/* ---------------- Shell ---------------- */
function renderShell(content, path) {
  const meta = META[path] || META.dashboard;
  const isAdmin = state.user?.role === 'admin';
  const navLink = (n) =>
    `<a href="${n.hash}" class="${path === n.hash.replace('#/', '') ? 'active' : ''}">${icon(n.icon)}<span>${n.label}</span></a>`;
  const user = state.user || {};
  $('#app').innerHTML = `
    <div class="shell">
      <aside class="sidebar" id="sidebar">
        <a href="#/dashboard" class="brand"><span class="logo">${icon('leaf')}</span> BioPulse</a>
        <div class="nav">
          <div class="nav-label">Platform</div>
          ${NAV.map(navLink).join('')}
          ${isAdmin ? `<div class="nav-label">Operations</div>${navLink(ADMIN_NAV)}` : ''}
        </div>
        <div class="spacer"></div>
        <div class="balance-card">
          <div class="label">VIC balance</div>
          <div class="value"><span data-balance>${fmtVic(user.vicsBalance)}</span></div>
          <div class="sub">${fmt(user.totalCo2eSaved, 1)} kg CO₂e saved</div>
        </div>
        <div class="user-chip">
          <div class="avatar">${esc(initials(user.name))}</div>
          <div style="flex:1;min-width:0">
            <div class="u-name">${esc(user.name)}</div>
            <div class="u-role">${esc(roleLabel(user.role))}</div>
          </div>
          <button class="icon-btn" id="logout-btn" title="Sign out">${icon('logout')}</button>
        </div>
      </aside>
      <div class="main">
        <header class="topbar">
          <button class="icon-btn hamburger" id="menu-btn">${icon('menu')}</button>
          <div>
            <div class="crumb">${esc(meta.sub)}</div>
            <h1>${esc(meta.title)}</h1>
          </div>
          <div class="grow"></div>
          <span class="balance-chip">${icon('bolt')} <span data-balance>${fmtVic(user.vicsBalance)}</span> VIC</span>
          <div class="avatar" title="${esc(user.email)}">${esc(initials(user.name))}</div>
        </header>
        <div class="view" id="view">${content}</div>
      </div>
      <nav class="mobile-nav">
        ${NAV.slice(0, 4).map(navLink).join('')}
        ${isAdmin ? navLink(ADMIN_NAV) : navLink(NAV[4])}
      </nav>
    </div>`;
  $('#logout-btn')?.addEventListener('click', () => import('./lib.js').then((m) => m.logout()));
  $('#menu-btn')?.addEventListener('click', () => $('#sidebar')?.classList.toggle('open'));
  $$('.sidebar .nav a, .mobile-nav a').forEach((a) =>
    a.addEventListener('click', () => $('#sidebar')?.classList.remove('open'))
  );
}

function errorView(err) {
  renderShell(
    `<div class="card" style="text-align:center;display:grid;gap:12px;justify-items:center;padding:48px">
      <div style="width:52px;height:52px;border-radius:14px;display:grid;place-items:center;background:rgba(248,113,113,.12);color:#fca5a5">${icon('alert')}</div>
      <h2>Something went wrong</h2>
      <p class="muted small">${esc(err.message || 'Unable to load this view.')}</p>
      <button class="btn" id="retry">${icon('refresh')} Retry</button>
    </div>`,
    'dashboard'
  );
  $('#retry')?.addEventListener('click', () => route());
}

/* ---------------- Router ---------------- */
async function route() {
  const { path, params } = parseRoute();
  if (!state.user) {
    if (path === 'register') return renderAuth('register');
    if (path !== 'login') window.location.hash = '#/login';
    return renderAuth('login');
  }
  if (path === 'login' || path === 'register') {
    window.location.hash = '#/dashboard';
    return;
  }
  if (!state.config) {
    try {
      state.config = await api('/auth/config', { token: false });
    } catch {
      /* ignore */
    }
  }
  try {
    const builder = BUILDERS[path] || BUILDERS.dashboard;
    const root = document.getElementById('app');
    if (root) root.innerHTML = '<div style="min-height:100vh;display:grid;place-items:center"><div class="spinner"></div></div>';
    const view = await builder(params);
    renderShell(view.html, path);
    if (typeof view.bind === 'function') await view.bind(document.getElementById('view'));
    window.scrollTo({ top: 0, behavior: 'instant' });
  } catch (err) {
    console.error(err);
    errorView(err);
  }
}

/* ---------------- Boot ---------------- */
async function boot() {
  window.__bpRefresh = route;
  window.addEventListener('hashchange', route);
  const token = localStorage.getItem('bp_token');
  if (token) {
    try {
      const { user } = await api('/auth/me');
      state.user = user;
    } catch {
      localStorage.removeItem('bp_token');
    }
  }
  try {
    state.config = await api('/auth/config', { token: false });
  } catch {
    state.config = null;
  }
  if (!window.location.hash) window.location.hash = state.user ? '#/dashboard' : '#/login';
  await route();

  if ('serviceWorker' in navigator) {
    navigator.serviceWorker.register('/sw.js').catch(() => {});
  }
}

boot();
