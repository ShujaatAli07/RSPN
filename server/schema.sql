-- RSPN Asset Management - MySQL schema
-- Run once:  mysql -u root -p < schema.sql
-- (The server also runs these CREATE TABLE IF NOT EXISTS statements on boot.)

CREATE DATABASE IF NOT EXISTS rspn CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE rspn;

-- Staff accounts. Roles: admin (full access) | storekeeper (read-only).
CREATE TABLE IF NOT EXISTS users (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  email         VARCHAR(255) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  name          VARCHAR(255) NOT NULL,
  role          ENUM('admin','storekeeper','field_viewer') NOT NULL DEFAULT 'storekeeper',
  office        VARCHAR(255) NOT NULL DEFAULT '',
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- IT asset register (mirrors the NGO's paper register).
CREATE TABLE IF NOT EXISTS assets (
  id                       INT AUTO_INCREMENT PRIMARY KEY,
  category                 VARCHAR(100) NOT NULL DEFAULT 'Other',
  type_of_item             VARCHAR(100) NOT NULL DEFAULT '',
  item_name                VARCHAR(255) NOT NULL,
  inventory_code           VARCHAR(120) NOT NULL UNIQUE,
  serial_no                VARCHAR(120) NOT NULL DEFAULT '',
  project                  VARCHAR(120) NOT NULL DEFAULT '',
  custody                  VARCHAR(120) NOT NULL DEFAULT '',
  location                 VARCHAR(120) NOT NULL DEFAULT '',
  year_of_purchase         DATE NULL,
  purchase_value           DECIMAL(14,2) NOT NULL DEFAULT 0,
  far_value                DECIMAL(14,2) NOT NULL DEFAULT 0,
  market_value             DECIMAL(14,2) NULL,
  flagged_for_insurance    TINYINT(1) NOT NULL DEFAULT 0,
  verified                 TINYINT(1) NOT NULL DEFAULT 0,
  last_verified_at         DATETIME NULL,
  status                   VARCHAR(50) NOT NULL DEFAULT 'active',
  remarks                  TEXT NOT NULL,
  depreciation_enabled     TINYINT(1) NOT NULL DEFAULT 0,
  depreciation_start_date  DATE NULL,
  useful_life_years        DECIMAL(8,2) NOT NULL DEFAULT 0,
  salvage_value            DECIMAL(14,2) NOT NULL DEFAULT 0,
  created_at               DATETIME NOT NULL,
  updated_at               DATETIME NOT NULL
);

-- Audit trail of custody transfers (one row per transfer).
CREATE TABLE IF NOT EXISTS custody_history (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  asset_id       INT NOT NULL,
  from_custody   VARCHAR(120) NOT NULL DEFAULT '',
  to_custody     VARCHAR(120) NOT NULL DEFAULT '',
  from_location  VARCHAR(120) NOT NULL DEFAULT '',
  to_location    VARCHAR(120) NOT NULL DEFAULT '',
  transfer_date  DATETIME NOT NULL,
  recorded_by    VARCHAR(255) NOT NULL DEFAULT '',
  note           TEXT NOT NULL,
  FOREIGN KEY (asset_id) REFERENCES assets(id) ON DELETE CASCADE
);

-- User-editable dropdown option values (one row per field/value).
CREATE TABLE IF NOT EXISTS asset_options (
  id    INT AUTO_INCREMENT PRIMARY KEY,
  field VARCHAR(50) NOT NULL,
  value VARCHAR(255) NOT NULL,
  UNIQUE KEY uq_field_value (field, value)
);
