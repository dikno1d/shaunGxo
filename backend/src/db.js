import fs from 'node:fs';
import path from 'node:path';
import bcrypt from 'bcryptjs';
import { MongoClient } from 'mongodb';
import { config } from './config.js';

fs.mkdirSync(config.dataDir, { recursive: true });
const DB_FILE = path.join(config.dataDir, 'db.json');
const TMP_FILE = path.join(config.dataDir, 'db.json.tmp');

const DAY = 24 * 60 * 60 * 1000;
const daysAgo = (d) => new Date(Date.now() - d * DAY).toISOString();

function hash(pw) {
  return bcrypt.hashSync(pw, 10);
}

function seed() {
  const adminEmail = config.adminEmail;
  const users = [
    {
      id: 'usr_admin',
      name: 'Platform Admin',
      email: adminEmail,
      passwordHash: hash(config.adminPassword),
      role: 'admin',
      status: 'active',
      trustScore: 100,
      vicsBalance: 0,
      totalCo2eSaved: 0,
      totalVicsEarned: 0,
      phone: '',
      createdAt: daysAgo(90),
    },
    {
      id: 'usr_demo',
      name: 'Aarav Sharma',
      email: 'demo@biopulse.earth',
      passwordHash: hash('Demo@123'),
      role: 'user',
      status: 'active',
      trustScore: 82,
      vicsBalance: 148.6,
      totalCo2eSaved: 214.4,
      totalVicsEarned: 326.5,
      phone: '+977-9800000001',
      createdAt: daysAgo(64),
    },
    {
      id: 'usr_merchant',
      name: 'Sita Repair House',
      email: 'merchant@biopulse.earth',
      passwordHash: hash('Merchant@123'),
      role: 'merchant',
      status: 'active',
      trustScore: 95,
      vicsBalance: 32,
      totalCo2eSaved: 0,
      totalVicsEarned: 80,
      phone: '+977-9800000002',
      createdAt: daysAgo(58),
    },
    {
      id: 'usr_ngo',
      name: 'Himalayan Restoration Trust',
      email: 'ngo@biopulse.earth',
      passwordHash: hash('Ngo@12345'),
      role: 'ngo',
      status: 'active',
      trustScore: 90,
      vicsBalance: 0,
      totalCo2eSaved: 0,
      totalVicsEarned: 0,
      phone: '+977-9800000003',
      createdAt: daysAgo(55),
    },
    {
      id: 'usr_pooja',
      name: 'Pooja Gurung',
      email: 'pooja@biopulse.earth',
      passwordHash: hash('Pooja@123'),
      role: 'user',
      status: 'active',
      trustScore: 76,
      vicsBalance: 96.2,
      totalCo2eSaved: 158.9,
      totalVicsEarned: 205.4,
      phone: '',
      createdAt: daysAgo(41),
    },
    {
      id: 'usr_bikash',
      name: 'Bikash Thapa',
      email: 'bikash@biopulse.earth',
      passwordHash: hash('Bikash@123'),
      role: 'user',
      status: 'active',
      trustScore: 68,
      vicsBalance: 41.5,
      totalCo2eSaved: 77.3,
      totalVicsEarned: 112.1,
      phone: '',
      createdAt: daysAgo(30),
    },
  ];

  const projects = [
    {
      id: 'prj_shivapuri',
      name: 'Shivapuri Watershed Reforestation',
      ngoId: 'usr_ngo',
      ngoName: 'Himalayan Restoration Trust',
      location: 'Shivapuri National Park, Kathmandu',
      lat: 27.7833,
      lng: 85.3667,
      areaHa: 12.5,
      nativeSpecies: 'Oak, Rhododendron, Sal',
      baselineNdvi: 0.34,
      controlNdvi: 0.33,
      currentNdvi: 0.48,
      survivalPct: 81,
      status: 'active',
      escrowVics: 48000,
      releasedVics: 12600,
      tranches: [
        { pct: 30, released: true, releasedAt: daysAgo(320) },
        { pct: 30, released: true, releasedAt: daysAgo(180) },
        { pct: 40, released: false, releasedAt: null },
      ],
      history: [
        { at: daysAgo(360), ndvi: 0.34, note: 'Baseline' },
        { at: daysAgo(270), ndvi: 0.39, note: 'Canopy establishment' },
        { at: daysAgo(180), ndvi: 0.44, note: 'Tranche 2 verified' },
        { at: daysAgo(60), ndvi: 0.48, note: 'Multi-season growth' },
      ],
      createdAt: daysAgo(365),
    },
    {
      id: 'prj_godavari',
      name: 'Godavari Urban Cooling Corridor',
      ngoId: 'usr_ngo',
      ngoName: 'Himalayan Restoration Trust',
      location: 'Godavari, Lalitpur',
      lat: 27.5942,
      lng: 85.3889,
      areaHa: 8.2,
      nativeSpecies: 'Bamboo, Ficus, Alder',
      baselineNdvi: 0.38,
      controlNdvi: 0.37,
      currentNdvi: 0.45,
      survivalPct: 74,
      status: 'active',
      escrowVics: 31200,
      releasedVics: 9360,
      tranches: [
        { pct: 30, released: true, releasedAt: daysAgo(200) },
        { pct: 30, released: false, releasedAt: null },
        { pct: 40, released: false, releasedAt: null },
      ],
      history: [
        { at: daysAgo(240), ndvi: 0.38, note: 'Baseline' },
        { at: daysAgo(150), ndvi: 0.41, note: 'Sapling growth' },
        { at: daysAgo(45), ndvi: 0.45, note: 'Mixed-species audit' },
      ],
      createdAt: daysAgo(240),
    },
    {
      id: 'prj_phewa',
      name: 'Phewa Lake Catchment Restoration',
      ngoId: 'usr_ngo',
      ngoName: 'Annapurna Green Collective',
      location: 'Pokhara, Gandaki',
      lat: 28.2096,
      lng: 83.9856,
      areaHa: 20.0,
      nativeSpecies: 'Sal, Chilaune, Bamboo',
      baselineNdvi: 0.31,
      controlNdvi: 0.32,
      currentNdvi: 0.37,
      survivalPct: 66,
      status: 'at-risk',
      escrowVics: 25500,
      releasedVics: 7650,
      tranches: [
        { pct: 30, released: true, releasedAt: daysAgo(120) },
        { pct: 30, released: false, releasedAt: null },
        { pct: 40, released: false, releasedAt: null },
      ],
      history: [
        { at: daysAgo(180), ndvi: 0.31, note: 'Baseline' },
        { at: daysAgo(60), ndvi: 0.37, note: 'Drought stress detected' },
      ],
      createdAt: daysAgo(180),
    },
  ];

  const actions = [
    {
      id: 'act_1001',
      userId: 'usr_demo',
      pathway: 1,
      title: 'Repaired a 2019 smartphone screen',
      description:
        'Replaced cracked screen at Sita Repair House instead of buying a new phone. Device now fully functional.',
      image: '',
      imageHash: 'seed_hash_1',
      lat: 27.671,
      lng: 85.324,
      metadata: { device: 'smartphone', repairShop: 'Sita Repair House' },
      status: 'verified',
      verifier: 'gemini',
      confidence: 0.93,
      co2eKg: 28,
      vics: 28,
      aiReason: 'Before/after repair state is consistent; embodied-carbon avoidance confirmed for a smartphone.',
      riskFlags: [],
      reviewedBy: 'system',
      reviewedAt: daysAgo(12),
      createdAt: daysAgo(12),
    },
    {
      id: 'act_1002',
      userId: 'usr_demo',
      pathway: 3,
      title: 'Cycled to work (6.4 km)',
      description: 'Replaced a solo motorbike trip with cycling along the Ring Road corridor.',
      image: '',
      imageHash: 'seed_hash_2',
      lat: 27.676,
      lng: 85.318,
      metadata: { mode: 'cycle', distanceKm: 6.4 },
      status: 'verified',
      verifier: 'heuristic',
      confidence: 0.82,
      co2eKg: 1.1,
      vics: 1.1,
      aiReason: 'Speed profile and cadence vibration match cycling; route snapped to road network.',
      riskFlags: [],
      reviewedBy: 'system',
      reviewedAt: daysAgo(9),
      createdAt: daysAgo(9),
    },
    {
      id: 'act_1003',
      userId: 'usr_pooja',
      pathway: 2,
      title: 'Refilled cooking oil & soap',
      description: 'Used personal containers at a zero-packaging partner store in Patan.',
      image: '',
      imageHash: 'seed_hash_3',
      lat: 27.676,
      lng: 85.314,
      metadata: { merchantCode: 'REFILL-PATAN-07' },
      status: 'verified',
      verifier: 'deepseek',
      confidence: 0.88,
      co2eKg: 1.4,
      vics: 1.4,
      aiReason: 'Container reuse detected and merchant QR signature validated.',
      riskFlags: [],
      reviewedBy: 'system',
      reviewedAt: daysAgo(7),
      createdAt: daysAgo(7),
    },
    {
      id: 'act_1004',
      userId: 'usr_bikash',
      pathway: 7,
      title: 'E-waste drop at verified center',
      description: 'Dropped 3.2 kg of old chargers and cables at a certified e-waste collector.',
      image: '',
      imageHash: 'seed_hash_4',
      lat: 27.689,
      lng: 85.335,
      metadata: { material: 'ewaste', weightKg: 3.2, center: 'KTM E-Waste Coop' },
      status: 'verified',
      verifier: 'gemini',
      confidence: 0.9,
      co2eKg: 64,
      vics: 64,
      aiReason: 'Material classifier identified mixed e-waste; collector receipt and weight band plausible.',
      riskFlags: [],
      reviewedBy: 'system',
      reviewedAt: daysAgo(5),
      createdAt: daysAgo(5),
    },
    {
      id: 'act_1005',
      userId: 'usr_demo',
      pathway: 5,
      title: 'Blocked storm drain near Bishalnagar',
      description: 'Reported a blocked drain with plastic waste ahead of monsoon; photo evidence attached.',
      image: '',
      imageHash: 'seed_hash_5',
      lat: 27.7172,
      lng: 85.3366,
      metadata: { hazardType: 'drainage', severity: 'high' },
      status: 'pending',
      verifier: 'gemini',
      confidence: 0.58,
      co2eKg: 0,
      vics: 0,
      aiReason: 'Hazard classification likely valid but spatial consensus is still below threshold.',
      riskFlags: ['low_confidence', 'needs_human_review'],
      reviewedBy: null,
      reviewedAt: null,
      createdAt: daysAgo(1),
    },
    {
      id: 'act_1006',
      userId: 'usr_bikash',
      pathway: 4,
      title: 'Electricity bill reduction',
      description: 'Monthly NEA bill dropped 41 kWh against weather-normalised baseline.',
      image: '',
      imageHash: 'seed_hash_6',
      lat: 27.658,
      lng: 85.327,
      metadata: { billDeltaKwh: 41, utility: 'NEA' },
      status: 'pending',
      verifier: 'deepseek',
      confidence: 0.64,
      co2eKg: 29.11,
      vics: 29.11,
      aiReason: 'OCR matched bill total; weather model attributes most of the reduction to behaviour change.',
      riskFlags: ['bill_ocr_partial'],
      reviewedBy: null,
      reviewedAt: null,
      createdAt: daysAgo(0.4),
    },
  ];

  const ledger = [
    {
      id: 'led_1',
      userId: 'usr_demo',
      type: 'mint',
      amountVics: 28,
      co2eKg: 28,
      referenceType: 'action',
      referenceId: 'act_1001',
      balanceAfter: 96.2,
      note: 'Verified repair — smartphone',
      createdAt: daysAgo(12),
    },
    {
      id: 'led_2',
      userId: 'usr_demo',
      type: 'mint',
      amountVics: 1.1,
      co2eKg: 1.1,
      referenceType: 'action',
      referenceId: 'act_1002',
      balanceAfter: 97.3,
      note: 'Low-carbon commute — cycling',
      createdAt: daysAgo(9),
    },
    {
      id: 'led_3',
      userId: 'usr_demo',
      type: 'allocate',
      amountVics: -20,
      co2eKg: 20,
      referenceType: 'project',
      referenceId: 'prj_shivapuri',
      balanceAfter: 77.3,
      note: 'Allocated to Shivapuri Watershed Reforestation',
      createdAt: daysAgo(6),
    },
    {
      id: 'led_4',
      userId: 'usr_pooja',
      type: 'mint',
      amountVics: 1.4,
      co2eKg: 1.4,
      referenceType: 'action',
      referenceId: 'act_1003',
      balanceAfter: 96.2,
      note: 'Zero-packaging refill check-in',
      createdAt: daysAgo(7),
    },
    {
      id: 'led_5',
      userId: 'usr_bikash',
      type: 'mint',
      amountVics: 64,
      co2eKg: 64,
      referenceType: 'action',
      referenceId: 'act_1004',
      balanceAfter: 41.5,
      note: 'Verified e-waste drop',
      createdAt: daysAgo(5),
    },
  ];

  const listings = [
    {
      id: 'lst_1',
      sellerId: 'usr_merchant',
      title: 'Refurbished iPhone 11 (128 GB)',
      description: 'Professionally repaired screen and new battery. 6-month shop warranty.',
      category: 'electronics',
      priceLocal: 42000,
      vicsBonus: 12,
      image: '',
      status: 'active',
      createdAt: daysAgo(8),
    },
    {
      id: 'lst_2',
      sellerId: 'usr_merchant',
      title: 'Restored table fan',
      description: 'Fully serviced motor and new blades. Tested for 48 hours.',
      category: 'appliance',
      priceLocal: 2200,
      vicsBonus: 6,
      image: '',
      status: 'active',
      createdAt: daysAgo(6),
    },
    {
      id: 'lst_3',
      sellerId: 'usr_pooja',
      title: 'Upcycled cotton tote (set of 3)',
      description: 'Hand-sewn from surplus fabric offcuts. Zero new material.',
      category: 'textile',
      priceLocal: 850,
      vicsBonus: 4,
      image: '',
      status: 'active',
      createdAt: daysAgo(4),
    },
    {
      id: 'lst_4',
      sellerId: 'usr_bikash',
      title: 'Surplus bakery box — 12 items',
      description: 'Fresh vegetarian bakes from today, unsold surplus. Pickup by 8 PM.',
      category: 'food',
      priceLocal: 300,
      vicsBonus: 8,
      image: '',
      status: 'active',
      createdAt: daysAgo(1),
    },
  ];

  const sponsors = [
    {
      id: 'spn_1',
      name: 'Himalayan Green Bank',
      type: 'Corporate Scope-3',
      committedVics: 5000000,
      allocatedVics: 326,
      contact: 'esg@himalayangreen.example',
      createdAt: daysAgo(90),
    },
    {
      id: 'spn_2',
      name: 'Kathmandu Metro CSR Fund',
      type: 'Municipal',
      committedVics: 2000000,
      allocatedVics: 0,
      contact: 'climate@ktmmetro.example',
      createdAt: daysAgo(80),
    },
    {
      id: 'spn_3',
      name: 'Everest Telecom Scope-3 Pool',
      type: 'Corporate Scope-3',
      committedVics: 3000000,
      allocatedVics: 0,
      contact: 'sustainability@everesttel.example',
      createdAt: daysAgo(70),
    },
  ];

  const audit = [
    {
      id: 'aud_1',
      actorId: 'system',
      action: 'seed',
      detail: 'Platform seeded with demo data',
      createdAt: daysAgo(90),
    },
    {
      id: 'aud_2',
      actorId: 'usr_admin',
      action: 'tranche.release',
      detail: 'Released Tranche 2 (30%) for Shivapuri after NDVI verification',
      createdAt: daysAgo(180),
    },
  ];

  const kyc = [
    {
      id: 'kyc_1',
      userId: 'usr_demo',
      legalName: 'Aarav Sharma',
      idType: 'national_id',
      idNumber: 'NP-2781-4490',
      dob: '1996-04-12',
      address: 'Lazimpat, Kathmandu 44600',
      documentFront: '',
      documentBack: '',
      selfie: '',
      status: 'approved',
      riskFlags: [],
      note: 'Identity matched public registry extract. Manual review completed.',
      reviewedBy: 'usr_admin',
      reviewedAt: daysAgo(50),
      createdAt: daysAgo(52),
    },
    {
      id: 'kyc_2',
      userId: 'usr_pooja',
      legalName: 'Pooja Gurung',
      idType: 'national_id',
      idNumber: 'NP-3320-7712',
      dob: '1999-09-03',
      address: 'Baneshwor, Kathmandu 44600',
      documentFront: '',
      documentBack: '',
      selfie: '',
      status: 'pending',
      riskFlags: ['missing_back_document'],
      note: '',
      reviewedBy: null,
      reviewedAt: null,
      createdAt: daysAgo(2),
    },
    {
      id: 'kyc_3',
      userId: 'usr_bikash',
      legalName: 'Bikash Thapa',
      idType: 'passport',
      idNumber: 'PA-8821-03',
      dob: '1994-01-22',
      address: 'Lalitpur 44700',
      documentFront: '',
      documentBack: '',
      selfie: '',
      status: 'rejected',
      riskFlags: ['blurry_document'],
      note: 'Passport photo was blurry. Please resubmit a clear capture in daylight.',
      reviewedBy: 'usr_admin',
      reviewedAt: daysAgo(9),
      createdAt: daysAgo(11),
    },
  ];

  const community = [
    {
      id: 'post_1',
      userId: 'usr_demo',
      body: 'Cycled 4.2 km to work today instead of driving. The GPS trace verified the route and 0.63 VIC landed in my wallet. Small habit, real carbon.',
      tag: 'commute',
      image: '',
      likes: ['usr_pooja', 'usr_bikash'],
      comments: [
        {
          id: 'cmt_1',
          userId: 'usr_pooja',
          body: 'Love this. The morning bike lane on Lazimpat is finally clear too.',
          createdAt: daysAgo(0.05),
        },
      ],
      createdAt: daysAgo(0.1),
    },
    {
      id: 'post_2',
      userId: 'usr_pooja',
      body: 'Refilled my steel bottle at the Lalitpur station for the 4th time this month. Zero packaging, 0.08 VIC each check-in, and the chai is better than the plastic bottle one.',
      tag: 'refill',
      image: '',
      likes: ['usr_demo'],
      comments: [],
      createdAt: daysAgo(1),
    },
    {
      id: 'post_3',
      userId: 'usr_merchant',
      body: 'Sita Repair House update: we rescued 18 phones and 7 laptops from e-waste this week. Every repair passport now carries a verified VIC receipt.',
      tag: 'repair',
      image: '',
      likes: ['usr_demo', 'usr_pooja', 'usr_bikash'],
      comments: [
        {
          id: 'cmt_2',
          userId: 'usr_bikash',
          body: 'Dropping my old laptop battery tomorrow. Do you take swollen cells?',
          createdAt: daysAgo(0.4),
        },
        {
          id: 'cmt_3',
          userId: 'usr_merchant',
          body: 'Yes, sealed safety box at the counter. We log it as hazardous e-waste.',
          createdAt: daysAgo(0.3),
        },
      ],
      createdAt: daysAgo(2),
    },
    {
      id: 'post_4',
      userId: 'usr_bikash',
      body: 'Cleaned 3.2 kg of mixed recycling from the riverside with the ward team. Plastic went to the co-op, glass to the refill depot. Receipt hash saved.',
      tag: 'recycle',
      image: '',
      likes: ['usr_demo'],
      comments: [],
      createdAt: daysAgo(3),
    },
    {
      id: 'post_5',
      userId: 'usr_ngo',
      body: 'Shivapuri audit update: Sentinel-2 NDVI is at 0.48 versus a 0.34 baseline. 81% sapling survival across 12.5 hectares. Next tranche review is open for community observers.',
      tag: 'restoration',
      image: '',
      likes: ['usr_demo', 'usr_pooja'],
      comments: [],
      createdAt: daysAgo(4),
    },
  ];

  return {
    meta: { version: 1, createdAt: new Date().toISOString() },
    counters: { action: 1006, ledger: 5, listing: 4, project: 3, user: 6, sponsor: 3, audit: 2, kyc: 3, community: 5 },
    settings: {
      platformName: 'Shaun',
      protocolFeePct: config.protocolFeePct,
      merchantCommissionPct: config.merchantCommissionPct,
      vicsPerKg: config.vicsPerKg,
      aiEnabled: config.aiEnabled,
      autoRelease: true,
      aiConfidenceThreshold: config.aiConfidenceThreshold,
      aiKeys: {},
      aiModels: {},
      survivalThresholdPct: 75,
      tranches: [30, 30, 40],
      emissionFactors: {
        gridKgPerKwh: 0.71,
        carKgPerKm: 0.17,
        busKgPerKm: 0.12,
        cycleKgPerKm: 0.17,
        walkKgPerKm: 0.17,
        foodWasteKgPerKg: 2.5,
        materials: {
          plastic: 1.8,
          metal: 8,
          paper: 1.0,
          ewaste: 20,
          glass: 0.3,
          textile: 3.5,
          organic: 2.5,
        },
      },
      pathways: [
        { id: 1, key: 'repair', label: 'Circular Repair & Part Rescue', icon: 'wrench', unit: 'repair' },
        { id: 2, key: 'refill', label: 'Zero-Packaging Refill Check-Ins', icon: 'bottle', unit: 'check-in' },
        { id: 3, key: 'commute', label: 'Low-Carbon Commute & Carpool', icon: 'bike', unit: 'trip' },
        { id: 4, key: 'energy', label: 'Household Electricity & LPG Reduction', icon: 'bolt', unit: 'bill' },
        { id: 5, key: 'hazard', label: 'Civic Climate & Hazard Scouting', icon: 'alert', unit: 'report' },
        { id: 6, key: 'food', label: 'Surplus Food & Crop Rescue', icon: 'leaf', unit: 'rescue' },
        { id: 7, key: 'recycle', label: 'Verified Recycling & E-Waste Drop', icon: 'recycle', unit: 'drop' },
      ],
    },
    users,
    projects,
    actions,
    ledger,
    listings,
    sponsors,
    audit,
    kyc,
    community,
  };
}

