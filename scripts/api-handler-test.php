<?php
declare(strict_types=1);
// Runs the API handlers against a stubbed database, so request/response logic
// and the SQL they build are really executed without MySQL:
//   php scripts/api-handler-test.php
// Prints one line per check and exits non-zero on failure.

class FailEx extends Exception { public function __construct(public int $status, public string $errCode, public string $msg) { parent::__construct($msg); } }
class OutEx extends Exception { public function __construct(public int $status, public array $payload) { parent::__construct('out'); } }

$GLOBALS['rows'] = [];      // substring => rows for q_all
$GLOBALS['one'] = [];       // substring => row for q_one
$GLOBALS['sql'] = [];       // recorded writes
$GLOBALS['calls'] = [];     // every query + params, reads included
$GLOBALS['body'] = [];

class FakeDb { public function lastInsertId(): string { return '7'; } }
function db(): FakeDb { static $d = null; return $d ??= new FakeDb(); }
function crm_config(): array { return ['db' => [], 'app' => ['origin' => 'http://x', 'access_ttl' => 900, 'refresh_ttl' => 10, 'setup_key' => 'k', 'debug' => false]]; }

function q(string $sql, array $params = []): object {
    $GLOBALS['sql'][] = [$sql, $params];
    $GLOBALS['calls'][] = [$sql, $params];
    return new class { public function fetchAll(): array { return []; } public function fetch() { return false; } };
}
function q_all(string $sql, array $params = []): array {
    $GLOBALS['calls'][] = [$sql, $params];
    foreach ($GLOBALS['rows'] as $needle => $rows) { if (str_contains($sql, $needle)) { return $rows; } }
    return [];
}
function q_one(string $sql, array $params = []): ?array {
    $GLOBALS['calls'][] = [$sql, $params];
    foreach ($GLOBALS['one'] as $needle => $row) { if (str_contains($sql, $needle)) { return $row; } }
    return null;
}
function audit(?int $u, string $a, string $e = '', string $i = ''): void { $GLOBALS['sql'][] = ['AUDIT ' . $a, [$u]]; }
function client_ip(): string { return '127.0.0.1'; }
function body_json(): array { return $GLOBALS['body']; }
function str_field(array $src, string $key, int $max = 255): string {
    $v = $src[$key] ?? '';
    if (!is_string($v)) { throw new FailEx(422, 'invalid_field', $key); }
    $v = trim($v);
    if (mb_strlen($v, 'UTF-8') > $max) { throw new FailEx(422, 'invalid_field', $key); }
    return $v;
}
function fail(int $s, string $c, string $m): void { throw new FailEx($s, $c, $m); }
function json_out(int $s, array $p): void { throw new OutEx($s, $p); }

require __DIR__ . '/../backend/crm/api/lib/auth.php';
require __DIR__ . '/../backend/crm/api/lib/repo.php';

function reset_state(): void {
    $GLOBALS['rows'] = [];
    $GLOBALS['one'] = [];
    $GLOBALS['sql'] = [];
    $GLOBALS['calls'] = [];
    $GLOBALS['body'] = [];
}

/** The last query whose text contains $needle, or null. */
function last_call(string $needle): ?array {
    foreach (array_reverse($GLOBALS['calls']) as $c) {
        if (str_contains($c[0], $needle)) { return $c; }
    }
    return null;
}
function expect_out(callable $fn): OutEx { try { $fn(); } catch (OutEx $e) { return $e; } throw new Exception('expected json_out'); }
function expect_fail(callable $fn): FailEx { try { $fn(); } catch (FailEx $e) { return $e; } throw new Exception('expected fail'); }
function writes(): string { return implode(' || ', array_map(fn($q) => $q[0], $GLOBALS['sql'])); }

$admin = ['id' => 1, 'name' => 'نور', 'role' => 'admin'];
$agent = ['id' => 2, 'name' => 'سلمى', 'role' => 'agent'];
$ok = 0; $bad = 0;
function check(string $name, bool $cond): void { global $ok, $bad; if ($cond) { $ok++; echo "  ok  $name\n"; } else { $bad++; echo "  FAIL $name\n"; } }

