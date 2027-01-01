<?php
declare(strict_types=1);

function iso(?string $dt): ?string
{
    if ($dt === null || $dt === '') {
        return null;
    }
    $ts = strtotime($dt);
    return $ts === false ? null : date('c', $ts);
}

/** Reads a role from the body: admin, manager or agent. Anything else is a 422. */
function body_role(array $body, string $default): string
{
    $role = strtolower(str_field($body, 'role', 10));
    if ($role === '') {
        return $default;
    }
    if (!in_array($role, ['admin', 'manager', 'agent'], true)) {
        fail(422, 'invalid_role', 'الدور لازم يكون admin أو manager أو agent');
    }
    return $role;
}

/** Admin and manager see the whole company; an agent sees only their own work. */
function is_privileged(array $user): bool
{
    return in_array((string) ($user['role'] ?? ''), ['admin', 'manager'], true);
}

/**
 * Every permission the admin can grant, with the labels the app shows. One
 * list, so the API, the admin screen and the checks can never drift apart.
 */
function permission_catalogue(): array
{
    return [
        ['key' => 'leads.view_all', 'group' => 'leads', 'ar' => 'يشوف ليدز الفريق كلها', 'en' => 'See every lead'],
        ['key' => 'leads.create',   'group' => 'leads', 'ar' => 'يضيف ليد جديد', 'en' => 'Add a lead'],
        ['key' => 'leads.edit',     'group' => 'leads', 'ar' => 'يعدّل بيانات الليد', 'en' => 'Edit a lead'],
        ['key' => 'leads.delete',   'group' => 'leads', 'ar' => 'يحذف ليد', 'en' => 'Delete a lead'],
        ['key' => 'leads.assign',   'group' => 'leads', 'ar' => 'يسند ليد لموظف تاني', 'en' => 'Assign a lead to someone else'],
        ['key' => 'leads.export',   'group' => 'leads', 'ar' => 'يصدّر الليدز CSV', 'en' => 'Export leads as CSV'],
        ['key' => 'leads.import',   'group' => 'leads', 'ar' => 'يستورد ليدز من ملف', 'en' => 'Import leads from a file'],
        ['key' => 'tasks.view_all', 'group' => 'tasks', 'ar' => 'يشوف مهام الفريق كلها', 'en' => 'See every task'],
        ['key' => 'tasks.create',   'group' => 'tasks', 'ar' => 'يضيف مهمة', 'en' => 'Add a task'],
        ['key' => 'tasks.edit',     'group' => 'tasks', 'ar' => 'يعدّل أو يقفل مهمة', 'en' => 'Edit or close a task'],
        ['key' => 'tasks.delete',   'group' => 'tasks', 'ar' => 'يحذف مهمة', 'en' => 'Delete a task'],
        ['key' => 'pipeline.view',  'group' => 'pipeline', 'ar' => 'يشوف مسار البيع', 'en' => 'See the pipeline'],
        ['key' => 'pipeline.move',  'group' => 'pipeline', 'ar' => 'ينقل وحدة بين المراحل', 'en' => 'Move a unit between stages'],
        ['key' => 'units.manage',   'group' => 'units', 'ar' => 'يضيف ويعدّل الوحدات', 'en' => 'Add and edit units'],
        ['key' => 'users.view',     'group' => 'users', 'ar' => 'يشوف فريق العمل', 'en' => 'See the team'],
        ['key' => 'users.manage',   'group' => 'users', 'ar' => 'يدير المستخدمين والصلاحيات', 'en' => 'Manage users and permissions'],
        ['key' => 'dashboard.view', 'group' => 'dashboard', 'ar' => 'يشوف لوحة التحكم', 'en' => 'See the dashboard'],
        ['key' => 'notifications.view', 'group' => 'dashboard', 'ar' => 'يشوف إشعاراته', 'en' => 'See their notifications'],
        ['key' => 'insights.view',  'group' => 'dashboard', 'ar' => 'يشوف التحليل والأفكار', 'en' => 'See insights'],
    ];
}

/** What a role gets when the admin has not set anything for that user yet. */
function role_permissions(string $role): array
{
    $all = array_column(permission_catalogue(), 'key');
    if ($role === 'admin') {
        return $all;
    }
    if ($role === 'manager') {
        return array_values(array_diff($all, ['users.manage']));
    }
    // Deliberately the same set an agent could do before permissions existed,
    // so turning this on changes nothing until an admin takes something away.
    return [
        'leads.create', 'leads.edit', 'leads.export', 'leads.import', 'units.manage',
        'tasks.create', 'tasks.edit',
        'pipeline.view', 'pipeline.move', 'dashboard.view', 'notifications.view', 'insights.view',
    ];
}

/** The effective set for one user: role defaults unless the admin stored a set. */
function permissions_for(array $user): array
{
    static $cache = [];
    $id = (int) ($user['id'] ?? 0);
    if ($id > 0 && isset($cache[$id])) {
        return $cache[$id];
    }
    $stored = $user['permissions'] ?? null;
    if ($stored === null && $id > 0) {
        $row = q_one('SELECT permissions FROM crm_users WHERE id = ?', [$id]);
        $stored = $row['permissions'] ?? null;
    }
    $set = role_permissions((string) ($user['role'] ?? 'agent'));
    if (is_string($stored) && trim($stored) !== '') {
        $decoded = json_decode($stored, true);
        if (is_array($decoded)) {
            $set = array_values(array_intersect($decoded, array_column(permission_catalogue(), 'key')));
        }
    }
    if ($id > 0) {
        $cache[$id] = $set;
    }
    return $set;
}

