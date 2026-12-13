import {
  state,
  $,
  $$,
  esc,
  fmt,
  fmtVic,
  timeAgo,
  icon,
  api,
  toast,
  pathways,
  pathway,
  statusPill,
  roleLabel,
  iconForPathway,
  drawLine,
  refreshView,
} from '../lib.js';

const TABS = [
  ['overview', 'Overview'],
  ['actions', 'Action queue'],
  ['kyc', 'KYC queue'],
  ['signups', 'Signups'],
  ['logins', 'Logins'],
  ['users', 'Users & bans'],
  ['payouts', 'Payouts'],
  ['tokens', 'Token flow'],
  ['products', 'Products'],
  ['community', 'Community'],
  ['projects', 'Projects'],
  ['sponsors', 'Sponsors'],
  ['settings', 'Settings'],
  ['insights', 'AI insights'],
  ['audit', 'Audit log'],
];

export async function buildAdmin() {
  if (state.user.role !== 'admin') {
    return {
      html: `<div class="card" style="text-align:center;padding:48px">
        <h2>Admin access required</h2>
        <p class="muted small">Sign in with an admin account to open the control room.</p>
      </div>`,
      bind() {},
    };
  }
  const active = state.adminTab;
  const html = `
    <div class="page-head">
      <div><h1>Admin control room</h1><p class="sub">Full operational control over verification, escrow, sponsors and settings.</p></div>
      <div class="row" style="flex:0 1 auto">
        <button class="btn ghost small" id="refresh-admin">${icon('refresh')} Refresh</button>
        <a class="btn ghost small" href="/api/admin/export" target="_blank" rel="noopener">${icon('ledger')} Export</a>
      </div>
    </div>
    <div class="admin-tabs">
      ${TABS.map(([id, label]) => `<button class="admin-tab ${active === id ? 'active' : ''}" data-tab="${id}">${label}</button>`).join('')}
    </div>
    <div id="admin-content"><div class="card"><div class="skeleton" style="height:120px"></div></div></div>`;

  return {
    html,
    async bind(root) {
      $$('[data-tab]', root).forEach((btn) =>
        btn.addEventListener('click', () => {
          state.adminTab = btn.dataset.tab;
          refreshView();
        })
      );
      $('#refresh-admin', root)?.addEventListener('click', () => refreshView());
      const slot = $('#admin-content', root);
      try {
        slot.innerHTML = await adminContent(active);
        bindAdminContent(active, slot);
      } catch (err) {
        slot.innerHTML = '<div class="empty">' + esc(err.message) + '</div>';
      }
    },
  };
}

function miniBar(label, value, max) {
  const pct = max ? Math.round((value / max) * 100) : 0;
  return `<div class="pathway-row">
    <span style="color:var(--emerald-2)">${icon('leaf')}</span>
    <div><div class="small" style="margin-bottom:5px">${esc(label)}</div><div class="bar"><i style="width:${value > 0 ? Math.max(pct, 6) : 0}%"></i></div></div>
    <span class="small mono muted">${fmt(value)}</span>
  </div>`;
}

