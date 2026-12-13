import { Router } from 'express';
import { db, save, nextId, audit } from '../db.js';
import { authRequired } from '../auth.js';
import { str, toNum, rateLimit } from '../util.js';

const router = Router();
router.use(authRequired);

const ID_TYPES = ['national_id', 'passport', 'driver_license'];

function latestFor(userId) {
  return db.kyc
    .filter((k) => k.userId === userId)
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))[0];
}

router.get('/me', (req, res) => {
  const submission = latestFor(req.user.id);
  res.json({
    kycStatus: req.user.kycStatus || 'unverified',
    submission: submission || null,
    documentsRequired: Boolean(req.user.kycStatus !== 'approved'),
  });
});

router.post('/', (req, res) => {
  const limiter = rateLimit(`kyc:${req.user.id}`, 5, 60 * 60 * 1000);
  if (!limiter.ok) return res.status(429).json({ error: 'Too many KYC attempts. Please try again later.' });

  const legalName = str(req.body?.legalName, 120);
  const idType = str(req.body?.idType, 30);
  const idNumber = str(req.body?.idNumber, 60);
  const dob = str(req.body?.dob, 20);
  const address = str(req.body?.address, 240);
  const documentFront = typeof req.body?.documentFront === 'string' ? req.body.documentFront : '';
  const documentBack = typeof req.body?.documentBack === 'string' ? req.body.documentBack : '';
  const selfie = typeof req.body?.selfie === 'string' ? req.body.selfie : '';

  if (legalName.length < 3) return res.status(400).json({ error: 'Enter your full legal name' });
  if (!ID_TYPES.includes(idType)) return res.status(400).json({ error: 'Choose a valid ID type' });
  if (idNumber.length < 4) return res.status(400).json({ error: 'Enter a valid ID number' });
  if (address.length < 5) return res.status(400).json({ error: 'Enter your full address' });
  if (documentFront && !documentFront.startsWith('data:image/')) {
    return res.status(400).json({ error: 'Front document must be an image' });
  }
  if (documentBack && !documentBack.startsWith('data:image/')) {
    return res.status(400).json({ error: 'Back document must be an image' });
  }
  if (selfie && !selfie.startsWith('data:image/')) {
    return res.status(400).json({ error: 'Selfie must be an image' });
  }
  if (documentFront.length > 5_000_000 || documentBack.length > 5_000_000 || selfie.length > 5_000_000) {
    return res.status(413).json({ error: 'One of the documents is too large. Please retry with a smaller photo.' });
  }

  const existing = latestFor(req.user.id);
  if (existing && existing.status === 'pending') {
    return res.status(409).json({ error: 'A KYC submission is already pending review' });
  }

  const riskFlags = [];
  if (!documentFront) riskFlags.push('missing_front_document');
  if (!documentBack) riskFlags.push('missing_back_document');
  if (!selfie) riskFlags.push('missing_selfie');
  if (documentFront && documentFront.length < 2000) riskFlags.push('low_detail_document');
  if (legalName && String(req.user.name).toLowerCase().split(' ')[0] !== legalName.toLowerCase().split(' ')[0]) {
    riskFlags.push('name_mismatch_review');
  }

  const submission = {
    id: nextId('kyc'),
    userId: req.user.id,
    legalName,
    idType,
    idNumber,
    dob,
    address,
    documentFront,
    documentBack,
    selfie,
    status: 'pending',
    riskFlags,
    note: '',
    reviewedBy: null,
    reviewedAt: null,
    createdAt: new Date().toISOString(),
  };
  db.kyc.unshift(submission);
  req.user.kycStatus = 'pending';
  audit(req.user.id, 'kyc.submit', `KYC submitted for ${legalName}`);
  save();
  res.status(201).json({
    submission,
    kycStatus: req.user.kycStatus,
    message: 'Submitted. The admin org panel will review your documents manually.',
  });
});

router.get('/me/history', (req, res) => {
  const items = db.kyc
    .filter((k) => k.userId === req.user.id)
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .map((k) => ({ ...k, documentFront: '', documentBack: '', selfie: '' }));
  res.json({ history: items, kycStatus: req.user.kycStatus || 'unverified' });
});

export default router;
