<?php
declare(strict_types=1);

/**
 * Additive migrations. Fresh installs get everything from db/schema.sql; an
 * install that already has tables gets the missing columns here, because
 * `CREATE TABLE IF NOT EXISTS` never alters an existing table.
 *
 * Runs at most once per request and costs one indexed settings lookup.
 */
const CRM_SCHEMA_VERSION = 5;

function ensure_schema(): void
{
    $row = q_one("SELECT v FROM crm_settings WHERE k = 'schema_version'");
    if ($row !== null && (int) $row['v'] >= CRM_SCHEMA_VERSION) {
        return;
    }
    migrate();
    q(
        "INSERT INTO crm_settings (k, v) VALUES ('schema_version', ?) ON DUPLICATE KEY UPDATE v = VALUES(v)",
        [(string) CRM_SCHEMA_VERSION]
    );
}

/** Adds whatever this version needs. Table and column names are literals. */
function migrate(): void
{
    $columns = [
        ['crm_users', 'username', "VARCHAR(60) NOT NULL DEFAULT ''"],
        ['crm_users', 'pin_hash', "VARCHAR(255) NOT NULL DEFAULT ''"],
        ['crm_users', 'last_login_at', 'DATETIME NULL DEFAULT NULL'],
        ['crm_contacts', 'source', "VARCHAR(40) NOT NULL DEFAULT ''"],
        ['crm_contacts', 'budget_min', 'DECIMAL(14,2) NOT NULL DEFAULT 0'],
        ['crm_contacts', 'budget_max', 'DECIMAL(14,2) NOT NULL DEFAULT 0'],
        ['crm_contacts', 'area', "VARCHAR(80) NOT NULL DEFAULT ''"],
        ['crm_contacts', 'next_follow_up', 'DATE NULL DEFAULT NULL'],
        ['crm_contacts', 'priority', "VARCHAR(16) NOT NULL DEFAULT 'normal'"],
        ['crm_tasks', 'owner_id', 'INT UNSIGNED NULL DEFAULT NULL'],
        // v5: per-user permissions the admin assigns, JSON array of keys.
        ['crm_users', 'permissions', 'TEXT NULL DEFAULT NULL'],
    ];
    foreach ($columns as $col) {
        [$table, $name, $definition] = $col;
        $found = q_one(
            'SELECT COUNT(*) AS n FROM information_schema.columns
              WHERE table_schema = DATABASE() AND table_name = ? AND column_name = ?',
            [$table, $name]
        );
        if ((int) ($found['n'] ?? 0) === 0) {
            q('ALTER TABLE ' . $table . ' ADD COLUMN ' . $name . ' ' . $definition);
        }
    }

    // v3.1: a manager role between admin and agent.
    $role = q_one(
        "SELECT column_type AS t FROM information_schema.columns
          WHERE table_schema = DATABASE() AND table_name = 'crm_users' AND column_name = 'role'"
    );
    if ($role !== null && stripos((string) $role['t'], 'manager') === false) {
        q("ALTER TABLE crm_users MODIFY COLUMN role ENUM('admin','manager','agent') NOT NULL DEFAULT 'agent'");
    }

    // Activities used to be an ENUM; the app writes kinds like contact.stage.
    $kind = q_one(
        "SELECT data_type AS t FROM information_schema.columns
          WHERE table_schema = DATABASE() AND table_name = 'crm_activities' AND column_name = 'kind'"
    );
    if ($kind !== null && strtolower((string) $kind['t']) === 'enum') {
        q("ALTER TABLE crm_activities MODIFY COLUMN kind VARCHAR(32) NOT NULL DEFAULT 'note'");
    }

    q("CREATE TABLE IF NOT EXISTS crm_notifications (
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
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
}