// 1. users() maps rows + lead counts
reset_state();
$GLOBALS['rows']['FROM crm_users'] = [['id' => 1, 'name' => 'نور', 'username' => 'nour', 'email' => 'a@b.c', 'role' => 'admin', 'phone' => '', 'active' => 1, 'created_at' => '2026-12-31 10:00:00', 'last_login_at' => null]];
$GLOBALS['rows']['GROUP BY owner_id'] = [['owner_id' => 1, 'n' => 4]];
$u = users();
check('users maps', $u[0]['username'] === 'nour' && $u[0]['leads'] === 4 && $u[0]['active'] === true);

// 2. add_user: admin only
reset_state(); $GLOBALS['body'] = ['name' => 'سلمى', 'email' => 's@x.com', 'pin' => '1234', 'username' => 'salma'];
$f = expect_fail(fn() => add_user($agent));
check('add_user refuses non-admin', $f->status === 403);
reset_state(); $GLOBALS['body'] = ['name' => 'سلمى', 'email' => 's@x.com', 'pin' => '12'];
$f = expect_fail(fn() => add_user($admin));
check('add_user rejects short pin', $f->status === 422);
reset_state(); $GLOBALS['body'] = ['name' => 'سلمى', 'email' => 's@x.com', 'pin' => '1234'];
$o = expect_out(fn() => add_user($admin));
check('add_user inserts and returns id', $o->status === 201 && $o->payload['id'] === 7 && str_contains(writes(), 'INSERT INTO crm_users'));

// 3. update_user: pin reset writes both hashes; self-deactivate refused
reset_state(); $GLOBALS['one']['FROM crm_users WHERE id = ?'] = ['id' => 2, 'role' => 'agent'];
$GLOBALS['body'] = ['pin' => '4321'];
$o = expect_out(fn() => update_user($admin, 2));
check('reset pin writes pin_hash + password_hash', str_contains(writes(), 'pin_hash = ?') && str_contains(writes(), 'password_hash = ?'));
reset_state(); $GLOBALS['one']['FROM crm_users WHERE id = ?'] = ['id' => 1, 'role' => 'admin'];
$GLOBALS['body'] = ['active' => false];
$f = expect_fail(fn() => update_user($admin, 1));
check('cannot deactivate yourself', $f->status === 422);

// 4. add_task: notification + activity
reset_state();
$GLOBALS['one']['SELECT id, name FROM crm_users'] = ['id' => 2, 'name' => 'سلمى'];
$GLOBALS['one']['SELECT id FROM crm_contacts'] = ['id' => 'c1'];
$GLOBALS['body'] = ['title' => 'اتصل بأحمد', 'due_at' => '2027-01-02 10:00:00', 'priority' => 'high', 'owner_id' => 2, 'contact_id' => 'c1'];
$o = expect_out(fn() => add_task($admin));
$w = writes();
check('task insert', str_contains($w, 'INSERT INTO crm_tasks'));
check('task notifies assignee', str_contains($w, 'INSERT INTO crm_notifications'));
check('task logs lead activity', str_contains($w, 'INSERT INTO crm_activities'));

// 5. update_contact: stage move logs activity with from|to
reset_state();
$GLOBALS['one']['SELECT id, stage_id, owner_id FROM crm_contacts'] = ['id' => 'c1', 'stage_id' => 'p'];
$GLOBALS['one']['FROM crm_stages WHERE id'] = ['id' => 'n'];
$GLOBALS['body'] = ['stage_id' => 'n'];
$o = expect_out(fn() => update_contact($admin, 'c1'));
$w = writes();
check('stage update runs', str_contains($w, 'UPDATE crm_contacts SET stage_id = ?'));
check('stage logs activity', str_contains($w, 'INSERT INTO crm_activities'));
$act = array_values(array_filter($GLOBALS['sql'], fn($x) => str_contains($x[0], 'crm_activities')))[0];
check('activity detail is to|from', in_array('n|p', $act[1], true));

// 6. update_contact: assignment notifies the new owner
reset_state();
$GLOBALS['one']['SELECT id, stage_id, owner_id FROM crm_contacts'] = ['id' => 'c1', 'stage_id' => 'p'];
$GLOBALS['one']['FROM crm_users WHERE id'] = ['id' => 2, 'name' => 'سلمى'];
$GLOBALS['one']['SELECT name FROM crm_contacts'] = ['name' => 'أحمد'];
$GLOBALS['body'] = ['owner_id' => 2];
$o = expect_out(fn() => update_contact($admin, 'c1'));
$w = writes();
check('assignment updates owner_id', str_contains($w, 'owner_id = ?'));
check('assignment notifies', str_contains($w, 'INSERT INTO crm_notifications'));

