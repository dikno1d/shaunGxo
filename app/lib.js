export const state = {
  user: null,
  config: null,
  authMode: 'login',
  adminTab: 'overview',
  adminActionFilter: 'all',
  adminKycFilter: 'pending',
  lastInsights: null,
};

export const DEFAULT_PATHWAYS = [
  { id: 1, key: 'repair', label: 'Circular Repair & Part Rescue', icon: 'wrench', unit: 'repair' },
  { id: 2, key: 'refill', label: 'Zero-Packaging Refill Check-Ins', icon: 'bottle', unit: 'check-in' },
  { id: 3, key: 'commute', label: 'Low-Carbon Commute & Carpool', icon: 'bike', unit: 'trip' },
  { id: 4, key: 'energy', label: 'Household Electricity & LPG Reduction', icon: 'bolt', unit: 'bill' },
  { id: 5, key: 'hazard', label: 'Civic Climate & Hazard Scouting', icon: 'alert', unit: 'report' },
  { id: 6, key: 'food', label: 'Surplus Food & Crop Rescue', icon: 'leaf', unit: 'rescue' },
  { id: 7, key: 'recycle', label: 'Verified Recycling & E-Waste Drop', icon: 'recycle', unit: 'drop' },
];

const ICONS = {
  leaf: '<path d="M20 4C10 4 4 9 4 17a3 3 0 0 0 3 3c8 0 13-6 13-16Z"/><path d="M4 20c3-7 8-11 14-13"/>',
  wrench: '<path d="M9 3v4M15 3v4M7 7h10v4a5 5 0 0 1-10 0V7Z"/><path d="M12 16v5"/>',
  bottle: '<path d="M10 2h4v3l2 3v12a2 2 0 0 1-2 2h-4a2 2 0 0 1-2-2V8l2-3V2Z"/><path d="M9 13h6"/>',
  bike: '<circle cx="6" cy="17" r="3.4"/><circle cx="18" cy="17" r="3.4"/><path d="M6 17l4-7h4l4 7M10 10h5M12 5h3"/>',
  bolt: '<path d="M13 2 4 14h6l-1 8 9-12h-6l1-8Z"/>',
  alert: '<path d="M12 9v4M12 17h.01"/><path d="M10.3 3.9 2.6 18a2 2 0 0 0 1.7 3h15.4a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0Z"/>',
  recycle: '<path d="M21 12a9 9 0 1 1-2.6-6.4"/><path d="M21 3v6h-6"/>',
  dashboard: '<rect x="3" y="3" width="7" height="9" rx="1.5"/><rect x="14" y="3" width="7" height="5" rx="1.5"/><rect x="14" y="12" width="7" height="9" rx="1.5"/><rect x="3" y="16" width="7" height="5" rx="1.5"/>',
  store: '<path d="M4 9v11h16V9"/><path d="M3 4h18l1 5a3 3 0 0 1-6 0 3 3 0 0 1-6 0 3 3 0 0 1-6 0l1-5Z"/>',
  tree: '<path d="M12 3 6 12h4l-4 6h12l-4-6h4L12 3Z"/><path d="M12 18v3"/>',
  ledger: '<path d="M8 6h13M8 12h13M8 18h13"/><path d="M3 6h.01M3 12h.01M3 18h.01"/>',
  admin: '<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6l8-3Z"/><path d="M9 12l2 2 4-4"/>',
  logout: '<path d="M15 4h3a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-3"/><path d="M10 17l5-5-5-5M15 12H3"/>',
  camera: '<path d="M4 8h3l2-3h6l2 3h3v11H4V8Z"/><circle cx="12" cy="13" r="3.5"/>',
  pin: '<path d="M12 21s7-6 7-12a7 7 0 1 0-14 0c0 6 7 12 7 12Z"/><circle cx="12" cy="9" r="2.5"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  check: '<path d="M20 6 9 17l-5-5"/>',
  x: '<path d="M18 6 6 18M6 6l12 12"/>',
  spark: '<path d="M12 3v4M12 17v4M3 12h4M17 12h4M5.6 5.6l2.8 2.8M15.6 15.6l2.8 2.8M18.4 5.6l-2.8 2.8M8.4 15.6l-2.8 2.8"/>',
  arrow: '<path d="M5 12h14M13 6l6 6-6 6"/>',
  menu: '<path d="M4 7h16M4 12h16M4 17h16"/>',
  users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0"/><path d="M16 4.5a3.5 3.5 0 0 1 0 7M17 14a6 6 0 0 1 4.5 6"/>',
  globe: '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3 3 15 0 18-3-3-3-15 0-18Z"/>',
  settings: '<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.9l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.9-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1-1.5 1.7 1.7 0 0 0-1.9.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.9 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1 1.7 1.7 0 0 0-.3-1.9l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.9.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.9-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.9V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1Z"/>',
  chart: '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
  money: '<rect x="3" y="6" width="18" height="12" rx="2"/><circle cx="12" cy="12" r="2.5"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  refresh: '<path d="M21 12a9 9 0 1 1-2.6-6.4"/><path d="M21 3v6h-6"/>',
};