function ensureShape(target) {
  if (!target || typeof target !== 'object') return target;
  if (target.settings) {
    if (!target.settings.platformName || target.settings.platformName === 'BioPulse Ledger') {
      target.settings.platformName = 'Shaun';
    }
    if (!target.settings.aiKeys || typeof target.settings.aiKeys !== 'object') {
      target.settings.aiKeys = {};
    }
    if (!target.settings.aiModels || typeof target.settings.aiModels !== 'object') {
      target.settings.aiModels = {};
    }
  }
  if (!Array.isArray(target.kyc) || target.kyc.length === 0) target.kyc = seed().kyc;
  if (!Array.isArray(target.community) || target.community.length === 0) target.community = seed().community;
  if (!Array.isArray(target.payouts)) target.payouts = [];
  if (!target.counters || typeof target.counters !== 'object') target.counters = {};
  if (!target.counters.kyc) target.counters.kyc = target.kyc.length;
  if (!target.counters.community) target.counters.community = target.community.length;
  if (Array.isArray(target.users)) {
    for (const u of target.users) {
      if (!u.kycStatus) {
        u.kycStatus =
          u.id === 'usr_demo'
            ? 'approved'
            : u.id === 'usr_pooja'
              ? 'pending'
              : u.id === 'usr_bikash'
                ? 'rejected'
                : 'unverified';
      }
      if (!u.signupSource) u.signupSource = u.role === 'admin' ? 'seed' : 'web';
      if (u.suspendedUntil === undefined) u.suspendedUntil = null;
      if (u.banReason === undefined) u.banReason = '';
      if (u.lastLoginAt === undefined || u.lastLoginAt === null) u.lastLoginAt = u.createdAt || null;
      if (!u.loginCount) u.loginCount = u.lastLoginAt ? 1 : 0;
    }
  }
  if (!Array.isArray(target.logins)) {
    target.logins = [];
    for (const u of target.users || []) {
      if (u.lastLoginAt) {
        target.logins.push({
          id: `lgn_seed_${u.id}`,
          userId: u.id,
          role: u.role,
          source: u.signupSource || 'web',
          at: u.lastLoginAt,
        });
      }
    }
  }
  return target;
}

