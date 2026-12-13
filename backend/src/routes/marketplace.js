import { Router } from 'express';
import { db, save, nextId, findUserById, publicUser, audit } from '../db.js';
import { authRequired } from '../auth.js';
import { mintVics } from '../economics.js';
import { str, toNum, round, clamp } from '../util.js';

const router = Router();

function decorate(listing) {
  const seller = findUserById(listing.sellerId);
  return {
    ...listing,
    image: listing.image ? listing.image : '',
    sellerName: seller?.name || 'Unknown',
    sellerTrust: seller?.trustScore ?? null,
    sellerRole: seller?.role || 'user',
    commissionEstimate: round((toNum(listing.priceLocal) * db.settings.merchantCommissionPct) / 100, 2),
  };
}

router.get('/', (req, res) => {
  const category = str(req.query.category, 30);
  let items = [...db.listings];
  if (category) items = items.filter((l) => l.category === category);
  items = items
    .sort((a, b) => {
      if (a.status === b.status) return new Date(b.createdAt) - new Date(a.createdAt);
      return a.status === 'active' ? -1 : 1;
    })
    .slice(0, 100)
    .map(decorate);
  res.json({ listings: items, categories: [...new Set(db.listings.map((l) => l.category))] });
});

router.get('/mine', authRequired, (req, res) => {
  const items = db.listings
    .filter((l) => l.sellerId === req.user.id)
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .map(decorate);
  res.json({ listings: items });
});

router.post('/', authRequired, (req, res) => {
  const title = str(req.body?.title, 120);
  const description = str(req.body?.description, 800);
  const category = str(req.body?.category, 30) || 'other';
  const priceLocal = clamp(toNum(req.body?.priceLocal, 0), 0, 10_000_000);
  const vicsBonus = clamp(toNum(req.body?.vicsBonus, 0), 0, 100);
  const image = typeof req.body?.image === 'string' && req.body.image.startsWith('data:image/')
    ? req.body.image
    : '';

  if (title.length < 4) return res.status(400).json({ error: 'Title is too short' });
  if (description.length < 10) return res.status(400).json({ error: 'Description is too short' });
  if (priceLocal <= 0) return res.status(400).json({ error: 'Price must be greater than zero' });
  if (image.length > 5_000_000) return res.status(413).json({ error: 'Image too large' });

  const listing = {
    id: nextId('lst'),
    sellerId: req.user.id,
    title,
    description,
    category,
    priceLocal: round(priceLocal, 2),
    vicsBonus: round(vicsBonus, 2),
    image,
    status: 'active',
    createdAt: new Date().toISOString(),
  };
  db.listings.unshift(listing);
  audit(req.user.id, 'listing.create', `Created listing: ${title}`);
  save();
  res.status(201).json({ listing: decorate(listing) });
});

router.post('/:id/buy', authRequired, (req, res) => {
  const listing = db.listings.find((l) => l.id === req.params.id);
  if (!listing) return res.status(404).json({ error: 'Listing not found' });
  if (listing.status !== 'active') return res.status(400).json({ error: 'Listing is not available' });
  if (listing.sellerId === req.user.id) return res.status(400).json({ error: 'You cannot buy your own listing' });

  const seller = findUserById(listing.sellerId);
  listing.status = 'sold';
  listing.buyerId = req.user.id;
  listing.soldAt = new Date().toISOString();
  const commission = round((toNum(listing.priceLocal) * db.settings.merchantCommissionPct) / 100, 2);
  listing.commission = commission;

  let bonusEntry = null;
  if (seller && toNum(listing.vicsBonus) > 0) {
    try {
      bonusEntry = mintVics({
        user: seller,
        vics: listing.vicsBonus,
        co2eKg: 0,
        referenceType: 'listing',
        referenceId: listing.id,
        note: `Circular marketplace bonus — ${listing.title}`,
      });
    } catch (err) {
      console.warn('[marketplace] bonus mint failed:', err.message);
    }
  }

  audit(req.user.id, 'listing.purchase', `Purchased ${listing.title} for ${listing.priceLocal} local`);
  save();
  res.json({
    listing: decorate(listing),
    commission,
    sellerBonusVics: bonusEntry ? bonusEntry.amountVics : 0,
    message: 'Purchase confirmed. Payment is handled by the partner payout rail in production.',
    seller: publicUser(seller),
  });
});

router.delete('/:id', authRequired, (req, res) => {
  const idx = db.listings.findIndex((l) => l.id === req.params.id);
  if (idx === -1) return res.status(404).json({ error: 'Listing not found' });
  const listing = db.listings[idx];
  if (req.user.role !== 'admin' && listing.sellerId !== req.user.id) {
    return res.status(403).json({ error: 'Not allowed' });
  }
  const status = req.user.role === 'admin' ? 'removed_by_admin' : 'removed';
  listing.status = status;
  audit(req.user.id, 'listing.remove', `Removed listing ${listing.id} (${status})`);
  save();
  res.json({ ok: true, listing: decorate(listing) });
});

export default router;
