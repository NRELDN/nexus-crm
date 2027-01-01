<?php
declare(strict_types=1);

function send_cors(): void
{
    $origin = $_SERVER['HTTP_ORIGIN'] ?? '';
    $allowed = (string) crm_config()['app']['origin'];
    if ($origin !== '' && rtrim($origin, '/') === rtrim($allowed, '/')) {
        header('Access-Control-Allow-Origin: ' . $origin);
        header('Access-Control-Allow-Credentials: true');
        header('Vary: Origin');
        header('Access-Control-Allow-Headers: Authorization, Content-Type, X-Setup-Key, X-Auth-Token');
        header('Access-Control-Allow-Methods: GET, POST, PATCH, OPTIONS');
        header('Access-Control-Max-Age: 600');
    }
}

function json_out(int $status, array $payload): void
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('X-Content-Type-Options: nosniff');
    header('Cache-Control: no-store');
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function fail(int $status, string $code, string $message): void
{
    json_out($status, ['code' => $code, 'message' => $message]);
}

function body_json(): array
{
    $raw = file_get_contents('php://input');
    if ($raw === false || trim($raw) === '') {
        return [];
    }
    $data = json_decode($raw, true);
    if (!is_array($data)) {
        fail(400, 'bad_json', 'صيغة الطلب غير صحيحة');
    }
    return $data;
}

function client_ip(): string
{
    return substr((string) ($_SERVER['REMOTE_ADDR'] ?? ''), 0, 45);
}

function str_field(array $src, string $key, int $max = 255): string
{
    $value = $src[$key] ?? '';
    if (!is_string($value)) {
        fail(422, 'invalid_field', 'قيمة غير صحيحة في الحقل ' . $key);
    }
    $value = trim($value);
    if (mb_strlen($value, 'UTF-8') > $max) {
        fail(422, 'invalid_field', 'الحقل ' . $key . ' أطول من المسموح');
    }
    return $value;
}
