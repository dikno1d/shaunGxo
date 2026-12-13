import {
  state,
  $,
  $$,
  esc,
  fmt,
  fmtVic,
  icon,
  api,
  toast,
  pathway,
  pathways,
  statusPill,
  updateBalances,
  wireImage,
} from '../lib.js';

function pathwayFields(p) {
  switch (Number(p)) {
    case 1:
      return `<div class="row">
        <div class="field"><label>Item category</label>
          <select class="select" name="category">
            <option value="smartphone">Smartphone</option><option value="laptop">Laptop / computer</option>
            <option value="appliance">Household appliance</option><option value="fan">Fan / small device</option>
            <option value="garment">Garment / textile</option><option value="shoe">Shoe</option>
            <option value="furniture">Furniture</option><option value="default">Other</option>
          </select></div>
        <div class="field"><label>Quantity repaired</label><input class="input" name="quantity" type="number" min="1" max="3" value="1" /></div>
      </div>
      <div class="field"><label>Repair shop (optional)</label><input class="input" name="repairShop" placeholder="Sita Repair House" /></div>`;
    case 2:
      return `<div class="row">
        <div class="field"><label>Reusable containers</label><input class="input" name="containers" type="number" min="1" max="5" value="1" /></div>
        <div class="field"><label>Merchant code (optional)</label><input class="input" name="merchantCode" placeholder="REFILL-PATAN-07" /></div>
      </div>`;
    case 3:
      return `<div class="row">
        <div class="field"><label>Distance (km)</label><input class="input" name="distanceKm" type="number" min="0.1" step="0.1" placeholder="6.4" required /></div>
        <div class="field"><label>Mode replaced</label>
          <select class="select" name="mode">
            <option value="cycle">Cycling</option><option value="walk">Walking</option>
            <option value="bus">Public bus</option><option value="metro">Metro / transit</option>
            <option value="ev">Electric vehicle</option><option value="carpool">Carpool</option>
          </select></div>
      </div>`;
    case 4:
      return `<div class="row">
        <div class="field"><label>Verified kWh reduction</label><input class="input" name="billDeltaKwh" type="number" min="1" step="1" placeholder="41" required /></div>
        <div class="field"><label>Utility</label><input class="input" name="utility" placeholder="NEA / LPG" /></div>
      </div>
      <p class="small faint">Upload the bill photo so OCR can cross-check the usage delta.</p>`;
    case 5:
      return `<div class="row">
        <div class="field"><label>Hazard type</label>
          <select class="select" name="hazardType">
            <option value="drainage">Blocked storm drain</option><option value="burning">Illegal waste burning</option>
            <option value="heat">Urban heat spot</option><option value="fire">Fire / landslide risk</option>
            <option value="other">Other hazard</option>
          </select></div>
        <div class="field"><label>Severity</label>
          <select class="select" name="severity">
            <option value="low">Low</option><option value="medium" selected>Medium</option>
            <option value="high">High</option><option value="critical">Critical</option>
          </select></div>
      </div>`;
    case 6:
      return `<div class="row">
        <div class="field"><label>Food rescued (kg)</label><input class="input" name="foodKg" type="number" min="0.1" step="0.1" placeholder="4.5" required /></div>
        <div class="field"><label>Recipient (optional)</label><input class="input" name="recipient" placeholder="Community kitchen" /></div>
      </div>`;
    case 7:
      return `<div class="row">
        <div class="field"><label>Weight (kg)</label><input class="input" name="weightKg" type="number" min="0.1" step="0.1" placeholder="3.2" required /></div>
        <div class="field"><label>Material</label>
          <select class="select" name="material">
            <option value="plastic">Plastic</option><option value="metal">Metal</option>
            <option value="paper">Paper / cardboard</option><option value="glass">Glass</option>
            <option value="ewaste">E-waste</option><option value="textile">Textile</option>
            <option value="organic">Organic</option>
          </select></div>
      </div>
      <div class="field"><label>Collection center (optional)</label><input class="input" name="center" placeholder="KTM E-Waste Coop" /></div>`;
    default:
      return '';
  }
}

