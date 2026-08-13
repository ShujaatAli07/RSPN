// index.js - RSPN Asset Management backend API entry point.
require('dotenv').config();
const express = require('express');
const cors = require('cors');
const { initSchema } = require('./db');
const { requireAuth } = require('./auth');
const assets = require('./assets');

const app = express();
app.use(cors());
app.use(express.json({ limit: '10mb' }));

app.get('/api/health', (_req, res) => res.json({ ok: true }));

app.use('/api/auth', require('./auth').router);
// Everything under /api/assets requires a valid JWT.
app.use('/api/assets', requireAuth, assets);

// 404
app.use((req, res) => {
  res.status(404).json({ message: `Not found: ${req.method} ${req.originalUrl}` });
});

// Error handler: maps ApiError -> status/code; everything else -> 500.
// eslint-disable-next-line no-unused-vars
app.use((err, req, res, _next) => {
  const status = err.status || 500;
  if (status >= 500) console.error(err);
  res.status(status).json({
    message: err.message || 'Internal server error.',
    code: err.code || 'server-error',
  });
});

const PORT = Number(process.env.PORT || 8080);

initSchema()
  .then(() => {
    app.listen(PORT, () => {
      console.log(`RSPN API listening on http://localhost:${PORT}`);
    });
  })
  .catch((err) => {
    console.error('Failed to initialize database:', err.message);
    console.error('Check DB_* values in server/.env and that MySQL is running.');
    process.exit(1);
  });