function can(array $user, string $key): bool
{
    return in_array($key, permissions_for($user), true);
}

/** Stops the request with a 403 the app can show as it is. */
function require_can(array $user, string $key): void
{
    if (!can($user, $key)) {
        fail(403, 'forbidden', 'الصلاحية دي مش موجودة لحسابك، كلّم الأدمن');
    }
}

function stages(): array
{
    $rows = q_all('SELECT id, name, hint FROM crm_stages ORDER BY sort_order ASC');
    return array_map(static fn(array $r): array => [
        'id'   => $r['id'],
        'name' => $r['name'],
        'hint' => $r['hint'],
    ], $rows);
}

function deals(): array
{
    $rows = q_all(
        "SELECT d.id, d.title, d.stage_id, d.value, d.probability, d.expected_close, d.note,
                d.owner_name, d.stage_entered_at,
                u.compound, c.name AS contact_name,
                DATEDIFF(NOW(), d.stage_entered_at) AS days_in_stage
           FROM crm_deals d
           LEFT JOIN crm_units u ON u.id = d.unit_id
           LEFT JOIN crm_contacts c ON c.id = d.contact_id
          ORDER BY d.value DESC"
    );
    return array_map(static fn(array $r): array => [
        'id'             => $r['id'],
        'title'          => $r['title'],
        'company'        => (string) ($r['compound'] ?? ''),
        'contact_name'   => (string) ($r['contact_name'] ?? ''),
        'owner'          => (string) $r['owner_name'],
        'stage_id'       => $r['stage_id'],
        'value'          => (float) $r['value'],
        'probability'    => (int) $r['probability'],
        'days_in_stage'  => max(0, (int) $r['days_in_stage']),
        'expected_close' => $r['expected_close'],
        'note'           => (string) $r['note'],
    ], $rows);
}

function contacts(?array $user = null): array
{
    // A sales user gets their own leads; nobody else's.
    $scope = '';
    $params = [];
    if ($user !== null && !can($user, 'leads.view_all')) {
        $scope = 'WHERE c.owner_id = ?';
        $params[] = (int) $user['id'];
    }
    $rows = q_all(
        "SELECT c.id, c.name, c.role, c.company, c.phone, c.email, c.city, c.score, c.value, c.last_touch,
                c.source, c.budget_min, c.budget_max, c.area, c.next_follow_up, c.priority, c.owner_id,
                s.name AS stage_name
           FROM crm_contacts c
           LEFT JOIN crm_stages s ON s.id = c.stage_id
          " . $scope . "
          ORDER BY c.score DESC, c.name ASC",
        $params
    );
    $tags = [];
    $visible = [];
    foreach ($rows as $r) {
        $visible[(string) $r['id']] = true;
    }
    foreach (q_all('SELECT contact_id, tag FROM crm_contact_tags ORDER BY tag ASC') as $t) {
        if (!isset($visible[(string) $t['contact_id']])) {
            continue;
        }
        $tags[$t['contact_id']][] = $t['tag'];
    }
    return array_map(static function (array $r) use ($tags): array {
        return [
            'id'         => $r['id'],
            'name'       => $r['name'],
            'role'       => (string) $r['role'],
            'company'    => (string) $r['company'],
            'phone'      => (string) $r['phone'],
            'email'      => (string) $r['email'],
            'city'       => (string) $r['city'],
            'stage'      => (string) ($r['stage_name'] ?? ''),
            'score'      => (int) $r['score'],
            'value'      => (float) $r['value'],
            'last_touch' => iso($r['last_touch']),
            'tags'       => $tags[$r['id']] ?? [],
            'source'     => (string) ($r['source'] ?? ''),
            'budget_min' => (float) ($r['budget_min'] ?? 0),
            'budget_max' => (float) ($r['budget_max'] ?? 0),
            'area'       => (string) ($r['area'] ?? ''),
            'next_follow_up' => $r['next_follow_up'] === null ? null : (string) $r['next_follow_up'],
            'priority'   => (string) ($r['priority'] ?? 'normal'),
            'owner_id'   => $r['owner_id'] === null ? null : (int) $r['owner_id'],
        ];
    }, $rows);
}

function tasks(?array $user = null): array
{
    $scope = '';
    $params = [];
    if ($user !== null && !can($user, 'tasks.view_all')) {
        $scope = 'WHERE owner_id = ?';
        $params[] = (int) $user['id'];
    }
    $rows = q_all(
        'SELECT id, title, project, due_at, done, priority, owner_name, owner_id, contact_id
           FROM crm_tasks ' . $scope . ' ORDER BY done ASC, due_at ASC',
        $params
    );
    return array_map(static fn(array $r): array => [
        'id'       => $r['id'],
        'title'    => $r['title'],
        'project'  => (string) $r['project'],
        'due'      => iso($r['due_at']),
        'done'     => (bool) (int) $r['done'],
        'priority' => $r['priority'],
        'owner'    => (string) $r['owner_name'],
        'owner_id' => $r['owner_id'] === null ? null : (int) $r['owner_id'],
        'contact_id' => (string) ($r['contact_id'] ?? ''),
    ], $rows);
}

