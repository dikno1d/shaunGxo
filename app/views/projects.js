import {
  state,
  $,
  $$,
  esc,
  fmt,
  fmtVic,
  timeAgo,
  shortDate,
  icon,
  api,
  toast,
  statusPill,
  updateBalances,
  navigate,
} from '../lib.js';

export async function buildProjects() {
  const { projects, totals } = await api('/projects', { token: false });

  const cards = projects
    .map((p) => {
      const deg = Math.round((p.currentNdvi || 0) * 360);
      const tranches = (p.tranches || [])
        .map(
          (t) => `<div class="tranche ${t.released ? 'released' : ''}">
            <b>${t.pct}%</b>${t.released ? 'Released' : '~' + fmt(t.amount, 0) + ' VIC'}
          </div>`
        )
        .join('');
      return `<div class="project-card ${p.status === 'at-risk' ? 'at-risk' : ''}">
        <div class="project-top">
          <div><h3>${esc(p.name)}</h3><div class="project-loc">${esc(p.location)} · ${fmt(p.areaHa, 1)} ha</div></div>
          ${statusPill(p.status)}
        </div>
        <div class="ndvi-box">
          <div class="ndvi-gauge" style="background:conic-gradient(#34d399 ${deg}deg, rgba(255,255,255,.08) ${deg}deg)"><span>${Number(p.currentNdvi).toFixed(2)}</span></div>
          <div class="ndvi-meta">
            <div>NDVI baseline <b>${Number(p.baselineNdvi).toFixed(2)}</b></div>
            <div>Canopy survival <b>${fmt(p.survivalPct)}%</b></div>
            <div>Native species <b style="font-weight:500">${esc(p.nativeSpecies || '—')}</b></div>
          </div>
        </div>
        <div class="tranche-row">${tranches}</div>
        <div class="kv">
          <span class="k">Escrow</span><span class="v">${fmt(p.escrowVics, 0)} VIC</span>
          <span class="k">Released</span><span class="v">${fmt(p.releasedVics, 0)} VIC</span>
        </div>
        <div class="alloc-row">
          <input class="input" type="number" min="1" placeholder="VIC to allocate" data-alloc-input="${p.id}" />
          <button class="btn small primary" data-alloc="${p.id}">Allocate</button>
        </div>
        <div class="project-foot">
          <span>${p.lastAuditAt ? 'Audited ' + timeAgo(p.lastAuditAt) + ' · ' + esc(p.lastAuditSource) : 'Not yet audited by satellite'}</span>
          <button class="btn small ghost" data-history="${p.id}">History</button>
        </div>
        <div class="history-list" id="hist-${p.id}" style="display:none">
          ${(p.history || [])
            .slice(-8)
            .reverse()
            .map((h) => `<div><span>${shortDate(h.at)} · ${esc(h.note)}</span><b>${Number(h.ndvi).toFixed(3)}</b></div>`)
            .join('')}
        </div>
      </div>`;
    })
    .join('');

  const html = `
    <div class="page-head">
      <div><h1>Restoration vaults</h1><p class="sub">NGO funding releases in tranches only when satellite vegetation indices prove survival.</p></div>
      <span class="pill plain">${icon('globe')} Sentinel-level NDVI audits</span>
    </div>
    <div class="stat-grid">
      <div class="stat-card"><div class="ic">${icon('tree')}</div><div class="k">Restoration sites</div><div class="v">${fmt(totals.sites)}</div><div class="d">${fmt(totals.areaHa, 1)} hectares</div></div>
      <div class="stat-card"><div class="ic">${icon('money')}</div><div class="k">Escrowed</div><div class="v">${fmt(totals.escrowVics, 0)}</div><div class="d">VIC allocated</div></div>
      <div class="stat-card"><div class="ic">${icon('check')}</div><div class="k">Released</div><div class="v">${fmt(totals.releasedVics, 0)}</div><div class="d">VIC paid to NGOs</div></div>
      <div class="stat-card"><div class="ic">${icon('bolt')}</div><div class="k">Your balance</div><div class="v">${fmtVic(state.user.vicsBalance)}</div><div class="d">VIC available</div></div>
    </div>
    <div class="project-grid">${cards || '<div class="empty">No restoration projects yet.</div>'}</div>`;

  return {
    html,
    bind(root) {
      $$('[data-history]', root).forEach((btn) =>
        btn.addEventListener('click', () => {
          const el = $('#hist-' + btn.dataset.history, root);
          el.style.display = el.style.display === 'none' ? 'grid' : 'none';
        })
      );
      $$('[data-alloc]', root).forEach((btn) =>
        btn.addEventListener('click', async () => {
          const id = btn.dataset.alloc;
          const input = $('[data-alloc-input="' + id + '"]', root);
          const amount = Number(input.value);
          if (!amount || amount <= 0) return toast('Enter a VIC amount', 'error');
          btn.disabled = true;
          try {
            const res = await api('/projects/' + id + '/allocate', { method: 'POST', body: { amount } });
            state.user.vicsBalance = res.balance;
            updateBalances();
            toast('Allocated ' + fmtVic(amount) + ' VIC to restoration', 'success');
            navigate('#/projects');
          } catch (err) {
            toast(err.message, 'error');
            btn.disabled = false;
          }
        })
      );
    },
  };
}
