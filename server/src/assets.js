// assets.js - all asset / option / custody-history routes (protected by JWT).
const express = require('express');
const { pool } = require('./db');
const { requireAdmin } = require('./auth');
const {
  asyncRoute,
  ApiError,
  nowMysql,
  rowToAsset,
  rowToHistory,
  assetToRow,
} = require('./util');

const router = express.Router();

// ---------------------------------------------------------------------------
// CREATE / UPDATE / DELETE
// ---------------------------------------------------------------------------

// POST /api/assets - admin only (storekeeper is read-only).
router.post(
  '/',
  requireAdmin,
  asyncRoute(async (req, res) => {
    const body = req.body || {};
    if (!body.itemName || !body.inventoryCode) {
      throw new ApiError(400, 'invalid-request', 'itemName and inventoryCode are required.');
    }
    const { columns, values } = assetToRow(body);
    columns.push('created_at', 'updated_at');
    const now = nowMysql();
    values.push(now, now);

    const [result] = await pool.query(
      `INSERT INTO assets (${columns.join(', ')}) VALUES (${columns.map(() => '?').join(', ')})`,
      values,
    );
    const [rows] = await pool.query('SELECT * FROM assets WHERE id = ?', [result.insertId]);
    res.status(201).json(rowToAsset(rows[0]));
  }),
);

// PUT /api/assets/:id - partial update using whatever keys are present.
router.put(
  '/:id',
  requireAdmin,
  asyncRoute(async (req, res) => {
    const id = Number(req.params.id);
    const body = req.body || {};
    if (Object.keys(body).length === 0) {
      throw new ApiError(400, 'invalid-request', 'No fields to update.');
    }
    const { columns, values } = assetToRow(body);
    if (columns.length === 0) {
      throw new ApiError(400, 'invalid-request', 'No fields to update.');
    }
    columns.push('updated_at');
    values.push(nowMysql());

    const [result] = await pool.query(
      `UPDATE assets SET ${columns.map((c) => `${c} = ?`).join(', ')} WHERE id = ?`,
      [...values, id],
    );
    if (!result.affectedRows) {
      const [existing] = await pool.query('SELECT id FROM assets WHERE id = ?', [id]);
      if (!existing.length) throw new ApiError(404, 'not-found', 'Asset not found.');
      // affectedRows can be 0 when nothing changed; that is fine.
    }
    const [rows] = await pool.query('SELECT * FROM assets WHERE id = ?', [id]);
    res.json(rowToAsset(rows[0]));
  }),
);

// DELETE /api/assets/:id
router.delete(
  '/:id',
  requireAdmin,
  asyncRoute(async (req, res) => {
    const id = Number(req.params.id);
    const [result] = await pool.query('DELETE FROM assets WHERE id = ?', [id]);
    if (!result.affectedRows) {
      throw new ApiError(404, 'not-found', 'Asset not found.');
    }
    res.json({ ok: true });
  }),
);

// POST /api/assets/bulk - bulk import (upsert by inventory_code).
router.post(
  '/bulk',
  requireAdmin,
  asyncRoute(async (req, res) => {
    const docs = Array.isArray(req.body?.docs) ? req.body.docs : [];
    let imported = 0;
    for (const doc of docs) {
      if (!doc || !doc.itemName || !doc.inventoryCode) continue;
      const { columns, values } = assetToRow(doc);
      columns.push('created_at', 'updated_at');
      const now = nowMysql();
      values.push(now, now);

      const updates = columns.map((c) => `${c} = VALUES(${c})`).join(', ');
      await pool.query(
        `INSERT INTO assets (${columns.join(', ')}) VALUES (${columns.map(() => '?').join(', ')}) ON DUPLICATE KEY UPDATE ${updates}`,
        values,
      );
      imported++;
    }
    res.json({ imported });
  }),
);