function activities(?array $user = null): array
{
    $scope = '';
    $params = [];
    if ($user !== null && !can($user, 'leads.view_all')) {
        // Only events on leads they own, plus company-wide ones with no lead.
        $scope = 'WHERE (contact_id IS NULL OR contact_id IN (SELECT id FROM crm_contacts WHERE owner_id = ?))';
        $params[] = (int) $user['id'];
    }
    $rows = q_all(
        'SELECT id, kind, title, detail, who, at_time, contact_id, deal_id
           FROM crm_activities ' . $scope . ' ORDER BY at_time DESC LIMIT 20',
        $params
    );
    return array_map(static fn(array $r): array => [
        'id'     => $r['id'],
        'kind'   => $r['kind'],
        'title'  => $r['title'],
        'detail' => (string) $r['detail'],
        'who'    => (string) $r['who'],
        'at'     => iso($r['at_time']),
        'contact_id' => (string) ($r['contact_id'] ?? ''),
        'deal_id'    => (string) ($r['deal_id'] ?? ''),
    ], $rows);
}

function revenue(): array
{
    $rows = q_all('SELECT label, actual, target FROM crm_revenue_points ORDER BY sort_order ASC');
    return array_map(static fn(array $r): array => [
        'label'  => $r['label'],
        'actual' => (float) $r['actual'],
        'target' => (float) $r['target'],
    ], $rows);
}

/** KPI sparklines: monthly revenue shape, scaled to each metric's own unit. */
function sparks(array $revenue): array
{
    $actual = array_map(static fn(array $r): float => (float) $r['actual'], $revenue);
    $last6 = array_slice($actual, -6);
    $max = $last6 === [] ? 1.0 : max($last6);
    if ($max <= 0) {
        $max = 1.0;
    }
    return array_map(static fn(float $v): float => round($v / $max, 4), $last6);
}

function kpis(): array
{
    $revenue = revenue();
    $spark = sparks($revenue);

    $openValue = (float) (q_one("SELECT COALESCE(SUM(value), 0) AS v FROM crm_deals WHERE stage_id <> 'w'")['v'] ?? 0);
    $openCount = (int) (q_one("SELECT COUNT(*) AS n FROM crm_deals WHERE stage_id <> 'w'")['n'] ?? 0);
    $wonCount  = (int) (q_one("SELECT COUNT(*) AS n FROM crm_deals WHERE stage_id = 'w'")['n'] ?? 0);
    $allCount  = (int) (q_one('SELECT COUNT(*) AS n FROM crm_deals')['n'] ?? 0);
    $openTasks = (int) (q_one('SELECT COUNT(*) AS n FROM crm_tasks WHERE done = 0')['n'] ?? 0);
    $wonValue  = (float) (q_one("SELECT COALESCE(SUM(value), 0) AS v FROM crm_deals WHERE stage_id = 'w'")['v'] ?? 0);

    $winRate = $allCount > 0 ? round($wonCount * 100 / $allCount, 1) : 0.0;
    $prevMonth = count($revenue) >= 2 ? (float) $revenue[count($revenue) - 2]['actual'] : 0.0;
    $thisMonth = count($revenue) >= 1 ? (float) $revenue[count($revenue) - 1]['actual'] : 0.0;
    $delta = $prevMonth > 0 ? round((($thisMonth - $prevMonth) / $prevMonth) * 100, 1) : 0.0;

    return [
        [
            'label'   => 'قيمة الوحدات',
            'value'   => $openValue,
            'format'  => 'money',
            'delta'   => $delta,
            'caption' => 'وحدات مفتوحة في المسار',
            'spark'   => $spark,
        ],
        [
            'label'   => 'وحدات مفتوحة',
            'value'   => (float) $openCount,
            'format'  => 'count',
            'delta'   => 0.0,
            'caption' => 'فرص بيع لسه مفتوحة',
            'spark'   => $spark,
        ],
        [
            'label'   => 'نسبة الإغلاق',
            'value'   => (float) $winRate,
            'format'  => 'percent',
            'delta'   => 0.0,
            'caption' => 'اتقفل ' . number_format($wonValue / 1000000, 1) . ' مليون',
            'spark'   => $spark,
        ],
        [
            'label'   => 'معاينات ومهام',
            'value'   => (float) $openTasks,
            'format'  => 'count',
            'delta'   => 0.0,
            'caption' => 'مهام لسه مفتوحة',
            'spark'   => $spark,
        ],
    ];
}

function snapshot(array $user): array
{
    $target = (float) (q_one("SELECT v FROM crm_settings WHERE k = 'target_value'")['v'] ?? 0);
    return [
        'kpis'         => kpis(),
        'revenue'      => revenue(),
        'stages'       => stages(),
        'deals'        => deals(),
        'contacts'     => contacts($user),
        'tasks'        => tasks($user),
        'activities'   => activities($user),
        'users'        => users($user),
        'timeline'     => contact_timelines($user),
        'target_value' => $target,
    ];
}