export async function buildSubmit(params) {
  const initial = Number(params.get('p')) || 1;
  const holder = { image: '', lat: null, lng: null, pathway: initial };
  const ai = state.config?.ai || {};

  const picker = pathways()
    .map(
      (p) => `<div class="pick ${p.id === initial ? 'active' : ''}" data-pick="${p.id}">
        <div class="p-ic">${icon(p.icon)}</div>
        <div><div class="p-title">${esc(p.label)}</div><div class="p-sub">Earn VICs per ${esc(p.unit || 'action')}</div></div>
      </div>`
    )
    .join('');

  const html = `
    <div class="page-head">
      <div><h1>Submit a verified action</h1><p class="sub">AI checks the evidence, then the server computes impact and mints VICs.</p></div>
      <span class="pill plain">${icon('admin')} ${ai.geminiConfigured ? 'Gemini vision active' : ai.deepseekConfigured ? 'DeepSeek reasoning active' : 'Heuristic verifier'}</span>
    </div>
    <div class="card">
      <div class="section-title"><h2>1 · Choose a pathway</h2><span class="hint">7 ways to earn</span></div>
      <div class="pathway-picker">${picker}</div>
    </div>
    <div class="submit-layout">
      <form class="card" id="action-form" style="display:grid;gap:15px">
        <div class="section-title"><h2>2 · Evidence</h2><span class="hint" id="pathway-name">${esc(pathway(initial).label)}</span></div>
        <div class="field"><label>Action title</label><input class="input" name="title" placeholder="Repaired a 2019 smartphone screen" maxlength="160" /></div>
        <div id="dynamic-fields" style="display:grid;gap:14px">${pathwayFields(initial)}</div>
        <div class="field"><label>Description</label><textarea class="textarea" name="description" placeholder="Explain what you did, where, and how it avoided emissions." required></textarea></div>
        <div class="field">
          <label>Photo evidence</label>
          <label class="upload" for="action-image">
            <div class="up-ic">${icon('camera')}</div>
            <div class="up-title">Upload or capture a photo</div>
            <div class="up-sub">Compressed on-device · metadata stripped before upload</div>
            <div id="image-preview"></div>
          </label>
          <input type="file" id="action-image" accept="image/*" capture="environment" hidden />
        </div>
        <div class="field">
          <label>Location</label>
          <div class="geo-row">
            <button type="button" class="btn ghost small" id="geo-btn">${icon('pin')} Use my location</button>
            <span class="geo-tag" id="geo-tag">No location attached</span>
          </div>
        </div>
        <button class="btn primary" type="submit" id="submit-btn">${icon('spark')} Verify &amp; mint VICs</button>
        <p class="small faint">All credit math is server-side. AI never sets the VIC amount directly.</p>
      </form>
      <div style="display:grid;gap:16px">
        <div class="card tight">
          <div class="section-title"><h2>How verification works</h2></div>
          <div class="note-list">
            <li>Perceptual duplicate detection blocks recycled images.</li>
            <li>Vision model checks that the photo matches the claim.</li>
            <li>Physics and metadata cross-checks flag spoofing.</li>
            <li>Impact is computed from emissions factors, then escrow-backed VICs mint.</li>
          </div>
        </div>
        <div id="result-slot"></div>
      </div>
    </div>`;

  return {
    html,
    bind(root) {
      const form = $('#action-form', root);
      const dynamic = $('#dynamic-fields', root);
      const nameEl = $('#pathway-name', root);
      const preview = $('#image-preview', root);

      wireImage($('#action-image', root), preview, holder, 'image');

      $$('.pick', root).forEach((el) =>
        el.addEventListener('click', () => {
          $$('.pick', root).forEach((x) => x.classList.remove('active'));
          el.classList.add('active');
          holder.pathway = Number(el.dataset.pick);
          nameEl.textContent = pathway(holder.pathway).label;
          dynamic.innerHTML = pathwayFields(holder.pathway);
        })
      );

      $('#geo-btn', root).addEventListener('click', () => {
        const tag = $('#geo-tag', root);
        if (!navigator.geolocation) {
          toast('Geolocation is not available in this browser', 'error');
          return;
        }
        tag.textContent = 'Locating…';
        navigator.geolocation.getCurrentPosition(
          (pos) => {
            holder.lat = Number(pos.coords.latitude.toFixed(5));
            holder.lng = Number(pos.coords.longitude.toFixed(5));
            tag.textContent = holder.lat + ', ' + holder.lng;
          },
          () => {
            tag.textContent = 'Location permission denied';
            toast('Could not access location. You can still submit without it.', 'error');
          },
          { enableHighAccuracy: false, timeout: 9000, maximumAge: 300000 }
        );
      });

      form.addEventListener('submit', async (e) => {
        e.preventDefault();
        const btn = $('#submit-btn', root);
        const data = Object.fromEntries(new FormData(form).entries());
        const payload = {
          pathway: holder.pathway,
          title: data.title,
          description: data.description,
          image: holder.image,
          lat: holder.lat,
          lng: holder.lng,
          metadata: {},
        };
        [
          'category', 'quantity', 'repairShop', 'containers', 'merchantCode', 'distanceKm', 'mode',
          'billDeltaKwh', 'utility', 'hazardType', 'severity', 'foodKg', 'recipient', 'weightKg',
          'material', 'center',
        ].forEach((key) => {
          if (data[key] !== undefined && data[key] !== '') payload.metadata[key] = data[key];
        });
        if (!payload.description || payload.description.trim().length < 8) {
          toast('Please describe the action in a little more detail', 'error');
          return;
        }
        btn.disabled = true;
        btn.innerHTML = '<span class="spinner"></span> Verifying evidence…';
        try {
          const res = await api('/actions', { method: 'POST', body: payload });
          state.user.vicsBalance = res.balance;
          state.user.trustScore = res.trustScore;
          updateBalances();
          $('#result-slot', root).innerHTML = resultCard(res);
          form.reset();
          holder.image = '';
          preview.innerHTML = '';
          $('#geo-tag', root).textContent = 'No location attached';
          toast(
            res.action.status === 'verified'
              ? 'Verified — ' + fmtVic(res.action.vics) + ' VIC minted'
              : 'Submitted — status: ' + res.action.status,
            res.action.status === 'verified' ? 'success' : 'info'
          );
        } catch (err) {
          toast(err.message, 'error', 5000);
        } finally {
          btn.disabled = false;
          btn.innerHTML = icon('spark') + ' Verify &amp; mint VICs';
        }
      });
    },
  };
}

