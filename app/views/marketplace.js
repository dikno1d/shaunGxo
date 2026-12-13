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
  navigate,
  wireImage,
} from '../lib.js';

export async function buildMarketplace(params) {
  const category = params.get('c') || '';
  const { listings } = await api(
    '/marketplace' + (category ? '?category=' + encodeURIComponent(category) : ''),
    { token: false }
  );
  const cats = ['', 'electronics', 'appliance', 'textile', 'food', 'furniture', 'other'];

  const cards = listings.length
    ? listings
        .map((l) => {
          const sold = l.status !== 'active';
          const isSeller = l.sellerId === state.user.id;
          return `<div class="market-card">
            <div class="market-img">${l.image ? `<img src="${l.image}" alt="${esc(l.title)}" />` : icon('store')}</div>
            <div class="market-body">
              <div class="chip-row">
                <span class="pill plain">${esc(l.category)}</span>
                ${sold ? `<span class="pill muted">${esc(l.status)}</span>` : `<span class="pill plain">${icon('bolt')} +${fmtVic(l.vicsBonus)} VIC</span>`}
              </div>
              <h3>${esc(l.title)}</h3>
              <p class="desc">${esc(l.description)}</p>
              <div class="small faint">by ${esc(l.sellerName)} · trust ${l.sellerTrust ?? '—'}</div>
              <div class="price-row">
                <div class="price">${fmt(l.priceLocal)}<small>NPR</small></div>
                ${
                  sold
                    ? '<span class="pill muted">sold</span>'
                    : isSeller
                      ? `<button class="btn small ghost" data-remove="${l.id}">Remove</button>`
                      : `<button class="btn small primary" data-buy="${l.id}">Buy</button>`
                }
              </div>
            </div>
          </div>`;
        })
        .join('')
    : '<div class="empty">No listings yet. Be the first to list a repair, refill or rescued item.</div>';

  const html = `
    <div class="page-head">
      <div><h1>Circular marketplace</h1><p class="sub">Buy repaired, refilled and rescued goods — the seller earns a VIC bonus.</p></div>
      <button class="btn primary" id="toggle-form">${icon('plus')} New listing</button>
    </div>
    <div class="card" id="create-card" style="display:none">
      <div class="section-title"><h2>List a circular item</h2><span class="hint">No new retail products</span></div>
      <form id="listing-form" style="display:grid;gap:14px">
        <div class="row">
          <div class="field"><label>Title</label><input class="input" name="title" required placeholder="Refurbished iPhone 11" /></div>
          <div class="field"><label>Category</label>
            <select class="select" name="category">
              <option value="electronics">Electronics</option><option value="appliance">Appliance</option>
              <option value="textile">Textile</option><option value="food">Food surplus</option>
              <option value="furniture">Furniture</option><option value="other">Other</option>
            </select></div>
        </div>
        <div class="row">
          <div class="field"><label>Price (NPR)</label><input class="input" name="priceLocal" type="number" min="1" required placeholder="2200" /></div>
          <div class="field"><label>VIC bonus</label><input class="input" name="vicsBonus" type="number" min="0" max="100" value="5" /></div>
        </div>
        <div class="field"><label>Description</label><textarea class="textarea" name="description" required placeholder="What was repaired or rescued? Include condition and warranty."></textarea></div>
        <div class="field">
          <label>Photo</label>
          <label class="upload" for="listing-image"><div class="up-ic">${icon('camera')}</div><div class="up-title">Add a photo</div><div id="listing-preview"></div></label>
          <input type="file" id="listing-image" accept="image/*" hidden />
        </div>
        <button class="btn primary" type="submit">Publish listing</button>
      </form>
    </div>
    <div class="filter-row">
      ${cats
        .map(
          (c) =>
            `<button class="filter-chip ${category === c ? 'active' : ''}" data-cat="${c}">${c ? esc(c) : 'All'}</button>`
        )
        .join('')}
    </div>
    <div class="market-grid">${cards}</div>`;

  return {
    html,
    bind(root) {
      const holder = { image: '' };
      const formCard = $('#create-card', root);
      $('#toggle-form', root)?.addEventListener('click', () => {
        formCard.style.display = formCard.style.display === 'none' ? 'block' : 'none';
      });
      wireImage($('#listing-image', root), $('#listing-preview', root), holder, 'image');
      $('#listing-form', root)?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const payload = Object.fromEntries(new FormData(e.target).entries());
        payload.image = holder.image;
        try {
          await api('/marketplace', { method: 'POST', body: payload });
          toast('Listing published', 'success');
          navigate('#/marketplace');
        } catch (err) {
          toast(err.message, 'error');
        }
      });
      $$('[data-cat]', root).forEach((btn) =>
        btn.addEventListener('click', () => navigate('#/marketplace?c=' + btn.dataset.cat))
      );
      $$('[data-buy]', root).forEach((btn) =>
        btn.addEventListener('click', async () => {
          if (!confirm('Confirm this purchase? Payment is simulated in the demo.')) return;
          btn.disabled = true;
          try {
            const res = await api('/marketplace/' + btn.dataset.buy + '/buy', { method: 'POST' });
            toast('Purchased. Seller earned ' + fmtVic(res.sellerBonusVics) + ' VIC bonus.', 'success');
            navigate('#/marketplace');
          } catch (err) {
            toast(err.message, 'error');
            btn.disabled = false;
          }
        })
      );
      $$('[data-remove]', root).forEach((btn) =>
        btn.addEventListener('click', async () => {
          if (!confirm('Remove this listing?')) return;
          try {
            await api('/marketplace/' + btn.dataset.remove, { method: 'DELETE' });
            toast('Listing removed');
            navigate('#/marketplace');
          } catch (err) {
            toast(err.message, 'error');
          }
        })
      );
    },
  };
}
