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
  pathway,
  pathways,
  statusPill,
  iconForPathway,
  drawLine,
  navigate,
} from '../lib.js';

export async function buildDashboard() {
  const [summary, lbData] = await Promise.all([
    api('/users/me/summary'),
    api('/actions/leaderboard', { token: false }).catch(() => ({ leaderboard: [] })),
  ]);
  state.user.vicsBalance = summary.user.vicsBalance;
  state.user.trustScore = summary.user.trustScore;
  state.user.totalCo2eSaved = summary.user.totalCo2eSaved;

  const h = new Date().getHours();
  const greeting = h < 12 ? 'Good morning' : h < 18 ? 'Good afternoon' : 'Good evening';
  const firstName = (summary.user.name || '').split(' ')[0];
  const wp = summary.byPathway || {};
  const maxPathway = Math.max(1, ...Object.values(wp).map(Number));

  const pathwayRows = pathways()
    .map((p) => {
      const value = Number(wp[p.id] || 0);
      const pct = Math.round((value / maxPathway) * 100);
      return `<div class="pathway-row">
        <span style="color:var(--emerald-2)">${icon(p.icon)}</span>
        <div>
          <div class="small" style="margin-bottom:5px">${esc(p.label)}</div>
          <div class="bar"><i style="width:${value > 0 ? Math.max(pct, 6) : 0}%"></i></div>
        </div>
        <span class="small mono muted">${fmt(value, 1)}</span>
      </div>`;
    })
    .join('');

  const recent = summary.recent || [];
  const recentHtml = recent.length
    ? recent
        .map(
          (a) => `<div class="activity">
            <div class="a-ic">${icon(iconForPathway(a.pathway))}</div>
            <div class="a-main">
              <div class="a-title">${esc(a.title)}</div>
              <div class="a-meta">${esc(pathway(a.pathway).label)} · ${timeAgo(a.createdAt)}</div>
            </div>
            <div class="a-val">${a.status === 'verified' ? '+' + fmtVic(a.vics) + ' VIC' : statusPill(a.status)}</div>
          </div>`
        )
        .join('')
    : '<div class="empty">No actions yet. Submit your first verified action to start earning.</div>';

  const quick = pathways()
    .map(
      (p) => `<div class="quick-card" data-pathway="${p.id}">
        <div class="q-ic">${icon(p.icon)}</div>
        <div class="q-title">${esc(p.label)}</div>
        <div class="q-meta">Earn VICs per ${esc(p.unit || 'action')}</div>
      </div>`
    )
    .join('');

  const leaderboard =
    (lbData.leaderboard || [])
      .map(
        (r) => `<div class="lb-row">
          <span class="lb-rank">${r.rank}</span>
          <span class="lb-name">${esc(r.name)}</span>
          <span class="lb-val">${fmt(r.co2eSaved, 1)} kg</span>
        </div>`
      )
      .join('') || '<div class="empty">Leaderboard warms up as actions verify.</div>';

  const sponsors = summary.sponsorCapacity || { committed: 0, allocated: 0, available: 0 };
  const sponsorPct = sponsors.committed ? Math.min(100, (sponsors.allocated / sponsors.committed) * 100) : 0;

  const html = `
    <div class="page-head">
      <div>
        <h1>${greeting}, ${esc(firstName)}</h1>
        <p class="sub">Here is your verified climate impact${state.user.role === 'admin' ? ' · admin demo account' : ''}.</p>
      </div>
      <div class="row" style="flex:0 1 auto">
        <a class="btn primary" href="#/submit">${icon('camera')} Submit action</a>
        <a class="btn ghost" href="#/ledger">${icon('ledger')} Redeem</a>
      </div>
    </div>

    <div class="stat-grid">
      <div class="stat-card">
        <div class="ic">${icon('bolt')}</div>
        <div class="k">VIC balance</div>
        <div class="v">${fmtVic(summary.user.vicsBalance)}</div>
        <div class="d">1 VIC = 1 kg CO₂e avoided</div>
      </div>
      <div class="stat-card">
        <div class="ic">${icon('leaf')}</div>
        <div class="k">CO₂e saved</div>
        <div class="v">${fmt(summary.user.totalCo2eSaved, 1)}</div>
        <div class="d">kilograms verified</div>
      </div>
      <div class="stat-card">
        <div class="ic">${icon('check')}</div>
        <div class="k">Verified actions</div>
        <div class="v">${fmt(summary.counts.verified)}</div>
        <div class="d">${summary.counts.pending} awaiting review</div>
      </div>
      <div class="stat-card">
        <div class="ic">${icon('admin')}</div>
        <div class="k">Trust score</div>
        <div class="v">${fmt(summary.user.trustScore)}</div>
        <div class="d">${summary.rank ? 'Rank #' + summary.rank + ' in community' : 'Community member'}</div>
      </div>
    </div>

    <div class="grid-2">
      <div class="card">
        <div class="section-title"><h2>Verified impact · last 14 days</h2><span class="hint">kg CO₂e</span></div>
        <div class="chart-wrap"><canvas id="dash-chart"></canvas></div>
        <div class="legend"><span><i class="dot"></i> Verified CO₂e avoided</span></div>
      </div>
      <div class="card">
        <div class="section-title"><h2>Impact by pathway</h2><span class="hint">kg CO₂e</span></div>
        <div class="pathway-list">${pathwayRows}</div>
      </div>
    </div>

    <div class="grid-2">
      <div class="card">
        <div class="section-title"><h2>Quick submit</h2><span class="hint">Pick a pathway</span></div>
        <div class="quick-grid">${quick}</div>
      </div>
      <div style="display:grid;gap:18px">
        <div class="card">
          <div class="section-title"><h2>Sponsor escrow</h2><span class="hint">Backing every VIC</span></div>
          <div class="kv">
            <span class="k">Committed</span><span class="v">${fmt(sponsors.committed)} VIC</span>
            <span class="k">Minted</span><span class="v">${fmt(sponsors.allocated)} VIC</span>
            <span class="k">Available</span><span class="v" style="color:var(--emerald-2)">${fmt(sponsors.available)} VIC</span>
          </div>
          <div class="bar" style="margin-top:12px"><i style="width:${Math.max(2, sponsorPct)}%"></i></div>
          <p class="small faint" style="margin-top:8px">Credits are always minted against pre-committed sponsor funds.</p>
        </div>
        <div class="card">
          <div class="section-title"><h2>Community leaders</h2><span class="hint">kg CO₂e</span></div>
          <div class="leaderboard">${leaderboard}</div>
        </div>
      </div>
    </div>

    <div class="card">
      <div class="section-title"><h2>Recent activity</h2><a class="small" href="#/ledger" style="color:var(--emerald-2)">Full ledger →</a></div>
      <div class="activity-list">${recentHtml}</div>
    </div>`;

  return {
    html,
    bind(root) {
      drawLine(root.querySelector('#dash-chart'), summary.daily || [], { key: 'co2e' });
      $$('.quick-card', root).forEach((card) =>
        card.addEventListener('click', () => navigate('#/submit?p=' + card.dataset.pathway))
      );
    },
  };
}
