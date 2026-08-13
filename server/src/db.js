// db.js - MySQL connection pool + automatic schema bootstrap.
const path = require('path');
const fs = require('fs');
require('dotenv').config();
const mysql = require('mysql2/promise');

const DB = {
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  name: process.env.DB_NAME || 'rspn',
};

// Main pool. Connections are created lazily on first query, so it is safe to
// construct this before the database exists (initSchema creates it first).
const pool = mysql.createPool({
  host: DB.host,
  port: DB.port,
  user: DB.user,
  password: DB.password,
  database: DB.name,
  waitForConnections: true,
  connectionLimit: 10,
  timezone: 'Z', // store / read DATETIMEs as UTC
  dateStrings: true,
});

// Creates the database (if needed) then runs schema.sql's CREATE TABLE
// statements on the main pool. Idempotent - safe to run on every boot.
async function initSchema() {
  // 1) Ensure the database exists using a bare connection (no default schema).
  const admin = await mysql.createConnection({
    host: DB.host,
    port: DB.port,
    user: DB.user,
    password: DB.password,
  });
  try {
    await admin.query(
      `CREATE DATABASE IF NOT EXISTS \`${DB.name}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`,
    );
  } finally {
    await admin.end();
  }

  // 2) Run the table definitions (skipping the CREATE DATABASE / USE / comment
  //    lines, which the pool connection does not need).
  const schemaPath = path.join(__dirname, '..', 'schema.sql');
  const raw = fs.readFileSync(schemaPath, 'utf8');
  const cleaned = raw
    .split('\n')
    .filter((line) => {
      const t = line.trim();
      const u = t.toUpperCase();
      return (
        t.length > 0 &&
        !t.startsWith('--') &&
        !u.startsWith('CREATE DATABASE') &&
        !u.startsWith('USE ')
      );
    })
    .join('\n');

  const statements = cleaned
    .split(';')
    .map((s) => s.trim())
    .filter((s) => s.length > 0);

  for (const stmt of statements) {
    await pool.query(stmt);
  }
}

module.exports = { pool, initSchema };
