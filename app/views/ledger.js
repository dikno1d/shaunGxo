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
  updateBalances,
  navigate,
} from '../lib.js';

const REDEEM_TYPES = [
  { type: 'repair_discount', title: 'Repair discount', sub: '15–30% off at partner repair shops' },
  { type: 'refill_rebate', title: 'Refill rebate', sub: 'Instant checkout discount at refill stores' },
  { type: 'transit_voucher', title: 'Transit voucher', sub: 'Bus / metro partner cashback' },
  { type: 'utility_cashback', title: 'Utility cashback', sub: 'Credit toward electricity or LPG' },
  { type: 'wallet_cashback', title: 'Wallet cashback', sub: 'Partner e-wallet payout' },
  { type: 'restoration', title: 'Restoration', sub: 'Route credits to a project vault' },
];

export async function buildLedger() {
  const [{ ledger, balance }, summary] = await Promise.all([
    api('/users/me/ledger'),
    api('/users/me/summary'),
  ]);
  state.user.vicsBalance = balance;

  const rows = ledger.length
    ? ledger
        .map(
          (l) => `<tr>
            <td>${shortDate(l.createdAt)}<div class="small faint">${timeAgo(l.createdAt)}</div></td>
            <td><span class="pill ${l.type === 'mint' ? '' : l.type === 'redeem' ? 'red' : 'blue'} plain">${esc(l.type)}</span></td>
            <td>${esc(l.note)}</td>
            <td class="mono ${l.amountVics >= 0 ? 'amount-pos' : 'amount-neg'}">${l.amountVics >= 0 ? '+' : ''}${fmtVic(l.amountVics)}</td>
            <td class="mono muted">${fmtVic(l.balanceAfter)}</td>
          </tr>`
        )
        .join('')
    : '<tr><td colspan="5"><div class="empty">No ledger entries yet.</div></td></tr>';

  const redeem = REDEEM_TYPES.map(
    (r) => `<div class="redeem-card">
      <div class="r-title">${esc(r.title)}</div>
      <div class="r-sub">${esc(r.sub)}</div>
      <button class="btn small ghost" data-redeem="${r.type}">Redeem</button>
    </div>`
  ).join('');

  const html = `
    <div class="page-head">
      <div><h1>VIC ledger</h1><p class="sub">Every credit is minted against escrow and permanently retired when redeemed.</p></div>
      <span class="balance-chip">${icon('bolt')} <span data-balance>${fmtVic(balance)}</span> VIC</span>
    </div>
    <div class="stat-grid">
      <div class="stat-card"><div class="ic">${icon('bolt')}</div><div class="k">Available</div><div class="v">${fmtVic(balance)}</div><div class="d">VIC to spend</div></div>
      <div class="stat-card"><div class="ic">${icon('chart')}</div><div class="k">Total earned</div><div class="v">${fmtVic(summary.user.totalVicsEarned)}</div><div class="d">lifetime VIC</div></div>
      <div class="stat-card"><div class="ic">${icon('leaf')}</div><div class="k">CO₂e avoided</div><div class="v">${fmt(summary.user.totalCo2eSaved, 1)}</div><div class="d">kilograms</div></div>
      <div class="stat-card"><div class="ic">${icon('admin')}</div><div class="k">Trust score</div><div class="v">${fmt(summary.user.trustScore)}</div><div class="d">anti-fraud standing</div></div>
    </div>
    <div class="card">
      <div class="section-title"><h2>Redeem credits</h2><span class="hint">Burn VICs for real value</span></div>
      <div class="redeem-grid">${redeem}</div>
    </div>
    <div class="card tight">
      <div class="section-title"><h2>Transaction history</h2><span class="hint">${ledger.length} entries</span></div>
      <div class="table-wrap">
        <table>
          <thead><tr><th>Date</th><th>Type</th><th>Note</th><th>VIC</th><th>Balance</th></tr></thead>
          <tbody>${rows}</tbody>
        </table>
      </div>
    </div>`;

  return {
    html,
    bind(root) {
      $$('[data-redeem]', root).forEach((btn) =>
        btn.addEventListener('click', async () => {
          const type = btn.dataset.redeem;
          const raw = prompt(
            'How many VICs do you want to redeem for ' +
              type.replace(/_/g, ' ') +
              '? (Balance: ' +
              fmtVic(balance) +
              ')',
            String(Math.min(10, Math.floor(Number(balance) || 0)))
          );
          if (raw === null) return;
          const amount = Number(raw);
          if (!amount || amount <= 0) return toast('Enter a valid amount', 'error');
          btn.disabled = true;
          try {
            const res = await api('/users/me/redeem', { method: 'POST', body: { amount, type } });
            state.user.vicsBalance = res.balance;
            updateBalances();
            toast('Redeemed ' + fmtVic(amount) + ' VIC for ' + type.replace(/_/g, ' '), 'success');
            navigate('#/ledger');
          } catch (err) {
            toast(err.message, 'error');
            btn.disabled = false;
          }
        })
      );
    },
  };
}
