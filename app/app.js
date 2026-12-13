import { state, $, $$, esc, fmt, icon, api, toast } from './lib.js';
import { buildAdmin } from './views/admin.js';

/* BioPulse operator console. Members use the mobile app; this PWA is admin-only. */

const META = { admin: { title: 'Operator control room', sub: 'Company operations' } };

function parseRoute() {
  const raw = window.location.hash || '#/admin';
  const [pathPart, query = ''] = raw.split('?');
  const path = pathPart.replace(/^#\/?/, '').replace(/\/$/, '') || 'admin';
  return { path, params: new URLSearchParams(query) };
}

/* ---------------- Operator sign-in ---------------- */
async function renderAuth(notice = '') {
  let stats = null;
  try {
    stats = await api('/public/stats', { token: false });
  } catch {
    stats = null;
  }
  $('#app').innerHTML = `
    <div class="auth-wrap">
      <aside class="auth-hero">
        <div class="brand"><span class="logo">${icon('admin')}</span> BioPulse Operator</div>
        <div>
          <span class="pill plain">${icon('spark')} Company console - admin access only</span>
          <h1>Run the ledger.<br /><span class="grad-text">Protect the mission.</span></h1>
          <p class="lede">
            The operator control room manages members, KYC, account bans, payouts, products,
            verification and token circulation. Member accounts sign in on the BioPulse mobile app.
          </p>
          <div class="hero-points">
            <div class="hero-point">${icon('users')}<span>Review new signups, logins, bans and account restrictions.</span></div>
            <div class="hero-point">${icon('money')}<span>Issue member payouts and add products members claim in the app.</span></div>
            <div class="hero-point">${icon('bolt')}<span>Track VIC minted, redeemed, allocated and circulating.</span></div>
          </div>
          <div class="auth-stats">
            <div class="stat"><b>${stats ? fmt(stats.co2eSaved, 1) : '-'}</b><span>kg CO2e verified</span></div>
            <div class="stat"><b>${stats ? fmt(stats.actionsVerified) : '-'}</b><span>actions verified</span></div>
            <div class="stat"><b>${stats ? fmt(stats.projects) : '-'}</b><span>restoration sites</span></div>
          </div>
        </div>
        <div class="small faint">Operators only. Members: use the BioPulse mobile app.</div>
      </aside>
      <main class="auth-side">
        <div class="auth-card">
          <h2>Operator sign-in</h2>
          <p class="muted small">This portal is restricted to BioPulse company administrators. User and merchant accounts are not accepted.</p>
          <form class="auth-form" id="auth-form">
            <div class="field"><label>Company email</label><input class="input" name="email" type="email" required placeholder="admin@biopulse.earth" autocomplete="email" /></div>
            <div class="field"><label>Password</label><input class="input" name="password" type="password" required minlength="8" placeholder="At least 8 characters" autocomplete="current-password" /></div>
            <div class="auth-error" id="auth-error">${esc(notice)}</div>
            <button class="btn primary block" type="submit" id="auth-submit">Enter control room</button>
          </form>
          <div class="demo-box">
            <b>Operator demo</b><br />
            admin@biopulse.earth / Admin@123<br />
            <button type="button" id="demo-admin">Fill operator demo</button>
          </div>
          <p class="small faint" style="margin-top:14px">Members create accounts and sign in on the mobile app.</p>
        </div>
      </main>
    </div>`;

  const form = $('#auth-form');
  const errorEl = $('#auth-error');
  const submit = $('#auth-submit');
  $('#demo-admin')?.addEventListener('click', () => {
    form.email.value = 'admin@biopulse.earth';
    form.password.value = 'Admin@123';
    form.requestSubmit();
  });

  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    errorEl.textContent = '';
    const payload = Object.fromEntries(new FormData(form).entries());
    payload.scope = 'admin';
    payload.source = 'console';
    submit.disabled = true;
    submit.textContent = 'Verifying operator...';
    try {
      const data = await api('/auth/login', { method: 'POST', body: payload, token: false });
      if (data.user?.role !== 'admin') {
        throw new Error('This portal is for BioPulse operators only.');
      }
      localStorage.setItem('bp_token', data.token);
      state.user = data.user;
      try {
        state.config = await api('/auth/config', { token: false });
      } catch {
        state.config = null;
      }
      toast('Welcome, ' + data.user.name.split(' ')[0], 'success');
      window.location.hash = '#/admin';
    } catch (err) {
      errorEl.textContent = err.message;
      submit.disabled = false;
      submit.textContent = 'Enter control room';
    }
  });
}

/* ---------------- Shell ---------------- */
function renderShell(content, path) {
  const meta = META[path] || META.admin;
  const user = state.user || {};
  $('#app').innerHTML = `
    <div class="shell">
      <aside class="sidebar" id="sidebar">
        <a href="#/admin" class="brand"><span class="logo">${icon('admin')}</span> BioPulse</a>
        <div class="nav">
          <div class="nav-label">Company console</div>
          <a href="#/admin" class="active">${icon('admin')}<span>Control room</span></a>
        </div>
        <div class="spacer"></div>
        <div class="balance-card">
          <div class="label">Access level</div>
          <div class="value" style="font-size:20px">Operator</div>
          <div class="sub">${icon('admin')} Admin-only portal</div>
        </div>
        <div class="user-chip">
          <div class="avatar">${esc((user.name || 'O').slice(0, 2).toUpperCase())}</div>
          <div style="flex:1;min-width:0">
            <div class="u-name">${esc(user.name || 'Operator')}</div>
            <div class="u-role">Company administrator</div>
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
          <span class="pill plain small">${icon('admin')} Admin only</span>
          <div class="avatar" title="${esc(user.email || '')}">${esc((user.name || 'O').slice(0, 2).toUpperCase())}</div>
        </header>
        <div class="view" id="view">${content}</div>
      </div>
      <nav class="mobile-nav">
        <a href="#/admin" class="active">${icon('admin')}<span>Control room</span></a>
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
    'admin'
  );
  $('#retry')?.addEventListener('click', () => route());
}

/* ---------------- Router ---------------- */
async function route() {
  const { path } = parseRoute();
  if (!state.user) {
    if (path !== 'login') window.location.hash = '#/login';
    return renderAuth();
  }
  if (state.user.role !== 'admin') {
    localStorage.removeItem('bp_token');
    state.user = null;
    return renderAuth('Only company administrators can use this portal.');
  }
  if (path !== 'admin') {
    window.location.hash = '#/admin';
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
    const root = document.getElementById('app');
    if (root) root.innerHTML = '<div style="min-height:100vh;display:grid;place-items:center"><div class="spinner"></div></div>';
    const view = await buildAdmin();
    renderShell(view.html, 'admin');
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
      if (user.role === 'admin') state.user = user;
      else localStorage.removeItem('bp_token');
    } catch {
      localStorage.removeItem('bp_token');
    }
  }
  try {
    state.config = await api('/auth/config', { token: false });
  } catch {
    state.config = null;
  }
  if (!window.location.hash) window.location.hash = state.user ? '#/admin' : '#/login';
  await route();

  if ('serviceWorker' in navigator) {
    navigator.serviceWorker.register('/sw.js').catch(() => {});
  }
}

boot();