// PATCH /api/assets/:id/verify - admin-only (audit sign-off).
router.patch(
  '/:id/verify',
  requireAdmin,
  asyncRoute(async (req, res) => {
    const id = Number(req.params.id);
    const verified = !!(req.body && req.body.verified);
    const sets = verified ? ['verified = ?', 'last_verified_at = ?', 'updated_at = ?'] : ['verified = ?', 'updated_at = ?'];
    const params = verified ? [1, nowMysql(), nowMysql(), id] : [0, nowMysql(), id];
    await pool.query(`UPDATE assets SET ${sets.join(', ')} WHERE id = ?`, params);
    const [rows] = await pool.query('SELECT * FROM assets WHERE id = ?', [id]);
    if (!rows.length) throw new ApiError(404, 'not-found', 'Asset not found.');
    res.json(rowToAsset(rows[0]));
  }),
);

// PATCH /api/assets/:id/status
router.patch(
  '/:id/status',
  requireAdmin,
  asyncRoute(async (req, res) => {
    const id = Number(req.params.id);
    const status = (req.body && req.body.status) || '';
    await pool.query('UPDATE assets SET status = ?, updated_at = ? WHERE id = ?', [status, nowMysql(), id]);
    const [rows] = await pool.query('SELECT * FROM assets WHERE id = ?', [id]);
    if (!rows.length) throw new ApiError(404, 'not-found', 'Asset not found.');
    res.json(rowToAsset(rows[0]));
  }),
);

// ---------------------------------------------------------------------------
// READS
// ---------------------------------------------------------------------------

// GET /api/assets - filtered/sorted list.
router.get(
  '/',
  asyncRoute(async (req, res) => {
    const f = req.query;
    const where = [];
    const params = [];

    const eq = (key, col) => {
      if (f[key] != null && f[key] !== '') {
        where.push(`${col} = ?`);
        params.push(f[key]);
      }
    };
    eq('category', 'category');
    eq('typeOfItem', 'type_of_item');
    eq('project', 'project');
    eq('custody', 'custody');
    eq('location', 'location');
    eq('status', 'status');
    if (f.verified === 'true') {
      where.push('verified = ?');
      params.push(1);
    } else if (f.verified === 'false') {
      where.push('verified = ?');
      params.push(0);
    }
    if (f.flaggedForInsurance === 'true') {
      where.push('flagged_for_insurance = ?');
      params.push(1);
    } else if (f.flaggedForInsurance === 'false') {
      where.push('flagged_for_insurance = ?');
      params.push(0);
    }
    if (f.search && String(f.search).trim()) {
      const q = `%${String(f.search).trim()}%`;
      where.push('(item_name LIKE ? OR inventory_code LIKE ? OR serial_no LIKE ?)');
      params.push(q, q, q);
    }

    const limit = Math.min(Number(f.limit) || 5000, 5000);
    const sql = `SELECT * FROM assets ${where.length ? `WHERE ${where.join(' AND ')}` : ''} ORDER BY updated_at DESC LIMIT ?`;
    params.push(limit);

    const [rows] = await pool.query(sql, params);
    res.json({ assets: rows.map(rowToAsset) });
  }),
);

// GET /api/custody-options - distinct custody values from assets combined with
// the editable custody option list. (Defined before GET /:id so it is not
// captured by the id route.)
router.get(
  '/custody-options',
  asyncRoute(async (req, res) => {
    const [assetRows] = await pool.query(
      "SELECT DISTINCT TRIM(custody) AS v FROM assets WHERE custody IS NOT NULL AND TRIM(custody) <> ''",
    );
    const [optRows] = await pool.query(
      "SELECT value FROM asset_options WHERE field = 'custody' ORDER BY value",
    );
    const set = new Set(assetRows.map((r) => r.v));
    optRows.forEach((r) => set.add(r.value));
    res.json({ values: [...set].sort((a, b) => a.localeCompare(b)) });
  }),
);

// GET /api/assets/:id
router.get(
  '/:id',
  asyncRoute(async (req, res) => {
    const id = Number(req.params.id);
    const [rows] = await pool.query('SELECT * FROM assets WHERE id = ?', [id]);
    if (!rows.length) throw new ApiError(404, 'not-found', 'Asset not found.');
    res.json(rowToAsset(rows[0]));
  }),
);