function load() {
  if (fs.existsSync(DB_FILE)) {
    try {
      return ensureShape(JSON.parse(fs.readFileSync(DB_FILE, 'utf8')));
    } catch (err) {
      console.error('[db] Failed to parse db.json, reseeding:', err.message);
    }
  }
  const fresh = ensureShape(seed());
  fs.writeFileSync(DB_FILE, JSON.stringify(fresh, null, 2));
  return fresh;
}

const data = load();
export const db = data;

let mongoClient = null;
let mongoCollection = null;
const persistence = {
  mode: 'file',
  mongo: false,
  mongoConfigured: Boolean(config.mongodbUri),
  lastError: null,
  lastSyncAt: null,
};

export function persistenceStatus() {
  return { ...persistence };
}

export async function initPersistence() {
  if (!config.mongodbUri) {
    console.log('[db] MONGODB_URI not set — using local JSON file only.');
    return persistenceStatus();
  }
  try {
    mongoClient = new MongoClient(config.mongodbUri, {
      serverSelectionTimeoutMS: 8000,
      connectTimeoutMS: 8000,
    });
    await mongoClient.connect();
    mongoCollection = mongoClient.db(config.mongodbDb).collection('state');
    const doc = await mongoCollection.findOne({ _id: 'main' });
    if (doc && doc.data) {
      for (const key of Object.keys(data)) delete data[key];
      Object.assign(data, doc.data);
      ensureShape(data);
      persistence.lastSyncAt = new Date().toISOString();
      console.log('[db] Loaded persisted state from MongoDB.');
    } else {
      await mongoCollection.updateOne(
        { _id: 'main' },
        { $set: { data, updatedAt: new Date() } },
        { upsert: true }
      );
      persistence.lastSyncAt = new Date().toISOString();
      console.log('[db] Seeded MongoDB with current state.');
    }
    persistence.mode = 'mongodb';
    persistence.mongo = true;
    persistence.lastError = null;
  } catch (err) {
    persistence.lastError = err.message;
    console.warn('[db] MongoDB unavailable, continuing with local file:', err.message);
    mongoClient = null;
    mongoCollection = null;
  }
  return persistenceStatus();
}