function move_deal(array $user, string $dealId): void
{
    require_can($user, 'pipeline.move');
    $body = body_json();
    $stageId = str_field($body, 'stage_id', 8);
    $stage = q_one('SELECT id, is_won FROM crm_stages WHERE id = ?', [$stageId]);
    if ($stage === null) {
        fail(422, 'unknown_stage', 'مرحلة غير معروفة');
    }
    $deal = q_one('SELECT id, stage_id FROM crm_deals WHERE id = ?', [$dealId]);
    if ($deal === null) {
        fail(404, 'not_found', 'الوحدة غير موجودة');
    }
    if ($deal['stage_id'] !== $stageId) {
        q('UPDATE crm_deals SET stage_id = ?, stage_entered_at = NOW(), closed_at = ? WHERE id = ?',
            [$stageId, ((int) $stage['is_won'] === 1) ? date('Y-m-d H:i:s') : null, $dealId]);
        q('INSERT INTO crm_deal_stage_history (deal_id, from_stage, to_stage, changed_by) VALUES (?, ?, ?, ?)',
            [$dealId, $deal['stage_id'], $stageId, (int) $user['id']]);
        audit((int) $user['id'], 'deal.stage', 'deal', $dealId);
    }
    json_out(200, ['ok' => true, 'stage_id' => $stageId]);
}

function toggle_task(array $user, string $taskId): void
{
    require_can($user, 'tasks.edit');
    $body = body_json();
    if (($body['deleted'] ?? false) === true) {
        $task = q_one('SELECT id FROM crm_tasks WHERE id = ?', [$taskId]);
        if ($task === null) {
            fail(404, 'not_found', 'المهمة مش موجودة');
        }
        q('DELETE FROM crm_tasks WHERE id = ?', [$taskId]);
        audit((int) $user['id'], 'task.delete', 'task', $taskId);
        json_out(200, ['ok' => true, 'deleted' => true]);
    }
    if (!array_key_exists('done', $body) || !is_bool($body['done'])) {
        fail(422, 'invalid_field', 'الحقل done لازم يكون true أو false');
    }
    $task = q_one('SELECT id FROM crm_tasks WHERE id = ?', [$taskId]);
    if ($task === null) {
        fail(404, 'not_found', 'المهمة غير موجودة');
    }
    q('UPDATE crm_tasks SET done = ? WHERE id = ?', [$body['done'] ? 1 : 0, $taskId]);
    audit((int) $user['id'], 'task.toggle', 'task', $taskId);
    json_out(200, ['ok' => true, 'done' => (bool) $body['done']]);
}

function log_note(array $user, string $contactId): void
{
    require_can($user, 'leads.edit');
    $body = body_json();
    $note = str_field($body, 'note', 1000);
    if ($note === '') {
        fail(422, 'invalid_field', 'الملاحظة فاضية');
    }
    $contact = q_one('SELECT id FROM crm_contacts WHERE id = ?', [$contactId]);
    if ($contact === null) {
        fail(404, 'not_found', 'العميل غير موجود');
    }
    q('INSERT INTO crm_notes (contact_id, author_id, body) VALUES (?, ?, ?)', [$contactId, (int) $user['id'], $note]);
    q('UPDATE crm_contacts SET last_touch = NOW() WHERE id = ?', [$contactId]);
    audit((int) $user['id'], 'contact.note', 'contact', $contactId);
    json_out(201, ['ok' => true, 'id' => (int) db()->lastInsertId()]);
}

// ------------------------------------------------------- contacts (write)
/** POST /v1/crm/contacts — a new lead from the app's "عميل جديد" flow. */
function add_contact(array $user): void
{
    require_can($user, 'leads.create');
    $body = body_json();
    $name = str_field($body, 'name', 120);
    if ($name === '') {
        fail(422, 'invalid_field', 'الاسم مطلوب');
    }
    $city = str_field($body, 'city', 80);
    $phone = str_field($body, 'phone', 32);
    $role = str_field($body, 'role', 80);
    $value = (float) ($body['value'] ?? 0);
    if ($value < 0) {
        fail(422, 'invalid_field', 'القيمة بالسالب مش مقبولة');
    }
    $stageId = isset($body['stage_id']) ? str_field($body, 'stage_id', 8) : 'q';
    if (q_one('SELECT id FROM crm_stages WHERE id = ?', [$stageId]) === null) {
        $stageId = 'q';
    }
    $ownerId = can($user, 'leads.view_all') ? null : (int) $user['id'];
    $id = 'c' . substr(bin2hex(random_bytes(6)), 0, 10);
    q('INSERT INTO crm_contacts (id, name, city, phone, role, stage_id, value, owner_id, last_touch)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, NOW())',
        [$id, $name, $city, $phone, $role, $stageId, $value, $ownerId]);
    log_activity('contact.create', 'أنشأ الليد', '', $id, null, (string) $user['name']);
    audit((int) $user['id'], 'contact.create', 'contact', $id);
    json_out(201, ['ok' => true, 'id' => $id]);
}