// 7. unknown stage is refused
reset_state();
$GLOBALS['one']['SELECT id, stage_id, owner_id FROM crm_contacts'] = ['id' => 'c1', 'stage_id' => 'p'];
$GLOBALS['body'] = ['stage_id' => 'zz'];
$f = expect_fail(fn() => update_contact($admin, 'c1'));
check('unknown stage refused', $f->status === 422);

// 8. notifications + mark
reset_state();
$GLOBALS['rows']['FROM crm_notifications'] = [['id' => 'n1', 'kind' => 'task.assigned', 'title' => 'مهمة', 'detail' => '', 'entity' => 'task', 'entity_id' => 't1', 'read_at' => null, 'created_at' => '2026-12-31 21:00:00']];
$o = expect_out(fn() => notifications($admin));
check('notifications map read flag', $o->payload['notifications'][0]['read'] === false);
reset_state();
$GLOBALS['one']['FROM crm_notifications WHERE id'] = ['id' => 'n1'];
$o = expect_out(fn() => mark_notification($admin, 'n1'));
check('mark read updates', str_contains(writes(), 'read_at = NOW()'));

// 9. contact_timeline 404s for a missing lead
reset_state();
$f = expect_fail(fn() => contact_timeline($admin, 'nope'));
check('timeline 404', $f->status === 404);

// 10. add_contact + add_deal
reset_state();
$GLOBALS['one']['FROM crm_stages WHERE id'] = ['id' => 'q'];
$GLOBALS['body'] = ['name' => 'ليد جديد', 'city' => 'القاهرة', 'phone' => '0100', 'role' => 'مشتري', 'value' => 1000];
$o = expect_out(fn() => add_contact($admin));
check('add_contact inserts + logs', str_contains(writes(), 'INSERT INTO crm_contacts') && str_contains(writes(), 'INSERT INTO crm_activities'));
reset_state();
$GLOBALS['one']['FROM crm_stages WHERE id'] = ['id' => 'q'];
$GLOBALS['body'] = ['title' => 'شقة', 'value' => 2000000, 'stage_id' => 'q', 'owner_name' => 'نور', 'compound' => 'بالم'];
$o = expect_out(fn() => add_deal($admin));
check('add_deal inserts', str_contains(writes(), 'INSERT INTO crm_deals'));

// 11. toggle_task delete path
reset_state();
$GLOBALS['one']['SELECT id FROM crm_tasks'] = ['id' => 't1'];
$GLOBALS['body'] = ['deleted' => true];
$o = expect_out(fn() => toggle_task($admin, 't1'));
check('task delete', str_contains(writes(), 'DELETE FROM crm_tasks'));

// 12. server-side scoping: an agent sees only their own rows
reset_state();
contacts($agent);
$c = last_call('FROM crm_contacts c');
check('agent contacts scoped to owner', str_contains($c[0], 'WHERE c.owner_id = ?') && $c[1] === [2]);
reset_state();
contacts($admin);
$c = last_call('FROM crm_contacts c');
check('admin contacts unscoped', !str_contains($c[0], 'owner_id = ?'));
reset_state();
contacts(['id' => 3, 'name' => 'مدير', 'role' => 'manager']);
$c = last_call('FROM crm_contacts c');
check('manager contacts unscoped', !str_contains($c[0], 'owner_id = ?'));

reset_state();
tasks($agent);
$c = last_call('FROM crm_tasks');
check('agent tasks scoped', str_contains($c[0], 'WHERE owner_id = ?') && $c[1] === [2]);
reset_state();
users($agent);
$c = last_call('FROM crm_users');
check('agent users list is self only', str_contains($c[0], 'WHERE id = ?') && $c[1] === [2]);
reset_state();
users($admin);
$c = last_call('FROM crm_users');
check('admin users list is everyone', !str_contains($c[0], 'WHERE id = ?'));