async function adminContent(tab) {
  if (tab === 'overview') {
    const { stats } = await api('/admin/stats');
    const pcounts = stats.pathwayCounts || {};
    const maxP = Math.max(1, ...Object.values(pcounts));
    return `
      <div class="stat-grid">
        <div class="stat-card"><div class="ic">${icon('users')}</div><div class="k">Users</div><div class="v">${fmt(stats.users.total)}</div><div class="d">${fmt(stats.users.loggedInToday)} signed in today</div></div>
        <div class="stat-card"><div class="ic">${icon('users')}</div><div class="k">Logged in today</div><div class="v">${fmt(stats.logins.uniqueToday)}</div><div class="d">${fmt(stats.logins.today)} events · ${fmt(stats.users.loggedIn7d)} this week</div></div>
        <div class="stat-card"><div class="ic">${icon('check')}</div><div class="k">Verified actions</div><div class="v">${fmt(stats.actions.verified)}</div><div class="d">${fmt(stats.actions.pending)} pending</div></div>
        <div class="stat-card"><div class="ic">${icon('leaf')}</div><div class="k">CO₂e verified</div><div class="v">${fmt(stats.climate.co2eVerified, 1)}</div><div class="d">kilograms</div></div>
        <div class="stat-card"><div class="ic">${icon('bolt')}</div><div class="k">Circulating VIC</div><div class="v">${fmtVic(stats.climate.vicsCirculating)}</div><div class="d">${fmtVic(stats.climate.vicsMinted)} minted · ${fmtVic(stats.climate.vicsRedeemed)} redeemed</div></div>
        <div class="stat-card"><div class="ic">${icon('money')}</div><div class="k">Payouts issued</div><div class="v">${fmtVic(stats.payouts.vics)}</div><div class="d">${fmt(stats.payouts.count)} payout(s) · ${fmtVic(stats.payouts.thisMonth)} this month</div></div>
        <div class="stat-card"><div class="ic">${icon('money')}</div><div class="k">Sponsor available</div><div class="v">${fmt(stats.sponsors.available)}</div><div class="d">VIC capacity</div></div>
        <div class="stat-card"><div class="ic">${icon('tree')}</div><div class="k">Projects at risk</div><div class="v">${fmt(stats.projects.atRisk)}</div><div class="d">${fmt(stats.projects.total)} total sites</div></div>
      </div>
      <div class="grid-2">
        <div class="card">
          <div class="section-title"><h2>Actions · last 30 days</h2><span class="hint">count</span></div>
          <div class="chart-wrap"><canvas id="admin-chart"></canvas></div>
        </div>
        <div class="card">
          <div class="section-title"><h2>Pathway distribution</h2><span class="hint">verified</span></div>
          <div class="pathway-list">
            ${pathways().map((p) => miniBar(p.label, Number(pcounts[p.id] || 0), maxP)).join('')}
          </div>
        </div>
      </div>
      <div class="grid-2 even">
        <div class="card">
          <div class="section-title"><h2>Operations snapshot</h2></div>
          <div class="kv">
            <span class="k">Rejected actions</span><span class="v">${fmt(stats.actions.rejected)}</span>
            <span class="k">Flagged actions</span><span class="v">${fmt(stats.actions.flagged)}</span>
            <span class="k">Marketplace active</span><span class="v">${fmt(stats.marketplace.active)}</span>
            <span class="k">Marketplace GMV</span><span class="v">${fmt(stats.marketplace.gmvLocal)} NPR</span>
            <span class="k">Escrow across projects</span><span class="v">${fmt(stats.projects.escrowVics)} VIC</span>
          </div>
          <div class="note-list" style="margin-top:12px">
            <li>Vision verifier: ${(stats.ai.providers?.vision || []).join(' + ') || 'not configured'}</li>
            <li>Reasoning verifier: ${stats.ai.deepseekConfigured ? 'DeepSeek configured' : 'not configured'}</li>
            <li>Auto-verify confidence threshold: ${Math.round((stats.ai.confidenceThreshold || 0) * 100)}%</li>
          </div>
        </div>
        <div class="card">
          <div class="section-title"><h2>Needs attention</h2><button class="btn small ghost" data-goto="actions">Open queue</button></div>
          <div class="note-list">
            <li>${fmt(stats.actions.pending)} actions await manual review.</li>
            <li>${fmt(stats.projects.atRisk)} restoration site(s) below survival threshold.</li>
            <li>${fmt(stats.actions.flagged)} action(s) carry fraud risk flags.</li>
          </div>
        </div>
      </div>`;
  }

  if (tab === 'actions') {
    const { actions } = await api('/admin/actions');
    const filters = ['all', 'pending', 'verified', 'rejected'];
    const activeFilter = state.adminActionFilter || 'all';
    const filtered = activeFilter === 'all' ? actions : actions.filter((a) => a.status === activeFilter);
    const cards = filtered.length
      ? filtered
          .slice(0, 60)
          .map(
            (a) => `<div class="admin-action ${a.status === 'pending' ? 'pending' : ''}">
              <div class="aa-top">
                <div class="aa-thumb">${a.image ? `<img src="${a.image}" alt="" />` : icon(iconForPathway(a.pathway))}</div>
                <div style="flex:1;min-width:0">
                  <div class="aa-title">${esc(a.title)}</div>
                  <div class="aa-meta">${esc(a.user?.name || 'Unknown')} · ${esc(pathway(a.pathway).label)} · ${timeAgo(a.createdAt)}</div>
                  <div class="aa-meta">${statusPill(a.status)} <span class="muted">· ${Math.round((a.confidence || 0) * 100)}% · ${esc(a.verifier)}</span></div>
                </div>
              </div>
              <div class="aa-body">${esc(a.description)}</div>
              <div class="kv">
                <span class="k">Computed impact</span><span class="v">${fmt(a.co2eKg, 2)} kg · ${fmtVic(a.vics)} VIC</span>
                <span class="k">Decision</span><span class="v">${esc(a.decisionReason || a.aiReason || '—')}</span>
              </div>
              ${(a.riskFlags || []).length ? `<div class="flags">${a.riskFlags.map((f) => `<span class="pill red plain">${esc(f)}</span>`).join('')}</div>` : ''}
              <div class="aa-actions">
                ${
                  a.status !== 'verified'
                    ? `<input class="input" type="number" min="0.1" step="0.1" value="${a.vics}" data-vics="${a.id}" />
                       <button class="btn small primary" data-approve="${a.id}">${icon('check')} Approve</button>`
                    : ''
                }
                ${
                  a.status === 'verified'
                    ? `<button class="btn small danger" data-revoke="${a.id}">${icon('x')} Revoke</button>`
                    : ''
                }
                ${
                  a.status === 'pending'
                    ? `<button class="btn small danger" data-reject="${a.id}">${icon('x')} Reject</button>`
                    : ''
                }
                <button class="btn small danger" data-action-del="${a.id}">${icon('x')} Delete</button>
              </div>
            </div>`
          )
          .join('')
      : '<div class="empty">No actions in this bucket.</div>';
    return `
      <div class="filter-row" style="margin-bottom:16px">
        ${filters.map((s) => `<button class="filter-chip ${activeFilter === s ? 'active' : ''}" data-afilter="${s}">${s}</button>`).join('')}
        <span class="small faint" style="align-self:center;margin-left:auto">${filtered.length} action(s)</span>
      </div>
      <div class="admin-grid">${cards}</div>`;
  }

  if (tab === 'users') {
    const { users } = await api('/admin/users');
    return `
      <div class="card tight">
        <div class="section-title"><h2>Users &amp; roles</h2><span class="hint">${users.length} accounts</span></div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>User</th><th>Role</th><th>Status</th><th>Trust</th><th>Actions</th><th>Logins</th><th>Last seen</th><th></th></tr></thead>
            <tbody>
              ${users
                .map(
                  (u) => `<tr>
                    <td><b>${esc(u.name)}</b><div class="small faint">${esc(u.email)}</div></td>
                    <td>
                      <select class="select" data-role="${u.id}" style="padding:7px 26px 7px 9px;font-size:12px">
                        ${['user', 'merchant', 'ngo', 'admin'].map((r) => `<option value="${r}" ${u.role === r ? 'selected' : ''}>${roleLabel(r)}</option>`).join('')}
                      </select>
                    </td>
                    <td>${statusPill(u.status)}</td>
                    <td><input class="input" type="number" min="0" max="100" value="${u.trustScore}" data-trust="${u.id}" style="width:76px;padding:7px 9px;font-size:12px" /></td>
                    <td class="small muted">${u.verifiedCount}/${u.actionCount}</td>
                    <td class="mono small">${fmt(u.loginCount || 0)}</td>
                    <td class="small muted">${u.lastLoginAt ? timeAgo(u.lastLoginAt) : 'never'}</td>
                    <td><button class="btn small ${u.status === 'active' ? 'danger' : 'ghost'}" data-suspend="${u.id}" data-status="${u.status}">${u.status === 'active' ? 'Suspend' : 'Reactivate'}</button></td>
                  </tr>`
                )
                .join('')}
            </tbody>
          </table>
        </div>
      </div>`;
  }

  if (tab === 'kyc') {
    const filter = state.adminKycFilter || 'pending';
    const { kyc } = await api('/admin/kyc' + (filter === 'all' ? '' : '?status=' + filter));
    const cards = kyc.length
      ? kyc
          .map((k) => {
            const u = k.user || {};
            const flags = k.riskFlags || [];
            const thumb = k.documentFront || k.selfie;
            return `<div class="admin-action ${k.status === 'pending' ? 'pending' : ''}">
              <div class="aa-top">
                <div class="aa-thumb">${thumb ? `<img src="${thumb}" alt="" />` : icon('admin')}</div>
                <div style="flex:1;min-width:0">
                  <div class="aa-title">${esc(k.legalName || u.name || 'Submission')}</div>
                  <div class="aa-meta">${esc(u.email || '')} · ${esc(k.idType || 'ID')} · ${timeAgo(k.createdAt)}</div>
                  <div class="aa-meta">${statusPill(k.status)} <span class="muted">· ${esc(k.dob || '')}</span></div>
                </div>
              </div>
              <div class="kv">
                <span class="k">ID number</span><span class="v mono">${esc(k.idNumber || '—')}</span>
                <span class="k">Address</span><span class="v">${esc(k.address || '—')}</span>
                ${k.note ? `<span class="k">Review note</span><span class="v">${esc(k.note)}</span>` : ''}
              </div>
              ${flags.length ? `<div class="flags">${flags.map((f) => `<span class="pill red plain">${esc(f)}</span>`).join('')}</div>` : ''}
              ${
                k.status === 'pending'
                  ? `<div class="aa-actions">
                      <button class="btn small primary" data-kyc-approve="${k.id}">${icon('check')} Approve</button>
                      <button class="btn small danger" data-kyc-reject="${k.id}">${icon('x')} Reject</button>
                    </div>`
                  : ''
              }
            </div>`;
          })
          .join('')
      : '<div class="empty">No KYC submissions in this bucket.</div>';
    return `
      <div class="filter-row" style="margin-bottom:16px">
        ${['pending', 'approved', 'rejected', 'all']
          .map((s) => `<button class="filter-chip ${filter === s ? 'active' : ''}" data-kycfilter="${s}">${s}</button>`)
          .join('')}
        <span class="small faint" style="align-self:center;margin-left:auto">${kyc.length} submission(s)</span>
      </div>
      <div class="admin-grid">${cards}</div>`;
  }

  if (tab === 'signups') {
    const data = await api('/admin/signups?days=30');
    const totals = data.totals || {};
    const daily = data.daily || [];
    const recent = data.recent || [];
    const sources = data.sources || {};
    const max = Math.max(1, ...daily.map((d) => d.count));
    const bars = daily
      .slice(-21)
      .map(
        (d) =>
          `<div title="${esc(d.day)}: ${d.count}" style="flex:1;display:flex;align-items:flex-end"><i style="display:block;width:100%;border-radius:4px 4px 0 0;background:${
            d.count ? 'var(--emerald-2)' : 'rgba(148,163,184,.25)'
          };height:${Math.max(4, Math.round((d.count / max) * 80))}px"></i></div>`
      )
      .join('');
    return `
      <div class="stat-grid" style="margin-bottom:16px">
        <div class="stat-card"><div class="ic">${icon('users')}</div><div class="k">Total members</div><div class="v">${fmt(totals.total)}</div><div class="d">${fmt(totals.last7)} joined in 7d</div></div>
        <div class="stat-card"><div class="ic">${icon('plus')}</div><div class="k">Today</div><div class="v">${fmt(totals.today)}</div><div class="d">new signups</div></div>
        <div class="stat-card"><div class="ic">${icon('users')}</div><div class="k">Logged in 7d</div><div class="v">${fmt(totals.loggedIn7d)}</div><div class="d">${fmt(totals.loggedInToday)} today · ${fmt(totals.loggedInEver)} ever</div></div>
        <div class="stat-card"><div class="ic">${icon('admin')}</div><div class="k">KYC pending</div><div class="v">${fmt(totals.kycPending)}</div><div class="d">awaiting review</div></div>
        <div class="stat-card"><div class="ic">${icon('x')}</div><div class="k">Restricted</div><div class="v">${fmt(totals.banned)}</div><div class="d">${fmt(totals.suspended)} suspended</div></div>
        <div class="stat-card"><div class="ic">${icon('bolt')}</div><div class="k">Login events 7d</div><div class="v">${fmt(totals.loginEvents7d)}</div><div class="d">${fmt(totals.loginEventsToday)} today</div></div>
      </div>
      <div class="card" style="margin-bottom:16px">
        <div class="section-title"><h2>Signups · last 21 days</h2><span class="hint">daily</span></div>
        <div style="display:flex;gap:4px;align-items:flex-end;height:90px">${bars}</div>
        <div class="small muted" style="margin-top:10px">Sources: ${
          Object.entries(sources)
            .map(([k, v]) => `<span class="pill plain small">${esc(k)}: ${fmt(v)}</span>`)
            .join(' ') || 'web'
        }</div>
      </div>
      <div class="card tight">
        <div class="section-title"><h2>Recent signups</h2><span class="hint">${recent.length} newest</span></div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Member</th><th>Joined</th><th>Source</th><th>KYC</th><th>Status</th><th>Logins</th><th>Last seen</th><th></th></tr></thead>
            <tbody>
              ${recent
                .map(
                  (u) => `<tr>
                    <td><b>${esc(u.name)}</b><div class="small faint">${esc(u.email)}</div></td>
                    <td class="small muted">${timeAgo(u.createdAt)}</td>
                    <td class="small muted">${esc(u.signupSource || 'web')}</td>
                    <td class="small muted">${esc(u.kycStatus || 'unverified')}</td>
                    <td>${statusPill(u.status || 'active')}</td>
                    <td class="mono small">${fmt(u.loginCount || 0)}</td>
                    <td class="small muted">${u.lastLoginAt ? timeAgo(u.lastLoginAt) : 'never'}</td>
                    <td style="white-space:nowrap">
                      ${
                        u.status === 'active'
                          ? `<button class="btn small ghost" data-user-suspend="${u.id}">Suspend 7d</button>
                             <button class="btn small danger" data-user-ban="${u.id}">Ban</button>`
                          : `<button class="btn small ghost" data-user-restore="${u.id}">Reactivate</button>`
                      }
                    </td>
                  </tr>`
                )
                .join('')}
            </tbody>
          </table>
        </div>
      </div>`;
  }

  if (tab === 'logins') {
    const [data, usersRes] = await Promise.all([api('/admin/logins?days=30'), api('/admin/users')]);
    const users = (usersRes.users || []).filter((u) => u.role !== 'admin');
    const events = data.events || [];
    const daily = data.daily || [];
    const todayKey = new Date().toISOString().slice(0, 10);
    const weekAgo = Date.now() - 7 * 86400000;
    const loggedEver = users.filter((u) => u.lastLoginAt).length;
    const loggedToday = users.filter((u) => String(u.lastLoginAt || '').slice(0, 10) === todayKey).length;
    const logged7d = users.filter((u) => u.lastLoginAt && new Date(u.lastLoginAt).getTime() >= weekAgo).length;
    const events7d = daily.slice(-7).reduce((s, d) => s + d.count, 0);
    const max = Math.max(1, ...daily.map((d) => d.count));
    const bars = daily
      .slice(-21)
      .map(
        (d) =>
          `<div title="${esc(d.day)}: ${d.count}" style="flex:1;display:flex;align-items:flex-end"><i style="display:block;width:100%;border-radius:4px 4px 0 0;background:${
            d.count ? 'var(--emerald-2)' : 'rgba(148,163,184,.25)'
          };height:${Math.max(4, Math.round((d.count / max) * 80))}px"></i></div>`
      )
      .join('');
    return `
      <div class="stat-grid" style="margin-bottom:16px">
        <div class="stat-card"><div class="ic">${icon('users')}</div><div class="k">Members logged in</div><div class="v">${fmt(loggedEver)}</div><div class="d">of ${fmt(users.length)} members</div></div>
        <div class="stat-card"><div class="ic">${icon('clock')}</div><div class="k">Today</div><div class="v">${fmt(loggedToday)}</div><div class="d">signed in today</div></div>
        <div class="stat-card"><div class="ic">${icon('chart')}</div><div class="k">This week</div><div class="v">${fmt(logged7d)}</div><div class="d">active members / 7d</div></div>
        <div class="stat-card"><div class="ic">${icon('bolt')}</div><div class="k">Login events</div><div class="v">${fmt(events7d)}</div><div class="d">last 7 days</div></div>
      </div>
      <div class="card" style="margin-bottom:16px">
        <div class="section-title"><h2>Login activity · last 21 days</h2><span class="hint">events / day</span></div>
        <div style="display:flex;gap:4px;align-items:flex-end;height:90px">${bars}</div>
      </div>
      <div class="card tight">
        <div class="section-title"><h2>Recent logins</h2><span class="hint">${events.length} newest</span></div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Member</th><th>Role</th><th>Source</th><th>When</th></tr></thead>
            <tbody>
              ${events
                .map(
                  (l) => `<tr>
                    <td><b>${esc(l.user?.name || 'Unknown')}</b><div class="small faint">${esc(l.user?.email || '')}</div></td>
                    <td class="small muted">${esc(roleLabel(l.role))}</td>
                    <td><span class="pill plain small">${esc(l.source || 'app')}</span></td>
                    <td class="small muted">${timeAgo(l.at)}</td>
                  </tr>`
                )
                .join('') || '<tr><td colspan="4" class="empty">No logins recorded yet.</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>`;
  }

  if (tab === 'payouts') {
    const [usersRes, payoutsRes] = await Promise.all([api('/admin/users'), api('/admin/payouts')]);
    const members = (usersRes.users || []).filter((u) => u.role !== 'admin' && u.status === 'active');
    const payouts = payoutsRes.payouts || [];
    const totals = payoutsRes.totals || {};
    return `
      <div class="stat-grid" style="margin-bottom:16px">
        <div class="stat-card"><div class="ic">${icon('money')}</div><div class="k">Total paid out</div><div class="v">${fmtVic(totals.vics)}</div><div class="d">VIC to members</div></div>
        <div class="stat-card"><div class="ic">${icon('clock')}</div><div class="k">This month</div><div class="v">${fmtVic(totals.thisMonth)}</div><div class="d">VIC issued</div></div>
        <div class="stat-card"><div class="ic">${icon('check')}</div><div class="k">Payouts</div><div class="v">${fmt(totals.count)}</div><div class="d">completed</div></div>
      </div>
      <div class="card" style="margin-bottom:16px">
        <div class="section-title"><h2>Issue a member payout</h2><span class="hint">credited to VIC wallet</span></div>
        <form id="payout-form" style="display:grid;gap:13px">
          <div class="row">
            <div class="field"><label>Member</label>
              <select class="select" name="userId" required>
                <option value="">Select an active member</option>
                ${members.map((u) => `<option value="${u.id}">${esc(u.name)} - ${esc(u.email)} (${fmtVic(u.vicsBalance)} VIC)</option>`).join('')}
              </select>
            </div>
            <div class="field"><label>VIC amount</label><input class="input" name="vics" type="number" min="1" step="0.01" required placeholder="250" /></div>
          </div>
          <div class="row">
            <div class="field"><label>Rail</label>
              <select class="select" name="method">
                <option value="instant_wallet">Instant wallet</option>
                <option value="upi">UPI</option>
                <option value="bank">Bank transfer</option>
                <option value="cash">Cash</option>
              </select>
            </div>
            <div class="field"><label>Note</label><input class="input" name="note" placeholder="Quarterly impact payout" /></div>
          </div>
          <button class="btn primary" type="submit">${icon('money')} Pay member</button>
        </form>
      </div>
      <div class="card tight">
        <div class="section-title"><h2>Payout history</h2><span class="hint">${payouts.length} payout(s)</span></div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Member</th><th>VIC</th><th>Rail</th><th>Note</th><th>Issued by</th><th>When</th></tr></thead>
            <tbody>
              ${payouts
                .map(
                  (p) => `<tr>
                    <td><b>${esc(p.user?.name || 'Unknown')}</b><div class="small faint">${esc(p.user?.email || '')}</div></td>
                    <td class="mono">${fmtVic(p.vics)}</td>
                    <td><span class="pill plain small">${esc((p.method || 'wallet').replace(/_/g, ' '))}</span></td>
                    <td class="small muted">${esc(p.note || '')}</td>
                    <td class="small muted">${esc(p.actorId === state.user.id ? 'You' : 'Operator')}</td>
                    <td class="small muted">${timeAgo(p.createdAt)}</td>
                  </tr>`
                )
                .join('') || '<tr><td colspan="6" class="empty">No payouts issued yet.</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>`;
  }

  if (tab === 'tokens') {
    const flow = await api('/admin/token-flow?days=30');
    const t = flow.totals || {};
    const sp = flow.sponsors || {};
    const byType = flow.byType || {};
    const redeemed = flow.redeemedByType || {};
    const earners = flow.topEarners || [];
    const spenders = flow.topSpenders || [];
    const funded = flow.projectsFunded || {};
    return `
      <div class="stat-grid" style="margin-bottom:16px">
        <div class="stat-card"><div class="ic">${icon('bolt')}</div><div class="k">Circulating</div><div class="v">${fmtVic(t.circulating)}</div><div class="d">VIC in wallets</div></div>
        <div class="stat-card"><div class="ic">${icon('plus')}</div><div class="k">Minted</div><div class="v">${fmtVic(t.minted)}</div><div class="d">all time</div></div>
        <div class="stat-card"><div class="ic">${icon('money')}</div><div class="k">Redeemed</div><div class="v">${fmtVic(t.redeemed)}</div><div class="d">cashback &amp; rewards</div></div>
        <div class="stat-card"><div class="ic">${icon('tree')}</div><div class="k">Allocated</div><div class="v">${fmtVic(t.allocated)}</div><div class="d">to restoration</div></div>
      </div>
      <div class="grid-2 even" style="margin-bottom:16px">
        <div class="card">
          <div class="section-title"><h2>Movement by ledger type</h2><span class="hint">${fmt(t.protocolFees)} VIC fees</span></div>
          <div class="table-wrap">
            <table>
              <thead><tr><th>Type</th><th>Entries</th><th>VIC</th></tr></thead>
              <tbody>
                ${
                  Object.entries(byType)
                    .map(
                      ([k, v]) => `<tr><td class="mono small">${esc(k)}</td><td>${fmt(v.count)}</td><td class="mono">${fmtVic(v.vics)}</td></tr>`
                    )
                    .join('') || '<tr><td colspan="3" class="empty">No movement yet.</td></tr>'
                }
              </tbody>
            </table>
          </div>
        </div>
        <div class="card">
          <div class="section-title"><h2>Redemptions</h2><span class="hint">by destination</span></div>
          <div class="table-wrap">
            <table>
              <thead><tr><th>Destination</th><th>VIC</th></tr></thead>
              <tbody>
                ${
                  Object.entries(redeemed)
                    .map(([k, v]) => `<tr><td class="small">${esc(k)}</td><td class="mono">${fmtVic(v)}</td></tr>`)
                    .join('') || '<tr><td colspan="2" class="empty">No redemptions yet.</td></tr>'
                }
              </tbody>
            </table>
          </div>
          <div class="kv" style="margin-top:12px">
            <span class="k">Sponsor committed</span><span class="v mono">${fmtVic(sp.committed)}</span>
            <span class="k">Sponsor allocated</span><span class="v mono">${fmtVic(sp.allocated)}</span>
            <span class="k">Sponsor available</span><span class="v mono">${fmtVic(sp.available)}</span>
          </div>
        </div>
      </div>
      <div class="grid-2 even">
        <div class="card">
          <div class="section-title"><h2>Top earners</h2></div>
          <div class="table-wrap">
            <table>
              <thead><tr><th>#</th><th>Member</th><th>Earned</th><th>Balance</th></tr></thead>
              <tbody>
                ${earners
                  .map(
                    (u, i) => `<tr><td class="muted">${i + 1}</td><td>${esc(u.name)}</td><td class="mono amount-pos">${fmtVic(u.totalVicsEarned)}</td><td class="mono">${fmtVic(u.vicsBalance)}</td></tr>`
                  )
                  .join('') || '<tr><td colspan="4" class="empty">No data.</td></tr>'}
              </tbody>
            </table>
          </div>
        </div>
        <div class="card">
          <div class="section-title"><h2>Top spenders</h2></div>
          <div class="table-wrap">
            <table>
              <thead><tr><th>#</th><th>Member</th><th>Spent</th></tr></thead>
              <tbody>
                ${spenders
                  .map(
                    (u, i) => `<tr><td class="muted">${i + 1}</td><td>${esc(u.name)}</td><td class="mono">${fmtVic(u.spentVics)}</td></tr>`
                  )
                  .join('') || '<tr><td colspan="3" class="empty">No data.</td></tr>'}
              </tbody>
            </table>
          </div>
          ${
            Object.keys(funded).length
              ? `<div class="kv" style="margin-top:12px">${Object.entries(funded)
                  .map(([k, v]) => `<span class="k">${esc(k)}</span><span class="v mono">${fmtVic(v)} VIC</span>`)
                  .join('')}</div>`
              : ''
          }
        </div>
      </div>`;
  }

  if (tab === 'products') {
    const { listings } = await api('/admin/products');
    return `
      <div class="card" style="margin-bottom:16px">
        <div class="section-title"><h2>Add a product for members</h2><span class="hint">claimable in the mobile app</span></div>
        <form id="product-form" style="display:grid;gap:13px">
          <div class="row">
            <div class="field"><label>Product title</label><input class="input" name="title" required placeholder="Refurbished desk lamp" /></div>
            <div class="field"><label>Category</label><input class="input" name="category" placeholder="electronics" /></div>
          </div>
          <div class="row">
            <div class="field"><label>Price (local)</label><input class="input" name="priceLocal" type="number" min="0" step="1" value="0" /></div>
            <div class="field"><label>VIC bonus</label><input class="input" name="vicsBonus" type="number" min="0" max="100" step="1" value="5" /></div>
          </div>
          <div class="field"><label>Description</label><input class="input" name="description" placeholder="What members receive and why it matters" /></div>
          <div class="field"><label>Image URL (optional)</label><input class="input" name="image" placeholder="https://..." /></div>
          <button class="btn primary" type="submit">${icon('plus')} Publish product</button>
        </form>
      </div>
      <div class="card tight">
        <div class="section-title"><h2>Marketplace products</h2><span class="hint">${listings.length} listings</span></div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Offer</th><th>Seller</th><th>Category</th><th>Price</th><th>VIC bonus</th><th>Status</th><th></th></tr></thead>
            <tbody>
              ${listings
                .map(
                  (l) => `<tr>
                    <td><b>${esc(l.title)}</b><div class="small faint">${esc((l.description || '').slice(0, 70))}</div></td>
                    <td class="small muted">${esc(l.seller?.name || 'member')}</td>
                    <td class="small muted">${esc(l.category || 'general')}</td>
                    <td><input class="input" type="number" min="0" step="1" value="${l.priceLocal}" data-pprice="${l.id}" style="width:104px;padding:7px 9px;font-size:12px" /></td>
                    <td><input class="input" type="number" min="0" max="100" step="1" value="${l.vicsBonus}" data-pbonus="${l.id}" style="width:76px;padding:7px 9px;font-size:12px" /></td>
                    <td>
                      <select class="select" data-pstatus="${l.id}" style="padding:7px 26px 7px 9px;font-size:12px">
                        ${['active', 'sold', 'removed', 'removed_by_admin']
                          .map((s) => `<option value="${s}" ${l.status === s ? 'selected' : ''}>${s.replace(/_/g, ' ')}</option>`)
                          .join('')}
                      </select>
                    </td>
                    <td style="white-space:nowrap">
                      <button class="btn small primary" data-psave="${l.id}">Save</button>
                      <button class="btn small danger" data-pdel="${l.id}">Remove</button>
                    </td>
                  </tr>`
                )
                .join('') || '<tr><td colspan="7" class="empty">No listings yet.</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>`;
  }

  if (tab === 'community') {
    const { posts } = await api('/community');
    return `
      <div class="card tight">
        <div class="section-title"><h2>Community moderation</h2><span class="hint">${posts.length} posts</span></div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Post</th><th>Author</th><th>Tag</th><th>Likes</th><th>Comments</th><th>Posted</th><th></th></tr></thead>
            <tbody>
              ${posts
                .map(
                  (p) => `<tr>
                    <td class="small" style="max-width:320px"><div style="overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${esc(p.body)}</div></td>
                    <td class="small muted">${esc(p.authorName || 'Member')}</td>
                    <td><span class="pill plain small">${esc(p.tag || 'general')}</span></td>
                    <td class="mono small">${fmt(p.likeCount)}</td>
                    <td class="mono small">${fmt(p.commentCount)}</td>
                    <td class="small muted">${timeAgo(p.createdAt)}</td>
                    <td><button class="btn small danger" data-post-del="${p.id}">Delete</button></td>
                  </tr>`
                )
                .join('') || '<tr><td colspan="7" class="empty">No posts yet.</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>`;
  }

  if (tab === 'projects') {
    const { projects } = await api('/admin/projects');
    return `
      <div class="card" style="margin-bottom:16px">
        <div class="section-title"><h2>Register a restoration site</h2><span class="hint">Native species only</span></div>
        <form id="project-form" style="display:grid;gap:13px">
          <div class="row">
            <div class="field"><label>Project name</label><input class="input" name="name" required placeholder="Shivapuri Watershed Reforestation" /></div>
            <div class="field"><label>NGO name</label><input class="input" name="ngoName" placeholder="Himalayan Restoration Trust" /></div>
          </div>
          <div class="row">
            <div class="field"><label>Location</label><input class="input" name="location" placeholder="Kathmandu" /></div>
            <div class="field"><label>Area (ha)</label><input class="input" name="areaHa" type="number" step="0.1" value="10" /></div>
          </div>
          <div class="row">
            <div class="field"><label>Latitude</label><input class="input" name="lat" type="number" step="0.0001" required placeholder="27.78" /></div>
            <div class="field"><label>Longitude</label><input class="input" name="lng" type="number" step="0.0001" required placeholder="85.36" /></div>
            <div class="field"><label>Baseline NDVI</label><input class="input" name="baselineNdvi" type="number" step="0.01" value="0.34" /></div>
          </div>
          <div class="field"><label>Native species mix</label><input class="input" name="nativeSpecies" placeholder="Oak, Rhododendron, Sal" /></div>
          <button class="btn primary" type="submit">Register project</button>
        </form>
      </div>
      <div class="project-grid">
        ${
          projects
            .map(
              (p) => `<div class="project-card ${p.status === 'at-risk' ? 'at-risk' : ''}">
                <div class="project-top"><div><h3>${esc(p.name)}</h3><div class="project-loc">${esc(p.location)} · ${fmt(p.areaHa, 1)} ha</div></div>${statusPill(p.status)}</div>
                <div class="kv">
                  <span class="k">NDVI / survival</span><span class="v">${Number(p.currentNdvi).toFixed(2)} · ${fmt(p.survivalPct)}%</span>
                  <span class="k">Escrow / released</span><span class="v">${fmt(p.escrowVics)} / ${fmt(p.releasedVics)}</span>
                </div>
                <div class="tranche-row">
                  ${p.tranches
                    .map(
                      (t, i) =>
                        `<div class="tranche ${t.released ? 'released' : ''}"><b>${t.pct}%</b>${t.released ? 'Released' : '~' + fmt(p.trancheAmounts[i], 0) + ' VIC'}</div>`
                    )
                    .join('')}
                </div>
                <div class="aa-actions">
                  <button class="btn small ghost" data-audit="${p.id}">${icon('globe')} Satellite audit</button>
                  ${p.tranches.map((t, i) => (!t.released ? `<button class="btn small primary" data-release="${p.id}" data-index="${i}">Release ${t.pct}%</button>` : '')).join('')}
                  <button class="btn small danger" data-delproject="${p.id}">Delete</button>
                </div>
              </div>`
            )
            .join('') || '<div class="empty">No projects yet.</div>'
        }
      </div>`;
  }

  if (tab === 'sponsors') {
    const { sponsors, capacity } = await api('/admin/sponsors');
    return `
      <div class="stat-grid" style="margin-bottom:16px">
        <div class="stat-card"><div class="ic">${icon('money')}</div><div class="k">Committed</div><div class="v">${fmt(capacity.committed)}</div><div class="d">VIC</div></div>
        <div class="stat-card"><div class="ic">${icon('bolt')}</div><div class="k">Allocated</div><div class="v">${fmt(capacity.allocated)}</div><div class="d">VIC minted</div></div>
        <div class="stat-card"><div class="ic">${icon('admin')}</div><div class="k">Available</div><div class="v">${fmt(capacity.available)}</div><div class="d">VIC capacity</div></div>
      </div>
      <div class="card" style="margin-bottom:16px">
        <div class="section-title"><h2>Add sponsor pool</h2></div>
        <form id="sponsor-form" style="display:grid;gap:13px">
          <div class="row">
            <div class="field"><label>Sponsor name</label><input class="input" name="name" required /></div>
            <div class="field"><label>Type</label><input class="input" name="type" placeholder="Corporate Scope-3" /></div>
            <div class="field"><label>Commitment (VIC)</label><input class="input" name="committedVics" type="number" min="1" required placeholder="1000000" /></div>
          </div>
          <div class="field"><label>Contact</label><input class="input" name="contact" placeholder="esg@company.example" /></div>
          <button class="btn primary" type="submit">Add sponsor</button>
        </form>
      </div>
      <div class="table-wrap">
        <table>
          <thead><tr><th>Sponsor</th><th>Type</th><th>Committed</th><th>Allocated</th><th>Available</th><th></th></tr></thead>
          <tbody>
            ${sponsors
              .map(
                (s) => `<tr>
                  <td><b>${esc(s.name)}</b><div class="small faint">${esc(s.contact || '')}</div></td>
                  <td class="small muted">${esc(s.type)}</td>
                  <td class="mono">${fmt(s.committedVics)}</td>
                  <td class="mono">${fmt(s.allocatedVics)}</td>
                  <td class="mono amount-pos">${fmt(s.committedVics - s.allocatedVics)}</td>
                  <td><button class="btn small ghost" data-topup="${s.id}" data-current="${s.committedVics}">Top up</button></td>
                </tr>`
              )
              .join('')}
          </tbody>
        </table>
      </div>`;
  }

  if (tab === 'settings') {
    const { settings, ai = {} } = await api('/admin/settings');
    return `
      <div class="grid-2 even">
        <div class="card">
          <div class="section-title"><h2>Platform economics</h2></div>
          <form id="settings-form" style="display:grid;gap:14px">
            <div class="row">
              <div class="field"><label>Protocol fee %</label><input class="input" name="protocolFeePct" type="number" step="0.1" value="${settings.protocolFeePct}" /></div>
              <div class="field"><label>Merchant commission %</label><input class="input" name="merchantCommissionPct" type="number" step="0.1" value="${settings.merchantCommissionPct}" /></div>
            </div>
            <div class="row">
              <div class="field"><label>Survival threshold %</label><input class="input" name="survivalThresholdPct" type="number" step="1" value="${settings.survivalThresholdPct}" /></div>
              <div class="field"><label>AI confidence threshold</label><input class="input" name="aiConfidenceThreshold" type="number" step="0.01" min="0" max="1" value="${settings.aiConfidenceThreshold}" /></div>
            </div>
            <div class="row">
              <div class="field"><label>Grid kg CO₂e / kWh</label><input class="input" name="gridKgPerKwh" type="number" step="0.01" value="${settings.emissionFactors.gridKgPerKwh}" /></div>
              <div class="field"><label>Car kg CO₂e / km</label><input class="input" name="carKgPerKm" type="number" step="0.01" value="${settings.emissionFactors.carKgPerKm}" /></div>
              <div class="field"><label>Food waste kg CO₂e / kg</label><input class="input" name="foodWasteKgPerKg" type="number" step="0.1" value="${settings.emissionFactors.foodWasteKgPerKg}" /></div>
            </div>
            <label class="small muted" style="display:flex;gap:8px;align-items:center"><input type="checkbox" name="aiEnabled" ${settings.aiEnabled ? 'checked' : ''} /> AI verification enabled</label>
            <label class="small muted" style="display:flex;gap:8px;align-items:center"><input type="checkbox" name="autoRelease" ${settings.autoRelease ? 'checked' : ''} /> Auto-release eligible tranches after audit</label>
            <button class="btn primary" type="submit">Save settings</button>
          </form>
        </div>
        <div class="card">
          <div class="section-title"><h2>AI stack</h2><span class="hint">runtime config</span></div>
          <div class="kv">
            <span class="k">Vision providers</span><span class="v">${(ai.providers?.vision || []).join(' + ') || 'Not configured'}</span>
            <span class="k">Gemini key</span><span class="v">${settings.aiKeyStatus?.gemini ? 'Configured' : 'Not set'}</span>
            <span class="k">NVIDIA key</span><span class="v">${settings.aiKeyStatus?.nvidia ? 'Configured' : 'Not set'}</span>
            <span class="k">OpenRouter key</span><span class="v">${settings.aiKeyStatus?.openrouter ? 'Configured' : 'Not set'}</span>
            <span class="k">Zhipu key</span><span class="v">${settings.aiKeyStatus?.zhipu ? 'Configured' : 'Not set'}</span>
            <span class="k">AI enabled</span><span class="v">${ai.aiEnabled ? 'Yes' : 'No'}</span>
          </div>
          <form id="ai-keys-form" style="display:grid;gap:12px;margin-top:16px">
            <div class="row">
              <div class="field"><label>Gemini API key</label><input class="input" name="geminiKey" type="password" autocomplete="off" placeholder="${settings.aiKeyStatus?.gemini ? 'Configured - paste to replace' : 'Paste Gemini key'}" /></div>
              <div class="field"><label>Gemini models</label><input class="input mono small" name="geminiModels" value="${esc((ai.geminiModels || []).join(', '))}" /></div>
            </div>
            <div class="row">
              <div class="field"><label>NVIDIA API key</label><input class="input" name="nvidiaKey" type="password" autocomplete="off" placeholder="${settings.aiKeyStatus?.nvidia ? 'Configured - paste to replace' : 'Paste NVIDIA key'}" /></div>
              <div class="field"><label>NVIDIA models</label><input class="input mono small" name="nvidiaModels" value="${esc((ai.nvidiaModels || []).join(', '))}" /></div>
            </div>
            <div class="row">
              <div class="field"><label>OpenRouter API key</label><input class="input" name="openrouterKey" type="password" autocomplete="off" placeholder="${settings.aiKeyStatus?.openrouter ? 'Configured - paste to replace' : 'Paste OpenRouter key'}" /></div>
              <div class="field"><label>OpenRouter models</label><input class="input mono small" name="openrouterModels" value="${esc((ai.openrouterModels || []).join(', '))}" /></div>
            </div>
            <div class="row">
              <div class="field"><label>Zhipu API key</label><input class="input" name="zhipuKey" type="password" autocomplete="off" placeholder="${settings.aiKeyStatus?.zhipu ? 'Configured - paste to replace' : 'Paste Zhipu key'}" /></div>
              <div class="field"><label>Zhipu models</label><input class="input mono small" name="zhipuModels" value="${esc((ai.zhipuModels || []).join(', '))}" /></div>
            </div>
            <div class="row">
              <div class="field"><label>DeepSeek API key (insights)</label><input class="input" name="deepseekKey" type="password" autocomplete="off" placeholder="${settings.aiKeyStatus?.deepseek ? 'Configured - paste to replace' : 'Optional'}" /></div>
              <div class="field"><label>DeepSeek models</label><input class="input mono small" name="deepseekModels" value="${esc((ai.deepseekModels || []).join(', '))}" /></div>
            </div>
            <button class="btn primary" type="submit">Save AI configuration</button>
            <p class="small muted" style="margin:0">Keys are stored in the Shaun database, used server-side for photo verification, and never sent back to the browser.</p>
          </form>
          <div class="note-list" style="margin-top:14px">
            <li>Member photos are checked by a real vision model: Gemini first, then NVIDIA, OpenRouter and Zhipu.</li>
            <li>Keys and model lists can also come from Render environment variables; keys saved here take effect immediately without a redeploy.</li>
            <li>If no vision model is reachable, the action is queued for manual review instead of auto-verified.</li>
          </div>
        </div>
      </div>`;
  }

  if (tab === 'insights') {
    return `<div id="insights-slot"><div class="card" style="text-align:center;display:grid;gap:12px;justify-items:center;padding:40px">
      <div style="width:48px;height:48px;border-radius:14px;display:grid;place-items:center;background:rgba(16,185,129,.12);color:var(--emerald-2)">${icon('spark')}</div>
      <h3>AI operational briefing</h3>
      <p class="muted small">DeepSeek analyses the live snapshot and returns risks, opportunities and recommended actions.</p>
      <button class="btn primary" id="gen-insights">Generate briefing</button>
    </div></div>`;
  }

  if (tab === 'audit') {
    const { audit } = await api('/admin/audit');
    return `<div class="card tight">
      <div class="section-title"><h2>Audit trail</h2><span class="hint">${audit.length} events</span></div>
      <div class="table-wrap">
        <table>
          <thead><tr><th>Time</th><th>Actor</th><th>Action</th><th>Detail</th></tr></thead>
          <tbody>
            ${audit
              .map(
                (a) => `<tr><td class="small muted">${timeAgo(a.createdAt)}</td><td>${esc(a.actor?.name || 'System')}</td><td class="mono small">${esc(a.action)}</td><td class="small">${esc(a.detail)}</td></tr>`
              )
              .join('')}
          </tbody>
        </table>
      </div>
    </div>`;
  }

  return '<div class="empty">Unknown tab.</div>';
}