/** PATCH /v1/crm/contacts/{id} — move a lead's stage, edit it, or delete it. */
function update_contact(array $user, string $contactId): void
{
    require_can($user, 'leads.edit');
    $body = body_json();
    $contact = q_one('SELECT id, stage_id, owner_id FROM crm_contacts WHERE id = ?', [$contactId]);
    if ($contact === null) {
        fail(404, 'not_found', 'العميل مش موجود');
    }
    if (!can($user, 'leads.edit') && (int) ($contact['owner_id'] ?? 0) !== (int) $user['id']) {
        fail(403, 'forbidden', 'الليد ده مش بتاعك');
    }
    if (array_key_exists('owner_id', $body) && !can($user, 'leads.assign')) {
        fail(403, 'forbidden', 'إسناد الليدات للمدير');
    }
    if (($body['deleted'] ?? false) === true) {
        q('DELETE FROM crm_contacts WHERE id = ?', [$contactId]);
        audit((int) $user['id'], 'contact.delete', 'contact', $contactId);
        json_out(200, ['ok' => true, 'deleted' => true]);
    }
    // Column names below are fixed strings; values are always bound.
    $sets = [];
    $params = [];
    if (array_key_exists('stage_id', $body)) {
        $stageId = str_field($body, 'stage_id', 8);
        if (q_one('SELECT id FROM crm_stages WHERE id = ?', [$stageId]) === null) {
            fail(422, 'unknown_stage', 'مرحلة غير معروفة');
        }
        $sets[] = 'stage_id = ?';
        $params[] = $stageId;
    }
    if (array_key_exists('name', $body)) {
        $sets[] = 'name = ?';
        $params[] = str_field($body, 'name', 120);
    }
    if (array_key_exists('phone', $body)) {
        $sets[] = 'phone = ?';
        $params[] = str_field($body, 'phone', 32);
    }
    if (array_key_exists('city', $body)) {
        $sets[] = 'city = ?';
        $params[] = str_field($body, 'city', 80);
    }
    if (array_key_exists('source', $body)) {
        $sets[] = 'source = ?';
        $params[] = str_field($body, 'source', 40);
    }
    if (array_key_exists('area', $body)) {
        $sets[] = 'area = ?';
        $params[] = str_field($body, 'area', 80);
    }
    if (array_key_exists('priority', $body)) {
        $priority = str_field($body, 'priority', 16);
        if (!in_array($priority, ['low', 'normal', 'high', 'critical'], true)) {
            $priority = 'normal';
        }
        $sets[] = 'priority = ?';
        $params[] = $priority;
    }
    foreach (['budget_min' => 0.0, 'budget_max' => 0.0] as $col => $default) {
        if (array_key_exists($col, $body)) {
            $sets[] = $col . ' = ?';
            $params[] = (float) ($body[$col] ?? $default);
        }
    }
    if (array_key_exists('next_follow_up', $body)) {
        $raw = (string) ($body['next_follow_up'] ?? '');
        $ts = $raw === '' ? false : strtotime($raw);
        $sets[] = 'next_follow_up = ?';
        $params[] = $ts === false ? null : date('Y-m-d', $ts);
    }
    $newOwner = null;
    if (array_key_exists('owner_id', $body)) {
        $ownerId = (int) ($body['owner_id'] ?? 0);
        if ($ownerId > 0 && q_one('SELECT id FROM crm_users WHERE id = ?', [$ownerId]) === null) {
            fail(422, 'unknown_user', 'المستخدم مش موجود');
        }
        $sets[] = 'owner_id = ?';
        $params[] = $ownerId > 0 ? $ownerId : null;
        $newOwner = $ownerId;
    }
    if ($sets === []) {
        fail(422, 'invalid_field', 'مفيش حقل يتحدّث');
    }
    $sets[] = 'last_touch = NOW()';
    $params[] = $contactId;
    q('UPDATE crm_contacts SET ' . implode(', ', $sets) . ' WHERE id = ?', $params);
    $who = (string) $user['name'];
    if (array_key_exists('stage_id', $body)) {
        log_activity('contact.stage', 'نقل المرحلة', $stageId . '|' . (string) $contact['stage_id'], $contactId, null, $who);
    }
    if ($newOwner !== null) {
        $name = '';
        if ($newOwner > 0) {
            $owner = q_one('SELECT name FROM crm_users WHERE id = ?', [$newOwner]);
            $name = $owner === null ? '' : (string) $owner['name'];
            if ($newOwner !== (int) $user['id']) {
                notify($newOwner, 'contact.assigned', 'ليد جديد عليك', (string) q_one('SELECT name FROM crm_contacts WHERE id = ?', [$contactId])['name'], 'contact', $contactId);
            }
        }
        log_activity('contact.assign', 'أسند الليد', (string) $newOwner, $contactId, null, $who);
    }
    audit((int) $user['id'], 'contact.update', 'contact', $contactId);
    json_out(200, ['ok' => true, 'id' => $contactId]);
}

// ---------------------------------------------------------- deals (write)
/** POST /v1/crm/deals — a new card on the pipeline board. */
function add_deal(array $user): void
{
    require_can($user, 'units.manage');
    $body = body_json();
    $title = str_field($body, 'title', 160);
    if ($title === '') {
        fail(422, 'invalid_field', 'اسم الوحدة مطلوب');
    }
    $value = (float) ($body['value'] ?? 0);
    if ($value < 0) {
        fail(422, 'invalid_field', 'القيمة بالسالب مش مقبولة');
    }
    $stageId = isset($body['stage_id']) ? str_field($body, 'stage_id', 8) : 'q';
    if (q_one('SELECT id FROM crm_stages WHERE id = ?', [$stageId]) === null) {
        $stageId = 'q';
    }
    $owner = str_field($body, 'owner_name', 80);
    $note = str_field($body, 'compound', 255);
    $id = 'd' . substr(bin2hex(random_bytes(6)), 0, 10);
    q('INSERT INTO crm_deals (id, title, stage_id, owner_name, value, note, stage_entered_at) VALUES (?, ?, ?, ?, ?, ?, NOW())',
        [$id, $title, $stageId, $owner, $value, $note]);
    audit((int) $user['id'], 'deal.create', 'deal', $id);
    json_out(201, ['ok' => true, 'id' => $id]);
}

