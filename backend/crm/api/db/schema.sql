-- ============================================================
-- Nexus CRM — real-estate CRM schema (MySQL 5.7 / MariaDB 10.x)
-- charset utf8mb4 for Arabic text. InnoDB, no JSON columns, no
-- window functions: works on AwardSpace free shared MySQL.
-- ============================================================
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS crm_users (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(120) NOT NULL,
  email         VARCHAR(190) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  role          ENUM('admin','manager','agent') NOT NULL DEFAULT 'agent',
  phone         VARCHAR(32) NOT NULL DEFAULT '',
  username      VARCHAR(60) NOT NULL DEFAULT '',
  pin_hash      VARCHAR(255) NOT NULL DEFAULT '',
  last_login_at DATETIME NULL DEFAULT NULL,
  active        TINYINT(1) NOT NULL DEFAULT 1,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_auth_tokens (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id     INT UNSIGNED NOT NULL,
  token_hash  CHAR(64) NOT NULL,
  kind        ENUM('access','refresh') NOT NULL,
  expires_at  DATETIME NOT NULL,
  revoked_at  DATETIME NULL DEFAULT NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  user_agent  VARCHAR(190) NOT NULL DEFAULT '',
  PRIMARY KEY (id),
  UNIQUE KEY uq_tokens_hash (token_hash),
  KEY ix_tokens_user (user_id, kind, expires_at),
  CONSTRAINT fk_crm_tokens_user FOREIGN KEY (user_id) REFERENCES crm_users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_auth_attempts (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  email      VARCHAR(190) NOT NULL,
  ip         VARCHAR(45) NOT NULL,
  ok         TINYINT(1) NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_attempts (email, created_at),
  KEY ix_attempts_ip (ip, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_stages (
  id         VARCHAR(8) NOT NULL,
  name       VARCHAR(60) NOT NULL,
  hint       VARCHAR(160) NOT NULL DEFAULT '',
  sort_order INT NOT NULL DEFAULT 0,
  is_won     TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_contacts (
  id         VARCHAR(16) NOT NULL,
  name       VARCHAR(120) NOT NULL,
  kind       ENUM('buyer','seller','tenant','investor','other') NOT NULL DEFAULT 'buyer',
  role       VARCHAR(80) NOT NULL DEFAULT '',
  company    VARCHAR(120) NOT NULL DEFAULT '',
  phone      VARCHAR(32) NOT NULL DEFAULT '',
  email      VARCHAR(190) NOT NULL DEFAULT '',
  city       VARCHAR(80) NOT NULL DEFAULT '',
  stage_id   VARCHAR(8) NULL DEFAULT NULL,
  score      TINYINT UNSIGNED NOT NULL DEFAULT 0,
  value      DECIMAL(14,2) NOT NULL DEFAULT 0,
  last_touch DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  owner_id   INT UNSIGNED NULL DEFAULT NULL,
  source     VARCHAR(40) NOT NULL DEFAULT '',
  budget_min DECIMAL(14,2) NOT NULL DEFAULT 0,
  budget_max DECIMAL(14,2) NOT NULL DEFAULT 0,
  area       VARCHAR(80) NOT NULL DEFAULT '',
  next_follow_up DATE NULL DEFAULT NULL,
  priority   VARCHAR(16) NOT NULL DEFAULT 'normal',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_contacts_stage (stage_id),
  KEY ix_contacts_kind (kind)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_contact_tags (
  contact_id VARCHAR(16) NOT NULL,
  tag        VARCHAR(60) NOT NULL,
  PRIMARY KEY (contact_id, tag),
  CONSTRAINT fk_crm_tags_contact FOREIGN KEY (contact_id) REFERENCES crm_contacts (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_units (
  id           VARCHAR(16) NOT NULL,
  code         VARCHAR(32) NOT NULL,
  title        VARCHAR(160) NOT NULL,
  unit_type    ENUM('apartment','villa','townhouse','duplex','penthouse','office','studio','chalet') NOT NULL DEFAULT 'apartment',
  compound     VARCHAR(120) NOT NULL DEFAULT '',
  city         VARCHAR(80) NOT NULL DEFAULT '',
  area_sqm     INT UNSIGNED NOT NULL DEFAULT 0,
  bedrooms     TINYINT UNSIGNED NOT NULL DEFAULT 0,
  bathrooms    TINYINT UNSIGNED NOT NULL DEFAULT 0,
  price        DECIMAL(14,2) NOT NULL DEFAULT 0,
  purpose      ENUM('sale','rent') NOT NULL DEFAULT 'sale',
  status       ENUM('available','reserved','sold','rented') NOT NULL DEFAULT 'available',
  seller_id    VARCHAR(16) NULL DEFAULT NULL,
  note         VARCHAR(255) NOT NULL DEFAULT '',
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_units_code (code),
  KEY ix_units_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_deals (
  id              VARCHAR(16) NOT NULL,
  title           VARCHAR(160) NOT NULL,
  unit_id         VARCHAR(16) NULL DEFAULT NULL,
  contact_id      VARCHAR(16) NULL DEFAULT NULL,
  stage_id        VARCHAR(8) NOT NULL,
  owner_name      VARCHAR(80) NOT NULL DEFAULT '',
  value           DECIMAL(14,2) NOT NULL DEFAULT 0,
  probability     TINYINT UNSIGNED NOT NULL DEFAULT 0,
  expected_close  DATE NULL DEFAULT NULL,
  note            VARCHAR(255) NOT NULL DEFAULT '',
  stage_entered_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  closed_at       DATETIME NULL DEFAULT NULL,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_deals_stage (stage_id),
  KEY ix_deals_contact (contact_id),
  CONSTRAINT fk_crm_deals_stage FOREIGN KEY (stage_id) REFERENCES crm_stages (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_deal_stage_history (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  deal_id    VARCHAR(16) NOT NULL,
  from_stage VARCHAR(8) NULL DEFAULT NULL,
  to_stage   VARCHAR(8) NOT NULL,
  changed_by INT UNSIGNED NULL DEFAULT NULL,
  changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_history_deal (deal_id, changed_at),
  CONSTRAINT fk_crm_history_deal FOREIGN KEY (deal_id) REFERENCES crm_deals (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_tasks (
  id         VARCHAR(16) NOT NULL,
  title      VARCHAR(190) NOT NULL,
  project    VARCHAR(120) NOT NULL DEFAULT '',
  contact_id VARCHAR(16) NULL DEFAULT NULL,
  due_at     DATETIME NOT NULL,
  done       TINYINT(1) NOT NULL DEFAULT 0,
  priority   ENUM('low','normal','high','critical') NOT NULL DEFAULT 'normal',
  owner_name VARCHAR(80) NOT NULL DEFAULT '',
  owner_id   INT UNSIGNED NULL DEFAULT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_tasks_done (done, due_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_activities (
  id         VARCHAR(16) NOT NULL,
  kind       VARCHAR(32) NOT NULL DEFAULT 'note',
  title      VARCHAR(190) NOT NULL,
  detail     VARCHAR(255) NOT NULL DEFAULT '',
  contact_id VARCHAR(16) NULL DEFAULT NULL,
  deal_id    VARCHAR(16) NULL DEFAULT NULL,
  who        VARCHAR(80) NOT NULL DEFAULT '',
  at_time    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_activities_time (at_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_notes (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  contact_id VARCHAR(16) NOT NULL,
  author_id  INT UNSIGNED NULL DEFAULT NULL,
  body       VARCHAR(1000) NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_notes_contact (contact_id, created_at),
  CONSTRAINT fk_crm_notes_contact FOREIGN KEY (contact_id) REFERENCES crm_contacts (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_revenue_points (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  label      VARCHAR(20) NOT NULL,
  actual     DECIMAL(14,2) NOT NULL DEFAULT 0,
  target     DECIMAL(14,2) NOT NULL DEFAULT 0,
  sort_order INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_settings (
  k VARCHAR(64) NOT NULL,
  v VARCHAR(255) NOT NULL DEFAULT '',
  PRIMARY KEY (k)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS crm_audit_log (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    INT UNSIGNED NULL DEFAULT NULL,
  action     VARCHAR(64) NOT NULL,
  entity     VARCHAR(40) NOT NULL DEFAULT '',
  entity_id  VARCHAR(40) NOT NULL DEFAULT '',
  ip         VARCHAR(45) NOT NULL DEFAULT '',
  at_time    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_audit_time (at_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- v3: the bell. One row per (user, event); read_at NULL means unread.
CREATE TABLE IF NOT EXISTS crm_notifications (
  id         VARCHAR(24) NOT NULL,
  user_id    INT UNSIGNED NOT NULL,
  kind       VARCHAR(32) NOT NULL DEFAULT 'task.assigned',
  title      VARCHAR(190) NOT NULL,
  detail     VARCHAR(255) NOT NULL DEFAULT '',
  entity     VARCHAR(24) NOT NULL DEFAULT '',
  entity_id  VARCHAR(24) NOT NULL DEFAULT '',
  read_at    DATETIME NULL DEFAULT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_notif_user (user_id, read_at, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
