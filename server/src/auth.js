// auth.js - authentication routes (register/login/me/has-admin/reset) and the
// JWT verify middleware used to protect the asset routes.
const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { pool } = require('./db');
const { asyncRoute, ApiError, rowToUser } = require('./util');

const JWT_SECRET = process.env.JWT_SECRET || 'dev-secret-change-me';
const TOKEN_TTL = '30d';

const router = express.Router();

function signToken(userId) {
  return jwt.sign({ uid: String(userId) }, JWT_SECRET, {
    expiresIn: TOKEN_TTL,
  });
}

// Middleware: requires a valid `Authorization: Bearer <token>` header.
async function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) {
    return next(new ApiError(401, 'unauthorized', 'Authentication required.'));
  }
  try {
    const payload = jwt.verify(token, JWT_SECRET);
    req.user = { uid: Number(payload.uid) };
    next();
  } catch (_) {
    next(new ApiError(401, 'invalid-token', 'Your session has expired. Please sign in again.'));
  }
}

// Middleware: requires the authenticated user to be an admin. Must run after
// requireAuth (which sets req.user.uid).
async function requireAdmin(req, res, next) {
  try {
    const [rows] = await pool.query('SELECT role FROM users WHERE id = ?', [
      req.user.uid,
    ]);
    if (!rows.length || rows[0].role !== 'admin') {
      return next(new ApiError(403, 'forbidden', 'Admin access required.'));
    }
    next();
  } catch (err) {
    next(err);
  }
}

// POST /api/auth/register
// Creates a staff account. The very first account becomes admin. Only one
// admin is ever allowed. Returns { token, user } (the new account is signed in).
router.post(
  '/register',
  asyncRoute(async (req, res) => {
    const { email, password, name, role = 'storekeeper', office = '' } =
      req.body || {};
    if (!email || !password || !name) {
      throw new ApiError(400, 'invalid-request', 'Email, password and name are required.');
    }
    if (password.length < 6) {
      throw new ApiError(400, 'weak-password', 'Password must be at least 6 characters.');
    }
    const normEmail = String(email).trim().toLowerCase();
    const validRoles = ['admin', 'storekeeper'];

    // First user is auto-assigned admin; afterwards admins cannot be created.
    const [{ cnt }] = await pool.query('SELECT COUNT(*) AS cnt FROM users');
    const isFirstUser = Number(cnt) === 0;
    const effectiveRole = isFirstUser ? 'admin' : role;

    if (effectiveRole === 'admin' && !isFirstUser) {
      throw new ApiError(400, 'admin-exists', 'An admin account already exists. Only the first account can be an admin.');
    }
    if (!validRoles.includes(effectiveRole)) {
      throw new ApiError(400, 'invalid-role', 'Unknown role.');
    }

    let userId;
    try {
      const [result] = await pool.query(
        'INSERT INTO users (email, password_hash, name, role, office) VALUES (?, ?, ?, ?, ?)',
        [normEmail, await bcrypt.hash(password, 10), String(name).trim(), effectiveRole, String(office).trim()],
      );
      userId = result.insertId;
    } catch (err) {
      if (err && err.code === 'ER_DUP_ENTRY') {
        throw new ApiError(409, 'email-already-in-use', 'An account with that email already exists.');
      }
      throw err;
    }

    const [userRows] = await pool.query('SELECT * FROM users WHERE id = ?', [userId]);
    const user = rowToUser(userRows[0]);
    res.status(201).json({ token: signToken(user.uid), user });
  }),
);

// POST /api/auth/login
router.post(
  '/login',
  asyncRoute(async (req, res) => {
    const { email, password } = req.body || {};
    if (!email || !password) {
      throw new ApiError(400, 'invalid-request', 'Email and password are required.');
    }
    const normEmail = String(email).trim().toLowerCase();
    const [rows] = await pool.query('SELECT * FROM users WHERE email = ?', [normEmail]);
    const row = rows[0];
    if (!row || !(await bcrypt.compare(password, row.password_hash))) {
      throw new ApiError(401, 'invalid-credential', 'No account found with that email or the password is incorrect.');
    }
    const user = rowToUser(row);
    res.json({ token: signToken(user.uid), user });
  }),
);

// GET /api/auth/me - returns the current user for a valid token.
router.get(
  '/me',
  requireAuth,
  asyncRoute(async (req, res) => {
    const [rows] = await pool.query('SELECT * FROM users WHERE id = ?', [req.user.uid]);
    if (!rows.length) throw new ApiError(401, 'invalid-token', 'Account not found.');
    res.json({ user: rowToUser(rows[0]) });
  }),
);

// GET /api/auth/has-admin - used by the register screen to hide the admin role.
router.get(
  '/has-admin',
  asyncRoute(async (req, res) => {
    const [{ cnt }] = await pool.query(
      "SELECT COUNT(*) AS cnt FROM users WHERE role = 'admin'",
    );
    res.json({ hasAdmin: Number(cnt) > 0 });
  }),
);

// POST /api/auth/reset-password - no email service is wired up, so this only
// returns a generic success to avoid leaking which emails exist.
router.post(
  '/reset-password',
  asyncRoute(async (req, res) => {
    void req.body;
    res.json({ ok: true });
  }),
);

module.exports = { router, requireAuth, requireAdmin };