/** PATCH /v1/crm/deals/{id} — rename, reprice or delete a card. */
function update_deal(array $user, string $dealId): void
{
    require_can($user, 'units.manage');
    $body = body_json();
    $deal = q_one('SELECT id FROM crm_deals WHERE id = ?', [$dealId]);
    if ($deal === null) {
        fail(404, 'not_found', 'الوحدة مش موجودة');
    }
    if (($body['deleted'] ?? false) === true) {
        q('DELETE FROM crm_deals WHERE id = ?', [$dealId]);
        audit((int) $user['id'], 'deal.delete', 'deal', $dealId);
        json_out(200, ['ok' => true, 'deleted' => true]);
    }
    $sets = [];
    $params = [];
    if (array_key_exists('title', $body)) {
        $sets[] = 'title = ?';
        $params[] = str_field($body, 'title', 160);
    }
    if (array_key_exists('value', $body)) {
        $value = (float) ($body['value'] ?? 0);
        if ($value < 0) {
            fail(422, 'invalid_field', 'القيمة بالسالب مش مقبولة');
        }
        $sets[] = 'value = ?';
        $params[] = $value;
    }
    if ($sets === []) {
        fail(422, 'invalid_field', 'مفيش حقل يتحدّث');
    }
    $params[] = $dealId;
    q('UPDATE crm_deals SET ' . implode(', ', $sets) . ' WHERE id = ?', $params);
    audit((int) $user['id'], 'deal.update', 'deal', $dealId);
    json_out(200, ['ok' => true, 'id' => $dealId]);
}