function resultCard(res) {
  const a = res.action;
  const v = res.verification || {};
  const flags = v.riskFlags || [];
  return `<div class="result-card">
    <div class="result-head">
      <div>
        <div class="small muted">Impact ${a.status === 'verified' ? 'minted' : 'computed'}</div>
        <div class="result-vics">${a.status === 'verified' ? '+' : ''}${fmtVic(a.vics)} <small>VIC</small></div>
      </div>
      ${statusPill(a.status)}
    </div>
    <div class="kv">
      <span class="k">CO₂e avoided</span><span class="v">${fmt(a.co2eKg, 2)} kg</span>
      <span class="k">AI confidence</span><span class="v">${Math.round((a.confidence || 0) * 100)}%</span>
      <span class="k">Verifier</span><span class="v" style="text-transform:capitalize">${esc(a.verifier)}</span>
      <span class="k">Category</span><span class="v">${esc(a.impactCategory || '—')}</span>
    </div>
    <div class="note-list">
      ${(v.observations || [a.aiReason]).filter(Boolean).map((o) => '<li>' + esc(o) + '</li>').join('')}
      ${a.decisionReason ? '<li>' + esc(a.decisionReason) + '</li>' : ''}
    </div>
    ${flags.length ? '<div class="flags">' + flags.map((f) => '<span class="pill red plain">' + esc(f) + '</span>').join('') + '</div>' : ''}
    <a class="btn ghost small" href="#/ledger">${icon('ledger')} View ledger</a>
  </div>`;
}