// ---------------------------------------------------------------------------
// CUSTODY HISTORY + TRANSFER
// ---------------------------------------------------------------------------

// GET /api/assets/:id/custody-history
router.get(
  '/:id/custody-history',
  asyncRoute(async (req, res) => {
    const id = Number(req.params.id);
    const [rows] = await pool.query(
      'SELECT * FROM custody_history WHERE asset_id = ? ORDER BY transfer_date DESC',
      [id],
    );
    res.json({ history: rows.map(rowToHistory) });
  }),
);

// POST /api/assets/:id/custody-transfer - atomically updates the asset's
// custody/location and appends a history entry.
router.post(
  '/:id/custody-transfer',
  requireAdmin,
  asyncRoute(async (req, res) => {
    const id = Number(req.params.id);
    const b = req.body || {};
    const conn = await pool.getConnection();
    try {
      await conn.beginTransaction();
      const [assetRows] = await conn.query('SELECT id FROM assets WHERE id = ? FOR UPDATE', [id]);
      if (!assetRows.length) throw new ApiError(404, 'not-found', 'Asset not found.');

      await conn.query(
        'UPDATE assets SET custody = ?, location = ?, updated_at = ? WHERE id = ?',
        [b.toCustody || '', b.toLocation || '', nowMysql(), id],
      );
      await conn.query(
        `INSERT INTO custody_history
           (asset_id, from_custody, to_custody, from_location, to_location, transfer_date, recorded_by, note)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          id,
          b.fromCustody || '',
          b.toCustody || '',
          b.fromLocation || '',
          b.toLocation || '',
          isoToMysqlLocal(b.transferDate) || nowMysql(),
          b.recordedBy || '',
          b.note || '',
        ],
      );
      await conn.commit();
      const [rows] = await conn.query('SELECT * FROM assets WHERE id = ?', [id]);
      res.json(rowToAsset(rows[0]));
    } catch (err) {
      await conn.rollback();
      throw err;
    } finally {
      conn.release();
    }
  }),
);

function isoToMysqlLocal(iso) {
  if (iso == null) return null;
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return null;
  const pad = (n) => String(n).padStart(2, '0');
  return (
    `${d.getUTCFullYear()}-${pad(d.getUTCMonth() + 1)}-${pad(d.getUTCDate())} ` +
    `${pad(d.getUTCHours())}:${pad(d.getUTCMinutes())}:${pad(d.getUTCSeconds())}`
  );
}

// ---------------------------------------------------------------------------
// EDITABLE OPTIONS
// ---------------------------------------------------------------------------

// GET /api/options/:field - stored values for a field (client falls back to
// its own defaults when the list is empty).
router.get(
  '/options/:field',
  asyncRoute(async (req, res) => {
    const [rows] = await pool.query(
      'SELECT value FROM asset_options WHERE field = ? ORDER BY value',
      [req.params.field],
    );
    res.json({ values: rows.map((r) => r.value) });
  }),
);

// POST /api/options/:field - add a value (idempotent).
router.post(
  '/options/:field',
  requireAdmin,
  asyncRoute(async (req, res) => {
    const value = String((req.body && req.body.value) || '').trim();
    if (!value) throw new ApiError(400, 'invalid-request', 'value is required.');
    await pool.query(
      'INSERT IGNORE INTO asset_options (field, value) VALUES (?, ?)',
      [req.params.field, value],
    );
    res.json({ ok: true });
  }),
);

// DELETE /api/options/:field - remove a value.
router.delete(
  '/options/:field',
  requireAdmin,
  asyncRoute(async (req, res) => {
    const value = String((req.body && req.body.value) || '');
    await pool.query('DELETE FROM asset_options WHERE field = ? AND value = ?', [
      req.params.field,
      value,
    ]);
    res.json({ ok: true });
  }),
);

module.exports = router;