// 13. an agent cannot read or write another rep's lead
reset_state();
$GLOBALS['one']['SELECT id, owner_id FROM crm_contacts'] = ['id' => 'c9', 'owner_id' => 1];
$f = expect_fail(fn() => contact_timeline($agent, 'c9'));
check('agent cannot read foreign lead timeline', $f->status === 403);
reset_state();
$GLOBALS['one']['SELECT id, owner_id FROM crm_contacts'] = ['id' => 'c1', 'owner_id' => 2];
$GLOBALS['rows']['FROM crm_activities'] = [];
$o = expect_out(fn() => contact_timeline($agent, 'c1'));
check('agent reads own lead timeline', $o->status === 200);

reset_state();
$GLOBALS['one']['SELECT id, stage_id, owner_id FROM crm_contacts'] = ['id' => 'c9', 'stage_id' => 'p', 'owner_id' => 1];
$GLOBALS['body'] = ['stage_id' => 'n'];
$f = expect_fail(fn() => update_contact($agent, 'c9'));
check('agent cannot move a foreign lead', $f->status === 403);

reset_state();
$GLOBALS['one']['SELECT id, stage_id, owner_id FROM crm_contacts'] = ['id' => 'c1', 'stage_id' => 'p', 'owner_id' => 2];
$GLOBALS['body'] = ['owner_id' => 1];
$f = expect_fail(fn() => update_contact($agent, 'c1'));
check('agent cannot reassign a lead', $f->status === 403);

// 14. writes land on the agent, and agents cannot assign work to others
reset_state();
$GLOBALS['one']['FROM crm_stages WHERE id'] = ['id' => 'q'];
$GLOBALS['body'] = ['name' => 'ليد', 'phone' => '0100'];
$o = expect_out(fn() => add_contact($agent));
$ins = last_call('INSERT INTO crm_contacts');
check('agent lead is owned by the agent', in_array(2, $ins[1], true));

reset_state();
$GLOBALS['one']['SELECT id, name FROM crm_users'] = ['id' => 3, 'name' => 'كريم'];
$GLOBALS['body'] = ['title' => 'مهمة', 'owner_id' => 3];
$f = expect_fail(fn() => add_task($agent));
check('agent cannot assign a task to someone else', $f->status === 403);

// 15. manager is a real, assignable role
reset_state();
$GLOBALS['body'] = ['name' => 'منى', 'email' => 'm@x.com', 'pin' => '1234', 'role' => 'manager'];
$o = expect_out(fn() => add_user($admin));
$ins = last_call('INSERT INTO crm_users');
check('create stores manager', in_array('manager', $ins[1], true));

reset_state();
$GLOBALS['one']['FROM crm_users WHERE id = ?'] = ['id' => 2, 'role' => 'agent'];
$GLOBALS['body'] = ['role' => 'manager'];
$o = expect_out(fn() => update_user($admin, 2));
$upd = last_call('UPDATE crm_users SET');
check('update promotes to manager', in_array('manager', $upd[1], true));

reset_state();
$GLOBALS['one']['FROM crm_users WHERE id = ?'] = ['id' => 2, 'role' => 'agent'];
$GLOBALS['body'] = ['role' => 'boss'];
$f = expect_fail(fn() => update_user($admin, 2));
check('unknown role is refused, not silently downgraded', $f->status === 422);

reset_state();
$GLOBALS['one']['FROM crm_users WHERE id = ?'] = ['id' => 2, 'role' => 'admin'];
$GLOBALS['one']['COUNT(*) AS n FROM crm_users'] = ['n' => 0];
$GLOBALS['body'] = ['role' => 'agent'];
$f = expect_fail(fn() => update_user($admin, 2));
check('cannot demote the last admin', $f->status === 422);

// 16. the access token is found however the host delivers it
$token = str_repeat('a', 64);
$_SERVER['HTTP_AUTHORIZATION'] = 'Bearer ' . $token;
check('authorization header read', bearer_token() === $token);
unset($_SERVER['HTTP_AUTHORIZATION']);
$_SERVER['REDIRECT_HTTP_AUTHORIZATION'] = 'Bearer ' . $token;
check('redirected authorization read', bearer_token() === $token);
unset($_SERVER['REDIRECT_HTTP_AUTHORIZATION']);
$_SERVER['HTTP_X_AUTH_TOKEN'] = $token;
check('x-auth-token fallback read', bearer_token() === $token);
unset($_SERVER['HTTP_X_AUTH_TOKEN']);
check('no header means no token', bearer_token() === null);

echo "\n$ok passed, $bad failed\n";
exit($bad === 0 ? 0 : 1);
