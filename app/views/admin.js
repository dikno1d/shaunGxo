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
  ['users', 'Users'],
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
        <div class="stat-card"><div class="ic">${icon('users')}</div><div class="k">Users</div><div class="v">${fmt(stats.users.total)}</div><div class="d">${fmt(stats.users.activeUsers)} active</div></div>
        <div class="stat-card"><div class="ic">${icon('check')}</div><div class="k">Verified actions</div><div class="v">${fmt(stats.actions.verified)}</div><div class="d">${fmt(stats.actions.pending)} pending</div></div>
        <div class="stat-card"><div class="ic">${icon('leaf')}</div><div class="k">CO₂e verified</div><div class="v">${fmt(stats.climate.co2eVerified, 1)}</div><div class="d">kilograms</div></div>
        <div class="stat-card"><div class="ic">${icon('bolt')}</div><div class="k">VICs minted</div><div class="v">${fmt(stats.climate.vicsMinted)}</div><div class="d">${fmt(stats.climate.vicsRedeemed)} redeemed</div></div>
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
            <li>Vision verifier: ${stats.ai.geminiConfigured ? 'Gemini configured' : 'not configured'}</li>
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
              ${
                a.status === 'pending'
                  ? `<div class="aa-actions">
                      <input class="input" type="number" min="0.1" step="0.1" value="${a.vics}" data-vics="${a.id}" />
                      <button class="btn small primary" data-approve="${a.id}">${icon('check')} Approve</button>
                      <button class="btn small danger" data-reject="${a.id}">${icon('x')} Reject</button>
                    </div>`
                  : ''
              }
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
            <thead><tr><th>User</th><th>Role</th><th>Status</th><th>Trust</th><th>Actions</th><th></th></tr></thead>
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
                    <td><button class="btn small ${u.status === 'active' ? 'danger' : 'ghost'}" data-suspend="${u.id}" data-status="${u.status}">${u.status === 'active' ? 'Suspend' : 'Reactivate'}</button></td>
                  </tr>`
                )
                .join('')}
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
    const { settings } = await api('/admin/settings');
    const ai = state.config?.ai || {};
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
            <span class="k">Gemini key</span><span class="v">${ai.geminiConfigured ? 'Configured' : 'Not set'}</span>
            <span class="k">Gemini model</span><span class="v mono small">${esc(ai.geminiModel || '—')}</span>
            <span class="k">DeepSeek key</span><span class="v">${ai.deepseekConfigured ? 'Configured' : 'Not set'}</span>
            <span class="k">DeepSeek model</span><span class="v mono small">${esc(ai.deepseekModel || '—')}</span>
            <span class="k">AI enabled</span><span class="v">${ai.aiEnabled ? 'Yes' : 'No'}</span>
          </div>
          <div class="note-list" style="margin-top:14px">
            <li>opencode is the AI coding agent used to build and maintain this platform.</li>
            <li>Set GEMINI_API_KEY and DEEPSEEK_API_KEY in Render environment variables.</li>
            <li>Without keys the platform automatically falls back to heuristics.</li>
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
          await api('/admin/actions/' + btn.dataset.reject + '/reject', { method: 'POST', body: { note } });
          toast('Action rejected');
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