export function icon(name, cls = 'icon') {
  const path = ICONS[name] || ICONS.leaf;
  return '<svg class="' + cls + '" viewBox="0 0 24 24" aria-hidden="true">' + path + '</svg>';
}

export const $ = (sel, root = document) => root.querySelector(sel);
export const $$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));

export const esc = (s) =>
  String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

export function fmt(n, dp = 0) {
  return (Number(n) || 0).toLocaleString(undefined, { maximumFractionDigits: dp, minimumFractionDigits: 0 });
}
export function fmtVic(n) {
  return (Number(n) || 0).toLocaleString(undefined, { maximumFractionDigits: 2, minimumFractionDigits: 0 });
}
export function timeAgo(iso) {
  const diff = Date.now() - new Date(iso).getTime();
  const mins = Math.floor(diff / 60000);
  if (mins < 1) return 'just now';
  if (mins < 60) return mins + 'm ago';
  const hrs = Math.floor(mins / 60);
  if (hrs < 24) return hrs + 'h ago';
  const days = Math.floor(hrs / 24);
  if (days < 30) return days + 'd ago';
  return new Date(iso).toLocaleDateString(undefined, { month: 'short', day: 'numeric', year: 'numeric' });
}
export function shortDate(iso) {
  return new Date(iso).toLocaleDateString(undefined, { month: 'short', day: 'numeric' });
}
export function initials(name) {
  return String(name || '?')
    .split(/\s+/)
    .map((w) => w[0])
    .filter(Boolean)
    .slice(0, 2)
    .join('')
    .toUpperCase();
}
export function pathways() {
  return state.config?.pathways?.length ? state.config.pathways : DEFAULT_PATHWAYS;
}
export function pathway(id) {
  return pathways().find((p) => Number(p.id) === Number(id)) || { id, label: 'Pathway ' + id, icon: 'leaf' };
}
export function iconForPathway(id) {
  return pathway(id).icon || 'leaf';
}
export function statusPill(status) {
  const cls =
    status === 'verified' || status === 'thriving' || status === 'active'
      ? ''
      : status === 'pending'
        ? 'amber'
        : status === 'rejected' || status === 'at-risk' || status === 'suspended'
          ? 'red'
          : status === 'sold' || status === 'removed' || status === 'removed_by_admin'
            ? 'muted'
            : 'blue';
  return '<span class="pill ' + cls + '">' + esc(status) + '</span>';
}
export function roleLabel(role) {
  return { user: 'Citizen', merchant: 'Circular merchant', ngo: 'NGO partner', admin: 'Admin' }[role] || role;
}

export async function api(path, { method = 'GET', body, token = true } = {}) {
  const headers = {};
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const t = token ? localStorage.getItem('bp_token') : null;
  if (t) headers.Authorization = 'Bearer ' + t;
  const res = await fetch('/api' + path, {
    method,
    headers,
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  let data = {};
  try {
    data = await res.json();
  } catch {
    data = {};
  }
  if (!res.ok) {
    if (res.status === 401 && t) logout();
    const err = new Error(data.error || 'Request failed (' + res.status + ')');
    err.status = res.status;
    err.code = data.code;
    throw err;
  }
  return data;
}

export function toast(message, type = 'info', ms = 3800) {
  const host = document.getElementById('toast-host');
  if (!host) return;
  const el = document.createElement('div');
  el.className = 'toast ' + (type === 'error' ? 'error' : type === 'success' ? 'success' : '');
  el.textContent = message;
  host.appendChild(el);
  setTimeout(() => {
    el.style.opacity = '0';
    el.style.transition = 'opacity .25s ease';
    setTimeout(() => el.remove(), 260);
  }, ms);
}

export function updateBalances() {
  const bal = fmtVic(state.user?.vicsBalance);
  $$('[data-balance]').forEach((el) => {
    el.textContent = bal;
  });
}

export function logout() {
  localStorage.removeItem('bp_token');
  state.user = null;
  state.config = null;
  if (window.location.hash === '#/login') refreshView();
  else window.location.hash = '#/login';
}

export function refreshView() {
  if (typeof window.__bpRefresh === 'function') window.__bpRefresh();
}

export function navigate(hash) {
  if (window.location.hash === hash) refreshView();
  else window.location.hash = hash;
}

export function downscale(file, max = 1000, quality = 0.72) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => {
      const img = new Image();
      img.onload = () => {
        let { width, height } = img;
        const scale = Math.min(1, max / Math.max(width, height));
        width = Math.round(width * scale);
        height = Math.round(height * scale);
        const canvas = document.createElement('canvas');
        canvas.width = width;
        canvas.height = height;
        canvas.getContext('2d').drawImage(img, 0, 0, width, height);
        resolve(canvas.toDataURL('image/jpeg', quality));
      };
      img.onerror = () => reject(new Error('Could not read image'));
      img.src = reader.result;
    };
    reader.onerror = () => reject(new Error('Could not read file'));
    reader.readAsDataURL(file);
  });
}

