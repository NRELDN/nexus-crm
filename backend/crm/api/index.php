<?php
declare(strict_types=1);
/**
 * Nexus CRM API — single front controller.
 * Everything under /api/ is routed here by .htaccess; nothing else in this
 * folder is reachable from the web.
 */
require __DIR__ . '/lib/db.php';
require __DIR__ . '/lib/http.php';
require __DIR__ . '/lib/auth.php';
require __DIR__ . '/lib/schema.php';
require __DIR__ . '/lib/repo.php';

send_cors();

$method = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
if ($method === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// Route = request path minus the folder this file lives in (/crm/api).
$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
$base = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'] ?? '/api/index.php')), '/');
if ($base !== '' && strpos($path, $base) === 0) {
    $path = substr($path, strlen($base));
}
$path = '/' . trim($path, '/');

try {
    // Cheap on every request (one settings row), migrates at most once. On a
    // fresh install there is no settings table yet: setup() creates it below.
    try {
        ensure_schema();
    } catch (Throwable $e) {
        error_log('[crm-api] migrate skipped: ' . $e->getMessage());
    }
    route($method, $path);
} catch (PDOException $e) {
    error_log('[crm-api] db: ' . $e->getMessage());
    fail(503, 'db_unavailable', 'قاعدة البيانات مش متاحة دلوقتي');
} catch (Throwable $e) {
    error_log('[crm-api] ' . $e->getMessage());
    fail(500, 'server_error', 'حصل خطأ في السيرفر');
}

function route(string $method, string $path): void
{
    // ---- public ----
    if ($method === 'GET' && ($path === '/v1/health' || $path === '/health')) {
        health();
    }
    if ($method === 'POST' && ($path === '/v1/setup' || $path === '/setup')) {
        setup();
    }
    if ($method === 'POST' && ($path === '/v1/auth/login' || $path === '/auth/login')) {
        login();
    }
    if ($method === 'POST' && ($path === '/v1/auth/refresh' || $path === '/auth/refresh')) {
        refresh();
    }
    if ($method === 'POST' && ($path === '/v1/auth/logout' || $path === '/auth/logout')) {
        logout();
    }

    // ---- authenticated ----
    $user = require_user();

    if ($method === 'GET' && $path === '/v1/auth/me') {
        json_out(200, ['user' => public_user($user)]);
    }
    if ($method === 'GET' && $path === '/v1/crm/permissions') {
        require_can($user, 'users.manage');
        json_out(200, ['permissions' => permission_catalogue()]);
    }
    if ($method === 'GET' && $path === '/v1/crm/snapshot') {
        json_out(200, snapshot($user));
    }
    if ($method === 'GET' && $path === '/v1/crm/contacts') {
        json_out(200, ['contacts' => contacts($user)]);
    }
    if ($method === 'GET' && $path === '/v1/crm/deals') {
        json_out(200, ['deals' => deals()]);
    }
    if ($method === 'GET' && $path === '/v1/crm/tasks') {
        json_out(200, ['tasks' => tasks($user)]);
    }
    if ($method === 'GET' && $path === '/v1/crm/activities') {
        json_out(200, ['activities' => activities($user)]);
    }
    if (preg_match('#^/v1/crm/deals/([A-Za-z0-9_-]{1,16})/stage$#', $path, $m) === 1 && $method === 'PATCH') {
        move_deal($user, $m[1]);
    }
    if (preg_match('#^/v1/crm/tasks/([A-Za-z0-9_-]{1,16})$#', $path, $m) === 1 && $method === 'PATCH') {
        toggle_task($user, $m[1]);
    }
    if (preg_match('#^/v1/crm/contacts/([A-Za-z0-9_-]{1,16})/notes$#', $path, $m) === 1 && $method === 'POST') {
        log_note($user, $m[1]);
    }
    if ($method === 'POST' && $path === '/v1/crm/contacts') {
        add_contact($user);
    }
    if (preg_match('#^/v1/crm/contacts/([A-Za-z0-9_-]{1,16})$#', $path, $m) === 1 && $method === 'PATCH') {
        update_contact($user, $m[1]);
    }
    if ($method === 'POST' && $path === '/v1/crm/deals') {
        add_deal($user);
    }
    if (preg_match('#^/v1/crm/deals/([A-Za-z0-9_-]{1,16})$#', $path, $m) === 1 && $method === 'PATCH') {
        update_deal($user, $m[1]);
    }
    if ($method === 'POST' && $path === '/v1/crm/tasks') {
        add_task($user);
    }
    if ($method === 'GET' && $path === '/v1/crm/users') {
        json_out(200, ['users' => users($user)]);
    }
    if ($method === 'POST' && $path === '/v1/crm/users') {
        add_user($user);
    }
    if (preg_match('#^/v1/crm/users/([0-9]{1,10})$#', $path, $m) === 1 && $method === 'PATCH') {
        update_user($user, (int) $m[1]);
    }
    if ($method === 'GET' && $path === '/v1/crm/notifications') {
        notifications($user);
    }
    if (preg_match('#^/v1/crm/notifications/([A-Za-z0-9_-]{1,24})$#', $path, $m) === 1 && $method === 'PATCH') {
        mark_notification($user, $m[1]);
    }
    if (preg_match('#^/v1/crm/contacts/([A-Za-z0-9_-]{1,16})/timeline$#', $path, $m) === 1 && $method === 'GET') {
        contact_timeline($user, $m[1]);
    }

    fail(404, 'not_found', 'المسار غير موجود');
}

function public_user(array $user): array
{
    return [
        'id'          => (int) $user['id'],
        'name'        => $user['name'],
        'email'       => $user['email'],
        'role'        => $user['role'],
        // What this account may see and do, so the app can hide what it cannot
        // do instead of offering a button that answers 403.
        'permissions' => permissions_for($user),
    ];
}

// ------------------------------------------------------------------ health
function health(): void
{
    $info = ['ok' => true, 'php' => PHP_VERSION, 'time' => date('c')];
    try {
        // Every CRM table carries the crm_ prefix: the database is shared with
        // another project, so a bare `users` would hit their table.
        $tables = [
            'users'    => 'crm_users',
            'contacts' => 'crm_contacts',
            'units'    => 'crm_units',
            'deals'    => 'crm_deals',
            'tasks'    => 'crm_tasks',
            'stages'   => 'crm_stages',
        ];
        $counts = [];
        foreach ($tables as $key => $table) {
            $counts[$key] = (int) (q_one('SELECT COUNT(*) AS n FROM ' . $table)['n'] ?? 0);
        }
        $info['db'] = 'ok';
        $info['counts'] = $counts;
        $info['seeded'] = $counts['stages'] > 0 && $counts['contacts'] > 0;
        $info['has_admin'] = $counts['users'] > 0;
    } catch (Throwable $e) {
        $info['db'] = 'unavailable';
        $info['db_error'] = 'schema or connection missing';
        http_response_code(503);
    }
    json_out(http_response_code() === 503 ? 503 : 200, $info);
}

// ------------------------------------------------------------------- setup
/** One-time installer. Needs the X-Setup-Key header from config.php. */
function setup(): void
{
    $key = $_SERVER['HTTP_X_SETUP_KEY'] ?? '';
    $expected = (string) crm_config()['app']['setup_key'];
    if ($expected === '' || $expected === 'CHANGE_ME_TO_A_LONG_RANDOM_STRING' || !hash_equals($expected, $key)) {
        fail(403, 'forbidden', 'مفتاح التثبيت غلط');
    }

    $body = body_json();
    $email = strtolower(str_field($body, 'admin_email', 190));
    $password = (string) ($body['admin_password'] ?? '');
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        fail(422, 'invalid_email', 'الإيميل غير صحيح');
    }
    if (strlen($password) < 10) {
        fail(422, 'weak_password', 'الباسورد لازم 10 حروف على الأقل');
    }

    $pdo = db();
    $applied = [];
    foreach (['schema.sql', 'seed.sql'] as $file) {
        $sql = file_get_contents(__DIR__ . '/db/' . $file);
        if ($sql === false) {
            fail(500, 'missing_sql', 'ملف SQL مش موجود: ' . $file);
        }
        $sql = preg_replace('/^\s*--.*$/m', '', $sql);
        foreach (preg_split('/;\s*(?:\r?\n|$)/', (string) $sql) as $stmt) {
            $stmt = trim($stmt);
            if ($stmt === '') {
                continue;
            }
            $pdo->exec($stmt);
        }
        $applied[] = $file;
    }

    $existing = q_one('SELECT id FROM crm_users WHERE email = ?', [$email]);
    if ($existing === null) {
        q('INSERT INTO crm_users (name, email, password_hash, role) VALUES (?, ?, ?, ?)',
            [str_field($body, 'admin_name', 120) ?: 'مدير النظام', $email, password_hash($password, PASSWORD_DEFAULT), 'admin']);
    } else {
        q('UPDATE crm_users SET password_hash = ? WHERE id = ?', [password_hash($password, PASSWORD_DEFAULT), (int) $existing['id']]);
    }

    // Mark the schema version now that the tables exist.
    try {
        ensure_schema();
    } catch (Throwable $e) {
        error_log('[crm-api] migrate after setup: ' . $e->getMessage());
    }

    json_out(200, [
        'ok' => true,
        'applied' => $applied,
        'admin' => $email,
        'counts' => [
            'contacts' => (int) q_one('SELECT COUNT(*) AS n FROM crm_contacts')['n'],
            'deals'    => (int) q_one('SELECT COUNT(*) AS n FROM crm_deals')['n'],
            'tasks'    => (int) q_one('SELECT COUNT(*) AS n FROM crm_tasks')['n'],
        ],
    ]);
}

