// util.js - small helpers shared across routes.

// Wraps an async route handler so rejected promises reach the error middleware.
const asyncRoute = (fn) => (req, res, next) => fn(req, res, next).catch(next);

// Error type carrying an HTTP status + machine-readable code.
class ApiError extends Error {
  constructor(status, code, message) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

// Converts a MySQL date value (string 'YYYY-MM-DD HH:MM:SS', 'YYYY-MM-DD',
// a Date, or null) into an ISO-8601 string. DATETIMEs are stored as UTC.
function toIso(v) {
  if (v == null) return null;
  if (v instanceof Date) return v.toISOString();
  const s = String(v).trim();
  if (/^\d{4}-\d{2}-\d{2}$/.test(s)) return `${s}T00:00:00Z`; // DATE-only
  const t = s.replace(' ', 'T');
  if (t.endsWith('Z')) return t;
  if (/[+-]\d{2}:\d{2}$/.test(t)) return t;
  return `${t}Z`;
}

// Converts an ISO-8601 string to a MySQL DATETIME/DATE literal string (UTC).
// Returns null for null/empty/invalid input.
function isoToMysql(iso, dateOnly = false) {
  if (iso == null) return null;
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return null;
  const pad = (n) => String(n).padStart(2, '0');
  const base =
    `${d.getUTCFullYear()}-${pad(d.getUTCMonth() + 1)}-${pad(d.getUTCDate())}`;
  if (dateOnly) return base;
  return `${base} ${pad(d.getUTCHours())}:${pad(d.getUTCMinutes())}:${pad(
    d.getUTCSeconds(),
  )}`;
}

// Current UTC time as a MySQL DATETIME literal.
function nowMysql() {
  return isoToMysql(new Date().toISOString());
}

// Decodes an asset DB row into the camelCase JSON shape the Flutter app uses.
function rowToAsset(row) {
  return {
    id: String(row.id),
    category: row.category,
    typeOfItem: row.type_of_item,
    itemName: row.item_name,
    inventoryCode: row.inventory_code,
    serialNo: row.serial_no,
    project: row.project,
    custody: row.custody,
    location: row.location,
    yearOfPurchase: toIso(row.year_of_purchase),
    purchaseValue: Number(row.purchase_value),
    farValue: Number(row.far_value),
    marketValue: row.market_value != null ? Number(row.market_value) : null,
    flaggedForInsurance: !!row.flagged_for_insurance,
    verified: !!row.verified,
    lastVerifiedAt: toIso(row.last_verified_at),
    status: row.status,
    remarks: row.remarks,
    createdAt: toIso(row.created_at),
    updatedAt: toIso(row.updated_at),
    depreciationEnabled: !!row.depreciation_enabled,
    depreciationStartDate: toIso(row.depreciation_start_date),
    usefulLifeYears: Number(row.useful_life_years),
    salvageValue: Number(row.salvage_value),
  };
}

function rowToUser(row) {
  return {
    uid: String(row.id),
    email: row.email,
    name: row.name,
    role: row.role,
    office: row.office,
  };
}

function rowToHistory(row) {
  return {
    id: String(row.id),
    assetId: String(row.asset_id),
    fromCustody: row.from_custody,
    toCustody: row.to_custody,
    fromLocation: row.from_location,
    toLocation: row.to_location,
    transferDate: toIso(row.transfer_date),
    recordedBy: row.recorded_by,
    note: row.note,
  };
}

// Map of camelCase asset JSON field -> DB column. Used for INSERT/UPDATE.
const ASSET_COLUMNS = {
  category: 'category',
  typeOfItem: 'type_of_item',
  itemName: 'item_name',
  inventoryCode: 'inventory_code',
  serialNo: 'serial_no',
  project: 'project',
  custody: 'custody',
  location: 'location',
  yearOfPurchase: 'year_of_purchase',
  purchaseValue: 'purchase_value',
  farValue: 'far_value',
  marketValue: 'market_value',
  flaggedForInsurance: 'flagged_for_insurance',
  verified: 'verified',
  lastVerifiedAt: 'last_verified_at',
  status: 'status',
  remarks: 'remarks',
  depreciationEnabled: 'depreciation_enabled',
  depreciationStartDate: 'depreciation_start_date',
  usefulLifeYears: 'useful_life_years',
  salvageValue: 'salvage_value',
};

// Converts a camelCase asset JSON object into a { columns: [], values: [] }
// pair ready for parameterized SQL. DATE columns are date-only.
function assetToRow(json) {
  const columns = [];
  const values = [];
  for (const [jsonKey, col] of Object.entries(ASSET_COLUMNS)) {
    if (jsonKey === 'id' || !(jsonKey in json)) continue;
    let v = json[jsonKey];
    if (v == null) {
      // Keep nullable columns as NULL; the rest fall back to '' / 0 defaults
      // handled by the DB for the ones we skip below. We always send NULL for
      // genuine nulls so stored values can be cleared.
      values.push(null);
    } else if (typeof v === 'boolean') {
      values.push(v ? 1 : 0);
    } else if (typeof v === 'number') {
      values.push(v);
    } else if (
      col === 'year_of_purchase' ||
      col === 'depreciation_start_date'
    ) {
      values.push(isoToMysql(v, true));
    } else if (col === 'last_verified_at') {
      values.push(isoToMysql(v));
    } else {
      values.push(String(v));
    }
    columns.push(col);
  }
  return { columns, values };
}

module.exports = {
  asyncRoute,
  ApiError,
  toIso,
  isoToMysql,
  nowMysql,
  rowToAsset,
  rowToUser,
  rowToHistory,
  assetToRow,
  ASSET_COLUMNS,
};