function syncMongo() {
  if (!mongoCollection) return;
  mongoCollection
    .updateOne({ _id: 'main' }, { $set: { data, updatedAt: new Date() } }, { upsert: true })
    .then(() => {
      persistence.lastSyncAt = new Date().toISOString();
      persistence.lastError = null;
    })
    .catch((err) => {
      persistence.lastError = err.message;
      console.warn('[db] MongoDB sync failed:', err.message);
    });
}

let saveTimer = null;
function flush() {
  if (saveTimer) {
    clearTimeout(saveTimer);
    saveTimer = null;
  }
  try {
    fs.writeFileSync(TMP_FILE, JSON.stringify(data, null, 2));
    fs.renameSync(TMP_FILE, DB_FILE);
  } catch (err) {
    console.error('[db] save failed:', err.message);
  }
  syncMongo();
}

export function save() {
  if (saveTimer) return;
  saveTimer = setTimeout(() => {
    saveTimer = null;
    flush();
  }, 250);
}

process.on('exit', flush);
process.on('SIGINT', () => {
  flush();
  process.exit(0);
});
process.on('SIGTERM', () => {
  flush();
  process.exit(0);
});

let idSeq = 0;
export function nextId(prefix) {
  idSeq += 1;
  return `${prefix}_${Date.now().toString(36)}${idSeq.toString(36)}`;
}

export function findUserById(id) {
  return db.users.find((u) => u.id === id);
}

export function findUserByEmail(email) {
  return db.users.find((u) => u.email.toLowerCase() === String(email).toLowerCase());
}

export function publicUser(user) {
  if (!user) return null;
  const { passwordHash, ...rest } = user;
  return rest;
}

export function audit(actorId, action, detail) {
  db.audit.unshift({
    id: nextId('aud'),
    actorId,
    action,
    detail,
    createdAt: new Date().toISOString(),
  });
  if (db.audit.length > 500) db.audit.length = 500;
  save();
}