// ------------------------------------------------------------- helpers (v3)
/** One bell row for one user. Never throws on its own. */
function notify(int $userId, string $kind, string $title, string $detail, string $entity, string $entityId): void
{
    $id = 'n' . substr(bin2hex(random_bytes(6)), 0, 10);
    q('INSERT INTO crm_notifications (id, user_id, kind, title, detail, entity, entity_id) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [$id, $userId, $kind, $title, $detail, $entity, $entityId]);
}

/** One row on a lead's history. */
function log_activity(string $kind, string $title, string $detail, ?string $contactId, ?string $dealId, string $who): void
{
    $id = 'a' . substr(bin2hex(random_bytes(6)), 0, 10);
    q('INSERT INTO crm_activities (id, kind, title, detail, contact_id, deal_id, who, at_time) VALUES (?, ?, ?, ?, ?, ?, ?, NOW())',
        [$id, $kind, $title, $detail, $contactId, $dealId, $who]);
}

function activity_row(array $r): array
{
    return [
        'id'         => $r['id'],
        'kind'       => (string) $r['kind'],
        'title'      => (string) $r['title'],
        'detail'     => (string) $r['detail'],
        'who'        => (string) $r['who'],
        'at'         => iso($r['at_time']),
        'contact_id' => (string) ($r['contact_id'] ?? ''),
    ];
}

/** Every lead's history in one go, so the sheet needs no extra round trip. */
function contact_timelines(?array $user = null): array
{
    $scope = '';
    $params = [];
    if ($user !== null && !can($user, 'leads.view_all')) {
        $scope = 'AND contact_id IN (SELECT id FROM crm_contacts WHERE owner_id = ?)';
        $params[] = (int) $user['id'];
    }
    $rows = q_all(
        "SELECT id, kind, title, detail, who, at_time, contact_id
           FROM crm_activities
          WHERE contact_id IS NOT NULL AND contact_id <> '' " . $scope . "
          ORDER BY at_time DESC
          LIMIT 500",
        $params
    );
    $map = [];
    foreach ($rows as $r) {
        $map[(string) $r['contact_id']][] = activity_row($r);
    }
    return $map;
}

function contact_timeline(array $user, string $contactId): void
{
    $contact = q_one('SELECT id, owner_id FROM crm_contacts WHERE id = ?', [$contactId]);
    if ($contact === null) {
        fail(404, 'not_found', 'العميل مش موجود');
    }
    if (!can($user, 'leads.view_all') && (int) ($contact['owner_id'] ?? 0) !== (int) $user['id']) {
        fail(403, 'forbidden', 'الليد ده مش بتاعك');
    }
    $rows = q_all(
        "SELECT id, kind, title, detail, who, at_time, contact_id
           FROM crm_activities WHERE contact_id = ? ORDER BY at_time DESC LIMIT 100",
        [$contactId]
    );
    json_out(200, ['timeline' => array_map('activity_row', $rows)]);
}

// ------------------------------------------------------------------- users
function users(?array $user = null): array
{
    $scope = '';
    $params = [];
    if ($user !== null && !can($user, 'users.view')) {
        // An agent sees their own profile only, not the whole team.
        $scope = 'WHERE id = ?';
        $params[] = (int) $user['id'];
    }
    $rows = q_all(
        'SELECT id, name, username, email, role, phone, active, created_at, last_login_at, permissions
           FROM crm_users ' . $scope . ' ORDER BY id ASC',
        $params
    );
    $leads = [];
    foreach (q_all('SELECT owner_id, COUNT(*) AS n FROM crm_contacts WHERE owner_id IS NOT NULL GROUP BY owner_id') as $r) {
        $leads[(int) $r['owner_id']] = (int) $r['n'];
    }
    return array_map(static fn(array $r): array => [
        'id'            => (int) $r['id'],
        'name'          => (string) $r['name'],
        'username'      => (string) ($r['username'] ?? ''),
        'email'         => (string) $r['email'],
        'role'          => (string) $r['role'],
        'phone'         => (string) ($r['phone'] ?? ''),
        'active'        => (bool) (int) $r['active'],
        'created_at'    => iso($r['created_at']),
        'last_login_at' => iso($r['last_login_at']),
        'leads'         => $leads[(int) $r['id']] ?? 0,
        'permissions'   => permissions_for([
            'id'          => (int) $r['id'],
            'role'        => (string) $r['role'],
            'permissions' => $r['permissions'],
        ]),
    ], $rows);
}

/** Admin only: a new team member. The PIN doubles as the first password. */
function add_user(array $user): void
{
    require_can($user, 'users.manage');
    if ((string) $user['role'] !== 'admin') {
        fail(403, 'forbidden', 'الإضافة للمدير بس');
    }
    $body = body_json();
    $name = str_field($body, 'name', 120);
    $email = strtolower(str_field($body, 'email', 190));
    $username = strtolower(str_field($body, 'username', 60));
    $phone = str_field($body, 'phone', 32);
    $pin = str_field($body, 'pin', 12);
    $role = body_role($body, 'agent');
    if ($name === '' || $email === '') {
        fail(422, 'invalid_field', 'الاسم والإيميل مطلوبين');
    }
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        fail(422, 'invalid_email', 'الإيميل غير صحيح');
    }
    if (strlen($pin) < 4) {
        fail(422, 'weak_pin', 'الرقم السري 4 أرقام على الأقل');
    }
    if (q_one('SELECT id FROM crm_users WHERE email = ?', [$email]) !== null) {
        fail(422, 'email_taken', 'الإيميل ده مستخدم قبل كده');
    }
    q('INSERT INTO crm_users (name, email, username, phone, role, password_hash, pin_hash) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [$name, $email, $username, $phone, $role, password_hash($pin, PASSWORD_DEFAULT), password_hash($pin, PASSWORD_DEFAULT)]);
    $id = (int) db()->lastInsertId();
    audit((int) $user['id'], 'user.create', 'user', (string) $id);
    json_out(201, ['ok' => true, 'id' => $id]);
}

/** Admin only: edit, deactivate, or reset the PIN. */
function update_user(array $user, int $id): void
{
    if (!can($user, 'users.manage')) {
        fail(403, 'forbidden', 'التعديل للمدير بس');
    }
    $target = q_one('SELECT id, role FROM crm_users WHERE id = ?', [$id]);
    if ($target === null) {
        fail(404, 'not_found', 'المستخدم مش موجود');
    }
    $body = body_json();
    $sets = [];
    $params = [];
    foreach (['name' => 120, 'username' => 60, 'phone' => 32] as $col => $max) {
        if (array_key_exists($col, $body)) {
            $sets[] = $col . ' = ?';
            $params[] = str_field($body, $col, $max);
        }
    }
    if (array_key_exists('email', $body)) {
        $email = strtolower(str_field($body, 'email', 190));
        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            fail(422, 'invalid_email', 'الإيميل غير صحيح');
        }
        $clash = q_one('SELECT id FROM crm_users WHERE email = ? AND id <> ?', [$email, $id]);
        if ($clash !== null) {
            fail(422, 'email_taken', 'الإيميل ده مستخدم قبل كده');
        }
        $sets[] = 'email = ?';
        $params[] = $email;
    }
    if (array_key_exists('role', $body)) {
        $role = body_role($body, 'agent');
        if ($id === (int) $user['id'] && $role !== 'admin') {
            fail(422, 'last_admin', 'مينفعش تشيل صلاحية نفسك');
        }
        // Never leave the company without an active admin.
        if ((string) ($target['role'] ?? '') === 'admin' && $role !== 'admin') {
            $others = q_one(
                "SELECT COUNT(*) AS n FROM crm_users WHERE role = 'admin' AND active = 1 AND id <> ?",
                [$id]
            );
            if ((int) ($others['n'] ?? 0) === 0) {
                fail(422, 'last_admin', 'لازم يفضل أدمن واحد على الأقل');
            }
        }
        $sets[] = 'role = ?';
        $params[] = $role;
    }
    if (array_key_exists('active', $body)) {
        $active = $body['active'] === true || $body['active'] === 1;
        if (!$active && $id === (int) $user['id']) {
            fail(422, 'self_deactivate', 'مينفعش توقف حسابك');
        }
        $sets[] = 'active = ?';
        $params[] = $active ? 1 : 0;
    }
    if (array_key_exists('permissions', $body)) {
        $known = array_column(permission_catalogue(), 'key');
        $wanted = $body['permissions'];
        if (!is_array($wanted)) {
            fail(422, 'invalid_permissions', 'الصلاحيات لازم تكون قائمة');
        }
        $clean = [];
        foreach ($wanted as $key) {
            $key = (string) $key;
            if (!in_array($key, $known, true)) {
                fail(422, 'unknown_permission', 'صلاحية غير معروفة: ' . $key);
            }
            $clean[] = $key;
        }
        $clean = array_values(array_unique($clean));
        if ($id === (int) $user['id'] && !in_array('users.manage', $clean, true)) {
            fail(422, 'self_lockout', 'مينفعش تشيل صلاحية إدارة المستخدمين من نفسك');
        }
        $sets[] = 'permissions = ?';
        $params[] = json_encode($clean, JSON_UNESCAPED_UNICODE);
    }
    if (array_key_exists('pin', $body)) {
        $pin = str_field($body, 'pin', 12);
        if (strlen($pin) < 4) {
            fail(422, 'weak_pin', 'الرقم السري 4 أرقام على الأقل');
        }
        // The PIN is also the first password, so both move together.
        $hash = password_hash($pin, PASSWORD_DEFAULT);
        $sets[] = 'pin_hash = ?';
        $params[] = $hash;
        $sets[] = 'password_hash = ?';
        $params[] = $hash;
    }
    if ($sets === []) {
        fail(422, 'invalid_field', 'مفيش حقل يتحدّث');
    }
    $params[] = $id;
    q('UPDATE crm_users SET ' . implode(', ', $sets) . ' WHERE id = ?', $params);
    audit((int) $user['id'], 'user.update', 'user', (string) $id);
    json_out(200, ['ok' => true, 'id' => $id]);
}