// -------------------------------------------------------------------- auth
function login(): void
{
    $body = body_json();
    $email = strtolower(str_field($body, 'email', 190));
    $password = (string) ($body['password'] ?? '');
    $ip = client_ip();

    $recent = (int) (q_one(
        'SELECT COUNT(*) AS n FROM crm_auth_attempts WHERE (email = ? OR ip = ?) AND ok = 0 AND created_at > NOW() - INTERVAL 15 MINUTE',
        [$email, $ip]
    )['n'] ?? 0);
    if ($recent >= 6) {
        fail(429, 'too_many_attempts', 'محاولات كتير، استنى ربع ساعة وحاول تاني');
    }

    // Sign in with the email or with the username (NRELDN). An email match always wins;
    // a username match only counts when exactly one active account has it, so a shared
    // username can never land someone in a different account.
    $user = q_one('SELECT id, name, email, role, phone, password_hash FROM crm_users WHERE email = ? AND active = 1', [$email]);
    if ($user === null) {
        $byName = q_all(
            "SELECT id, name, email, role, phone, password_hash FROM crm_users WHERE username <> '' AND LOWER(username) = ? AND active = 1",
            [$email]
        );
        if (count($byName) === 1) {
            $user = $byName[0];
        }
    }
    $ok = $user !== null && password_verify($password, (string) $user['password_hash']);

    q('INSERT INTO crm_auth_attempts (email, ip, ok) VALUES (?, ?, ?)', [$email, $ip, $ok ? 1 : 0]);

    if (!$ok) {
        fail(401, 'invalid_credentials', 'الإيميل أو الباسورد غلط');
    }
    if (password_needs_rehash((string) $user['password_hash'], PASSWORD_DEFAULT)) {
        q('UPDATE crm_users SET password_hash = ? WHERE id = ?', [password_hash($password, PASSWORD_DEFAULT), (int) $user['id']]);
    }

    q('UPDATE crm_users SET last_login_at = NOW() WHERE id = ?', [(int) $user['id']]);
    $tokens = issue_tokens($user, (string) ($_SERVER['HTTP_USER_AGENT'] ?? ''));
    set_refresh_cookie($tokens['refresh'], (int) crm_config()['app']['refresh_ttl']);
    audit((int) $user['id'], 'login', 'user', (string) $user['id']);

    json_out(200, [
        'access_token'  => $tokens['access'],
        'refresh_token' => $tokens['refresh'],
        'expires_in'    => $tokens['expires_in'],
        'user'          => public_user($user),
    ]);
}

