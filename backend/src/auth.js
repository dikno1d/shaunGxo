import jwt from 'jsonwebtoken';
import { config } from './config.js';
import { findUserById, publicUser } from './db.js';

export function signToken(user) {
  return jwt.sign({ sub: user.id, role: user.role }, config.jwtSecret, { expiresIn: '30d' });
}

export function blockReason(user) {
  if (!user) return 'Account not found';
  if (user.status === 'banned') return 'Account banned';
  if (user.status === 'suspended') {
    const until = user.suspendedUntil ? new Date(user.suspendedUntil).getTime() : null;
    if (until && until <= Date.now()) return null;
    return 'Account suspended';
  }
  return null;
}

function readToken(req) {
  const header = req.headers.authorization || '';
  if (header.startsWith('Bearer ')) return header.slice(7).trim();
  return null;
}

export function authRequired(req, res, next) {
  const token = readToken(req);
  if (!token) return res.status(401).json({ error: 'Authentication required' });
  try {
    const payload = jwt.verify(token, config.jwtSecret);
    const user = findUserById(payload.sub);
    if (!user) return res.status(401).json({ error: 'Account not found' });
    const blocked = blockReason(user);
    if (blocked) {
      const code = user.status === 'banned' ? 'ACCOUNT_BANNED' : 'ACCOUNT_SUSPENDED';
      return res.status(403).json({ error: blocked, code, suspendedUntil: user.suspendedUntil || null });
    }
    req.user = user;
    req.publicUser = publicUser(user);
    next();
  } catch {
    return res.status(401).json({ error: 'Invalid or expired session' });
  }
}

export function optionalAuth(req, _res, next) {
  const token = readToken(req);
  if (token) {
    try {
      const payload = jwt.verify(token, config.jwtSecret);
      const user = findUserById(payload.sub);
      if (user && !blockReason(user)) {
        req.user = user;
        req.publicUser = publicUser(user);
      }
    } catch {
      /* ignore */
    }
  }
  next();
}

export function adminRequired(req, res, next) {
  if (!req.user) return res.status(401).json({ error: 'Authentication required' });
  if (req.user.role !== 'admin') return res.status(403).json({ error: 'Admin access required' });
  next();
}

export function roleRequired(...roles) {
  return (req, res, next) => {
    if (!req.user) return res.status(401).json({ error: 'Authentication required' });
    if (!roles.includes(req.user.role)) {
      return res.status(403).json({ error: `Requires role: ${roles.join(', ')}` });
    }
    next();
  };
}