// ----------------------------------------------------------- notifications
function notifications(array $user): void
{
    $rows = q_all(
        'SELECT id, kind, title, detail, entity, entity_id, read_at, created_at
           FROM crm_notifications WHERE user_id = ? ORDER BY created_at DESC LIMIT 60',
        [(int) $user['id']]
    );
    json_out(200, ['notifications' => array_map(static fn(array $r): array => [
        'id'        => (string) $r['id'],
        'kind'      => (string) $r['kind'],
        'title'     => (string) $r['title'],
        'detail'    => (string) $r['detail'],
        'entity'    => (string) $r['entity'],
        'entity_id' => (string) $r['entity_id'],
        'read'      => $r['read_at'] !== null,
        'at'        => iso($r['created_at']),
    ], $rows)]);
}

function mark_notification(array $user, string $id): void
{
    $row = q_one('SELECT id FROM crm_notifications WHERE id = ? AND user_id = ?', [$id, (int) $user['id']]);
    if ($row === null) {
        fail(404, 'not_found', 'الإشعار مش موجود');
    }
    q('UPDATE crm_notifications SET read_at = NOW() WHERE id = ?', [$id]);
    json_out(200, ['ok' => true]);
}

// ------------------------------------------------------------------- tasks
/** POST /v1/crm/tasks — a task with an assignee, and a bell for them. */
function add_task(array $user): void
{
    require_can($user, 'tasks.create');
    $body = body_json();
    $title = str_field($body, 'title', 190);
    if ($title === '') {
        fail(422, 'invalid_field', 'عنوان المهمة مطلوب');
    }
    $raw = str_field($body, 'due_at', 25);
    $ts = $raw === '' ? time() : strtotime($raw);
    if ($ts === false) {
        fail(422, 'invalid_field', 'تاريخ غير صحيح');
    }
    $priority = str_field($body, 'priority', 16);
    if (!in_array($priority, ['low', 'normal', 'high', 'critical'], true)) {
        $priority = 'normal';
    }
    $ownerId = (int) ($body['owner_id'] ?? 0);
    if (!can($user, 'tasks.view_all') && $ownerId !== (int) $user['id']) {
        fail(403, 'forbidden', 'الإسناد للمدير');
    }
    $ownerName = '';
    if ($ownerId > 0) {
        $owner = q_one('SELECT id, name FROM crm_users WHERE id = ?', [$ownerId]);
        if ($owner === null) {
            fail(422, 'unknown_user', 'المستخدم مش موجود');
        }
        $ownerName = (string) $owner['name'];
    }
    $contactId = str_field($body, 'contact_id', 16);
    if ($contactId !== '' && q_one('SELECT id FROM crm_contacts WHERE id = ?', [$contactId]) === null) {
        fail(422, 'unknown_contact', 'العميل مش موجود');
    }
    $id = 't' . substr(bin2hex(random_bytes(6)), 0, 10);
    q('INSERT INTO crm_tasks (id, title, project, contact_id, due_at, done, priority, owner_name, owner_id)
       VALUES (?, ?, ?, ?, ?, 0, ?, ?, ?)',
        [$id, $title, '', $contactId === '' ? null : $contactId, date('Y-m-d H:i:s', $ts), $priority, $ownerName, $ownerId > 0 ? $ownerId : null]);
    if ($ownerId > 0 && $ownerId !== (int) $user['id']) {
        notify($ownerId, 'task.assigned', 'مهمة جديدة ليك', $title, 'task', $id);
    }
    if ($contactId !== '') {
        log_activity('task.create', 'أضاف مهمة', $title, $contactId, null, (string) $user['name']);
    }
    audit((int) $user['id'], 'task.create', 'task', $id);
    json_out(201, ['ok' => true, 'id' => $id]);
}
