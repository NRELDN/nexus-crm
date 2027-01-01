<?php
declare(strict_types=1);

const REFRESH_COOKIE = 'crm_refresh';

function token_hash(string $token): string
{
    return hash('sha256', $token);
}

function bearer_token(): ?string
{
    $header = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
    if ($header === '' && function_exists('apache_request_headers')) {
        $headers = apache_request_headers();
        foreach ($headers as $k => $v) {
            if (strcasecmp($k, 'Authorization') === 0) {
                $header = $v;
                break;
            }
        }
    }
    if (preg_match('/^Bearer\s+([A-Za-z0-9]{32,128})$/i', trim($header), $m) === 1) {
        return $m[1];
    }
    return null;
}

/** Creates an access token and a rotating refresh token. Returns plain tokens. */
function issue_tokens(array $user, string $userAgent): array
{
    $cfg = crm_config()['app'];
    $access  = bin2hex(random_bytes(32));
    $refresh = bin2hex(random_bytes(32));

    q('INSERT INTO crm_auth_tokens (user_id, token_hash, kind, expires_at, user_agent) VALUES (?, ?, ?, ?, ?)',
        [(int) $user['id'], token_hash($access), 'access', date('Y-m-d H:i:s', time() + (int) $cfg['access_ttl']), substr($userAgent, 0, 190)]);
    q('INSERT INTO crm_auth_tokens (user_id, token_hash, kind, expires_at, user_agent) VALUES (?, ?, ?, ?, ?)',
        [(int) $user['id'], token_hash($refresh), 'refresh', date('Y-m-d H:i:s', time() + (int) $cfg['refresh_ttl']), substr($userAgent, 0, 190)]);

    // Housekeeping: drop this user's expired tokens so the table stays small.
    q('DELETE FROM crm_auth_tokens WHERE user_id = ? AND expires_at < NOW()', [(int) $user['id']]);

    return ['access' => $access, 'refresh' => $refresh, 'expires_in' => (int) $cfg['access_ttl']];
}

function set_refresh_cookie(string $token, int $ttl): void
{
    setcookie(REFRESH_COOKIE, $token, [
        'expires'  => time() + $ttl,
        'path'     => '/',
        'secure'   => (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off'),
        'httponly' => true,
        'samesite' => 'Strict',
    ]);
}

function clear_refresh_cookie(): void
{
    setcookie(REFRESH_COOKIE, '', ['expires' => time() - 3600, 'path' => '/', 'httponly' => true, 'samesite' => 'Strict']);
}

function user_by_token(string $token, string $kind = 'access'): ?array
{
    $row = q_one(
        'SELECT u.id, u.name, u.email, u.role, u.phone
           FROM crm_auth_tokens t
           JOIN crm_users u ON u.id = t.user_id
          WHERE t.token_hash = ? AND t.kind = ? AND t.revoked_at IS NULL
            AND t.expires_at > NOW() AND u.active = 1
          LIMIT 1',
        [token_hash($token), $kind]
    );
    return $row;
}

function require_user(): array
{
    $token = bearer_token();
    if ($token === null) {
        fail(401, 'unauthenticated', 'مطلوب تسجيل الدخول');
    }
    $user = user_by_token($token, 'access');
    if ($user === null) {
        fail(401, 'token_expired', 'انتهت الجلسة، سجّل الدخول تاني');
    }
    return $user;
}

function revoke(string $token, string $kind): void
{
    q('UPDATE crm_auth_tokens SET revoked_at = NOW() WHERE token_hash = ? AND kind = ? AND revoked_at IS NULL',
        [token_hash($token), $kind]);
}