function bindAdminContent(tab, slot) {
  if (tab === 'overview') {
    api('/admin/stats').then(({ stats }) => {
      drawLine(slot.querySelector('#admin-chart'), stats.daily || [], { key: 'actions', color: '#a3e635' });
    });
    $$('[data-goto]', slot).forEach((btn) =>
      btn.addEventListener('click', () => {
        state.adminTab = btn.dataset.goto;
        refreshView();
      })
    );
  }

  if (tab === 'actions') {
    $$('[data-afilter]', slot).forEach((btn) =>
      btn.addEventListener('click', () => {
        state.adminActionFilter = btn.dataset.afilter;
        refreshView();
      })
    );
    $$('[data-approve]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        const id = btn.dataset.approve;
        const input = $('[data-vics="' + id + '"]', slot);
        const vics = Number(input?.value);
        btn.disabled = true;
        try {
          const res = await api('/admin/actions/' + id + '/approve', { method: 'POST', body: { vics } });
          toast('Approved — ' + fmtVic(res.ledger.amountVics) + ' VIC minted', 'success');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      })
    );
    $$('[data-reject]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        const note = prompt('Reason for rejection?', 'Evidence insufficient');
        if (note === null) return;
        btn.disabled = true;
        try {
          const res = await api('/admin/actions/' + btn.dataset.reject + '/reject', { method: 'POST', body: { note } });
          toast(res.reversedVics ? `Action rejected, ${res.reversedVics} VIC reversed` : 'Action rejected');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      })
    );
    $$('[data-revoke]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        if (
          !confirm(
            'Revoke this verification? The action becomes rejected and its minted VICs and CO2e totals are reversed.'
          )
        ) {
          return;
        }
        btn.disabled = true;
        try {
          const res = await api('/admin/actions/' + btn.dataset.revoke + '/reject', {
            method: 'POST',
            body: { note: 'Verification revoked by admin.' },
          });
          toast(res.reversedVics ? `Verification revoked, ${res.reversedVics} VIC reversed` : 'Verification revoked');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      })
    );
    $$('[data-action-del]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        if (
          !confirm(
            'Delete this user submission permanently? If it was verified, minted VICs and CO2e totals will be reversed.'
          )
        ) {
          return;
        }
        btn.disabled = true;
        try {
          const res = await api('/admin/actions/' + btn.dataset.actionDel, { method: 'DELETE' });
          toast(
            res.reversedVics
              ? `Submission deleted, ${res.reversedVics} VIC reversed`
              : 'Submission deleted'
          );
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      })
    );
  }

  if (tab === 'users') {
    $$('[data-role]', slot).forEach((sel) =>
      sel.addEventListener('change', async () => {
        try {
          await api('/admin/users/' + sel.dataset.role, { method: 'PATCH', body: { role: sel.value } });
          toast('Role updated', 'success');
        } catch (err) {
          toast(err.message, 'error');
          refreshView();
        }
      })
    );
    $$('[data-trust]', slot).forEach((inp) =>
      inp.addEventListener('change', async () => {
        try {
          await api('/admin/users/' + inp.dataset.trust, {
            method: 'PATCH',
            body: { trustScore: Number(inp.value) },
          });
          toast('Trust score updated', 'success');
        } catch (err) {
          toast(err.message, 'error');
        }
      })
    );
    $$('[data-suspend]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        const next = btn.dataset.status === 'active' ? 'suspended' : 'active';
        if (!confirm((next === 'suspended' ? 'Suspend' : 'Reactivate') + ' this account?')) return;
        try {
          await api('/admin/users/' + btn.dataset.suspend, { method: 'PATCH', body: { status: next } });
          toast('Account ' + next, 'success');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
        }
      })
    );
  }

  if (tab === 'kyc') {
    $$('[data-kycfilter]', slot).forEach((btn) =>
      btn.addEventListener('click', () => {
        state.adminKycFilter = btn.dataset.kycfilter;
        refreshView();
      })
    );
    $$('[data-kyc-approve]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        btn.disabled = true;
        try {
          await api('/admin/kyc/' + btn.dataset.kycApprove + '/approve', { method: 'POST', body: { note: '' } });
          toast('KYC approved', 'success');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      })
    );
    $$('[data-kyc-reject]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        const note = prompt('Reason for rejection?', 'Documents unclear — please resubmit.');
        if (note === null) return;
        btn.disabled = true;
        try {
          await api('/admin/kyc/' + btn.dataset.kycReject + '/reject', { method: 'POST', body: { note } });
          toast('KYC rejected');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      })
    );
  }

  if (tab === 'signups') {
    const updateUser = async (id, body, message) => {
      try {
        await api('/admin/users/' + id, { method: 'PATCH', body });
        toast(message, 'success');
        refreshView();
      } catch (err) {
        toast(err.message, 'error');
      }
    };
    $$('[data-user-suspend]', slot).forEach((btn) =>
      btn.addEventListener('click', () => {
        const reason = prompt('Reason for 7-day suspension?', 'Policy review');
        if (reason === null) return;
        updateUser(btn.dataset.userSuspend, { status: 'suspended', suspendedDays: 7, reason }, 'Account suspended for 7 days');
      })
    );
    $$('[data-user-ban]', slot).forEach((btn) =>
      btn.addEventListener('click', () => {
        const reason = prompt('Reason for permanent ban?', 'Fraud or repeated abuse');
        if (reason === null) return;
        updateUser(btn.dataset.userBan, { status: 'banned', reason }, 'Account banned');
      })
    );
    $$('[data-user-restore]', slot).forEach((btn) =>
      btn.addEventListener('click', () => updateUser(btn.dataset.userRestore, { status: 'active' }, 'Account reactivated'))
    );
  }

  if (tab === 'payouts') {
    $('#payout-form', slot)?.addEventListener('submit', async (e) => {
      e.preventDefault();
      const form = e.target;
      const payload = Object.fromEntries(new FormData(form).entries());
      payload.vics = Number(payload.vics);
      const btn = form.querySelector('button[type="submit"]');
      if (btn) btn.disabled = true;
      try {
        const res = await api('/admin/payouts', { method: 'POST', body: payload });
        toast('Paid ' + fmtVic(res.payout.vics) + ' VIC to ' + (res.payout.user?.name || 'member'), 'success');
        refreshView();
      } catch (err) {
        toast(err.message, 'error');
        if (btn) btn.disabled = false;
      }
    });
  }

  if (tab === 'products') {
    $('#product-form', slot)?.addEventListener('submit', async (e) => {
      e.preventDefault();
      const form = e.target;
      const payload = Object.fromEntries(new FormData(form).entries());
      payload.priceLocal = Number(payload.priceLocal);
      payload.vicsBonus = Number(payload.vicsBonus);
      const btn = form.querySelector('button[type="submit"]');
      if (btn) btn.disabled = true;
      try {
        await api('/admin/products', { method: 'POST', body: payload });
        toast('Product published to the member app', 'success');
        refreshView();
      } catch (err) {
        toast(err.message, 'error');
        if (btn) btn.disabled = false;
      }
    });
    $$('[data-psave]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        const id = btn.dataset.psave;
        const price = Number($('[data-pprice="' + id + '"]', slot)?.value);
        const bonus = Number($('[data-pbonus="' + id + '"]', slot)?.value);
        const status = $('[data-pstatus="' + id + '"]', slot)?.value;
        btn.disabled = true;
        try {
          await api('/admin/products/' + id, {
            method: 'PATCH',
            body: { priceLocal: price, vicsBonus: bonus, status },
          });
          toast('Product updated', 'success');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      })
    );
    $$('[data-pdel]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        if (!confirm('Remove this listing from the marketplace?')) return;
        btn.disabled = true;
        try {
          await api('/marketplace/' + btn.dataset.pdel, { method: 'DELETE' });
          toast('Listing removed by admin');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      })
    );
  }

  if (tab === 'community') {
    $$('[data-post-del]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        if (!confirm('Delete this community post?')) return;
        btn.disabled = true;
        try {
          await api('/community/' + btn.dataset.postDel, { method: 'DELETE' });
          toast('Post deleted');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      })
    );
  }

  if (tab === 'projects') {
    $('#project-form', slot)?.addEventListener('submit', async (e) => {
      e.preventDefault();
      const payload = Object.fromEntries(new FormData(e.target).entries());
      try {
        await api('/admin/projects', { method: 'POST', body: payload });
        toast('Project registered', 'success');
        refreshView();
      } catch (err) {
        toast(err.message, 'error');
      }
    });
    $$('[data-audit]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        btn.disabled = true;
        btn.innerHTML = '<span class="spinner"></span> Auditing';
        try {
          const res = await api('/projects/' + btn.dataset.audit + '/verify', { method: 'POST' });
          toast('Audit complete · NDVI ' + res.project.currentNdvi.toFixed(3) + ' · survival ' + res.project.survivalPct + '%');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      })
    );
    $$('[data-release]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        const index = Number(btn.dataset.index);
        if (!confirm('Release tranche ' + (index + 1) + '? This pays out from escrow.')) return;
        try {
          const res = await api('/projects/' + btn.dataset.release + '/release', {
            method: 'POST',
            body: { index },
          });
          toast('Released ' + fmt(res.released, 0) + ' VIC to the NGO', 'success');
          refreshView();
        } catch (err) {
          if (err.code === 'NOT_VERIFIED') {
            const force = confirm(err.message + '\n\nForce release anyway?');
            if (force) {
              try {
                const res = await api('/projects/' + btn.dataset.release + '/release', {
                  method: 'POST',
                  body: { index, force: true },
                });
                toast('Force-released ' + fmt(res.released, 0) + ' VIC', 'success');
                refreshView();
              } catch (e2) {
                toast(e2.message, 'error');
              }
            }
          } else {
            toast(err.message, 'error');
          }
        }
      })
    );
    $$('[data-delproject]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        if (!confirm('Delete this project? Escrow data will be removed.')) return;
        try {
          await api('/admin/projects/' + btn.dataset.delproject, { method: 'DELETE' });
          toast('Project deleted');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
        }
      })
    );
  }

  if (tab === 'sponsors') {
    $('#sponsor-form', slot)?.addEventListener('submit', async (e) => {
      e.preventDefault();
      const payload = Object.fromEntries(new FormData(e.target).entries());
      try {
        await api('/admin/sponsors', { method: 'POST', body: payload });
        toast('Sponsor added', 'success');
        refreshView();
      } catch (err) {
        toast(err.message, 'error');
      }
    });
    $$('[data-topup]', slot).forEach((btn) =>
      btn.addEventListener('click', async () => {
        const current = Number(btn.dataset.current);
        const raw = prompt('Add how many VICs to this commitment?', '1000000');
        if (raw === null) return;
        const add = Number(raw);
        if (!add || add <= 0) return toast('Enter a valid amount', 'error');
        try {
          await api('/admin/sponsors/' + btn.dataset.topup, {
            method: 'PATCH',
            body: { committedVics: current + add },
          });
          toast('Sponsor commitment updated', 'success');
          refreshView();
        } catch (err) {
          toast(err.message, 'error');
        }
      })
    );
  }

  if (tab === 'settings') {
    $('#settings-form', slot)?.addEventListener('submit', async (e) => {
      e.preventDefault();
      const fd = new FormData(e.target);
      const body = {
        protocolFeePct: Number(fd.get('protocolFeePct')),
        merchantCommissionPct: Number(fd.get('merchantCommissionPct')),
        survivalThresholdPct: Number(fd.get('survivalThresholdPct')),
        aiConfidenceThreshold: Number(fd.get('aiConfidenceThreshold')),
        aiEnabled: fd.get('aiEnabled') === 'on',
        autoRelease: fd.get('autoRelease') === 'on',
        emissionFactors: {
          gridKgPerKwh: Number(fd.get('gridKgPerKwh')),
          carKgPerKm: Number(fd.get('carKgPerKm')),
          foodWasteKgPerKg: Number(fd.get('foodWasteKgPerKg')),
        },
      };
      try {
        await api('/admin/settings', { method: 'PUT', body });
        toast('Settings saved', 'success');
        refreshView();
      } catch (err) {
        toast(err.message, 'error');
      }
    });

    $('#ai-keys-form', slot)?.addEventListener('submit', async (e) => {
      e.preventDefault();
      const fd = new FormData(e.target);
      const body = {};
      for (const provider of ['gemini', 'nvidia', 'openrouter', 'zhipu', 'deepseek']) {
        body[`${provider}Key`] = fd.get(`${provider}Key`);
        body[`${provider}Models`] = fd.get(`${provider}Models`);
      }
      try {
        const res = await api('/admin/ai-keys', { method: 'POST', body });
        toast(
          res.saved?.length ? `AI connected: ${res.saved.join(', ')}` : 'AI model lists saved',
          'success'
        );
        refreshView();
      } catch (err) {
        toast(err.message, 'error');
      }
    });
  }

  if (tab === 'insights') {
    $('#gen-insights', slot)?.addEventListener('click', async (e) => {
      const btn = e.target;
      btn.disabled = true;
      btn.innerHTML = '<span class="spinner"></span> Analysing…';
      try {
        const { insights, snapshot } = await api('/admin/insights');
        const list = (arr) => (arr || []).map((x) => '<li>' + esc(x) + '</li>').join('');
        slot.innerHTML = `<div class="grid-2 even">
          <div class="card insight-headline">
            <div class="section-title"><h2>AI briefing</h2><span class="pill plain">${esc(insights.provider)}</span></div>
            <p style="font-size:15px;line-height:1.55">${esc(insights.headline || '')}</p>
            <p class="small muted" style="margin-top:10px">Fraud watch: ${esc(insights.fraudWatch || 'No signal')}</p>
          </div>
          <div class="insight-grid">
            <div class="insight-card"><h4>Risks</h4><ul>${list(insights.risks)}</ul></div>
            <div class="insight-card"><h4>Opportunities</h4><ul>${list(insights.opportunities)}</ul></div>
            <div class="insight-card"><h4>Recommended actions</h4><ul>${list(insights.recommendedActions)}</ul></div>
            <div class="insight-card"><h4>Snapshot</h4><ul>
              <li>${fmt(snapshot.totalUsers)} users · ${fmt(snapshot.activeUsers)} active</li>
              <li>${fmt(snapshot.actionsVerified)} verified · ${fmt(snapshot.pendingActions)} pending</li>
              <li>${fmt(snapshot.co2eVerified, 1)} kg CO₂e · ${fmt(snapshot.vicsMinted)} VIC minted</li>
              <li>${fmt(snapshot.sponsorAvailable)} VIC sponsor capacity</li>
            </ul></div>
          </div>
        </div>`;
        btn.disabled = false;
      } catch (err) {
        toast(err.message, 'error');
        btn.disabled = false;
        btn.textContent = 'Generate briefing';
      }
    });
  }
}