function refresh(): void
{
    $body = body_json();
    $token = (string) ($_COOKIE[REFRESH_COOKIE] ?? ($body['refresh_token'] ?? ''));
    if ($token === '') {
        fail(401, 'unauthenticated', 'مفيش جلسة');
    }
    $user = user_by_token($token, 'refresh');
    if ($user === null) {
        clear_refresh_cookie();
        fail(401, 'token_expired', 'انتهت الجلسة، سجّل الدخول تاني');
    }
    revoke($token, 'refresh');
    q('UPDATE crm_users SET last_login_at = NOW() WHERE id = ?', [(int) $user['id']]);
    $tokens = issue_tokens($user, (string) ($_SERVER['HTTP_USER_AGENT'] ?? ''));
    set_refresh_cookie($tokens['refresh'], (int) crm_config()['app']['refresh_ttl']);
    json_out(200, [
        'access_token'  => $tokens['access'],
        'refresh_token' => $tokens['refresh'],
        'expires_in'    => $tokens['expires_in'],
        'user'          => public_user($user),
    ]);
}

function logout(): void
{
    $token = bearer_token();
    if ($token !== null) {
        revoke($token, 'access');
    }
    $refresh = (string) ($_COOKIE[REFRESH_COOKIE] ?? '');
    if ($refresh !== '') {
        revoke($refresh, 'refresh');
    }
    clear_refresh_cookie();
    json_out(200, ['ok' => true]);
}