export function wireImage(input, preview, holder, key = 'image') {
  if (!input) return;
  input.addEventListener('change', async () => {
    const file = input.files?.[0];
    if (!file) return;
    if (!file.type.startsWith('image/')) {
      toast('Please choose an image file', 'error');
      return;
    }
    try {
      const data = await downscale(file);
      holder[key] = data;
      if (preview) preview.innerHTML = '<img src="' + data + '" alt="Preview" />';
    } catch (err) {
      toast(err.message, 'error');
    }
  });
}

export function drawLine(canvas, points, { color = '#34d399', fill = 'rgba(52,211,153,0.18)', key = 'value' } = {}) {
  if (!canvas) return;
  const parent = canvas.parentElement;
  const w = parent.clientWidth || 600;
  const h = parent.clientHeight || 190;
  const dpr = window.devicePixelRatio || 1;
  canvas.width = w * dpr;
  canvas.height = h * dpr;
  canvas.style.width = w + 'px';
  canvas.style.height = h + 'px';
  const ctx = canvas.getContext('2d');
  ctx.scale(dpr, dpr);
  ctx.clearRect(0, 0, w, h);

  const pad = { l: 10, r: 10, t: 14, b: 24 };
  const values = (points || []).map((p) => Number(p[key]) || 0);
  const max = Math.max(1, ...values);
  const plotW = w - pad.l - pad.r;
  const plotH = h - pad.t - pad.b;
  const x = (i) => pad.l + (values.length <= 1 ? 0 : (i / (values.length - 1)) * plotW);
  const y = (v) => pad.t + plotH - (v / max) * plotH;

  ctx.strokeStyle = 'rgba(255,255,255,0.06)';
  ctx.lineWidth = 1;
  for (let i = 0; i <= 3; i += 1) {
    const yy = pad.t + (plotH / 3) * i;
    ctx.beginPath();
    ctx.moveTo(pad.l, yy);
    ctx.lineTo(w - pad.r, yy);
    ctx.stroke();
  }
  if (!values.length) return;

  const grad = ctx.createLinearGradient(0, pad.t, 0, h - pad.b);
  grad.addColorStop(0, fill);
  grad.addColorStop(1, 'rgba(52,211,153,0)');
  ctx.beginPath();
  ctx.moveTo(x(0), h - pad.b);
  values.forEach((v, i) => ctx.lineTo(x(i), y(v)));
  ctx.lineTo(x(values.length - 1), h - pad.b);
  ctx.closePath();
  ctx.fillStyle = grad;
  ctx.fill();

  ctx.beginPath();
  values.forEach((v, i) => (i === 0 ? ctx.moveTo(x(i), y(v)) : ctx.lineTo(x(i), y(v))));
  ctx.strokeStyle = color;
  ctx.lineWidth = 2;
  ctx.lineJoin = 'round';
  ctx.stroke();

  ctx.fillStyle = color;
  values.forEach((v, i) => {
    if (values.length <= 20 || i % Math.ceil(values.length / 14) === 0) {
      ctx.beginPath();
      ctx.arc(x(i), y(v), 2.3, 0, Math.PI * 2);
      ctx.fill();
    }
  });

  ctx.fillStyle = 'rgba(143,179,163,0.85)';
  ctx.font = '10px Inter, sans-serif';
  ctx.textBaseline = 'top';
  if (points.length > 1) {
    [0, Math.floor(points.length / 2), points.length - 1].forEach((i) => {
      const label = points[i].day ? shortDate(points[i].day) : '';
      if (!label) return;
      const tw = ctx.measureText(label).width;
      const tx = Math.min(Math.max(x(i) - tw / 2, pad.l), w - pad.r - tw);
      ctx.fillText(label, tx, h - pad.b + 7);
    });
  }
}
