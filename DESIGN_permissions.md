# Permissions the admin assigns per user — design (slice B)

Status: in progress. Done so far (additive, nothing calls them yet, so the live
behaviour is unchanged):
- lib/schema.php: CRM_SCHEMA_VERSION 5, adds crm_users.permissions.
- lib/repo.php: permission_catalogue(), role_permissions(), permissions_for(),
  can(), require_can().
- Syntax-checked with /tmp/h/phplint.js (npm php-parser). There is no PHP
  runtime in this box, so this is a parse check, not a behaviour check.

Next: swap is_privileged() for can() in the scoped reads, gate the mutating
endpoints, expose permissions in /v1/auth/me and the users list, add
GET /v1/crm/permissions, accept a permissions array in PATCH users. Written at the end of the slice-A run so the
next run starts from a decision instead of a blank page.

## What Nour asked for
The admin decides, per user, what that user can see and what they can do. Not
three fixed roles: a per-user set of permissions the admin can change at any
time from the team screen.

## Model
One row per user, one JSON array of permission keys.

    crm_users.permissions TEXT NULL   -- JSON array, NULL means "role default"

Keys (stable strings, never shown to a user):

    leads.view_all      leads.create     leads.edit       leads.delete
    leads.assign        leads.export     leads.import
    tasks.view_all      tasks.create     tasks.edit       tasks.delete
    pipeline.view       pipeline.move
    units.manage
    users.view          users.manage
    dashboard.view      notifications.view   insights.view

Role defaults, used when permissions is NULL (this keeps every existing row and
every existing app build working unchanged):

    admin    all keys
    manager  all except users.manage
    agent    leads.create, leads.edit (own), tasks.create, tasks.edit (own),
             pipeline.view, pipeline.move, dashboard.view, notifications.view,
             insights.view

`leads.view_all` and `tasks.view_all` replace the current `is_privileged()`
check, which is what every scoped query already funnels through.

## Backend (additive, one deploy)
1. schema.php: version 6, `ALTER TABLE crm_users ADD COLUMN permissions TEXT NULL`
   guarded by an information_schema check.
2. repo.php: `permissions_for(array $user): array` merges role defaults with the
   stored array and caches it per request; `can(array $user, string $key): bool`;
   `require_can(array $user, string $key)` fails 403 with an Arabic message.
3. Replace `is_privileged($user)` with `can($user, 'leads.view_all')` (contacts,
   activities, contact timelines) and `can($user, 'tasks.view_all')` (tasks).
4. Gate each mutating endpoint: add_contact/add_deal (leads.create), update_*
   (leads.edit), delete paths (leads.delete), owner_id changes (leads.assign),
   move_deal (pipeline.move), add_task/toggle_task (tasks.create/tasks.edit),
   users endpoints (users.manage), export (leads.export).
5. public_user() and /v1/auth/me return `permissions: [...]` and
   `permission_catalogue_version`.
6. New GET /v1/crm/permissions -> the catalogue: [{key, ar, en, group}] so the app
   renders the admin matrix from the server, not from a hardcoded list.
7. PATCH /v1/crm/users/{id} accepts `permissions: [..]` (admin only, validated
   against the catalogue, unknown key -> 422 unknown_permission). Keep the
   last-active-admin guard, and refuse to remove users.manage from the last user
   who has it.

## App
1. AppUser gains `Set<String> permissions`; parsed from /auth/me and the users
   list; the local (device) store computes the same set from role defaults.
2. `Permissions.of(context)` helper: `can('leads.export')`.
3. Gate the UI: tabs (dashboard/pipeline/contacts/tasks) by the view keys,
   buttons by their action key, export/import by leads.export/leads.import,
   users screen by users.manage, assignment pickers by leads.assign.
4. Users screen: a permissions sheet per user - grouped switches, "كل الصلاحيات"
   toggle, save -> PATCH. Admin only.
5. A denied action never disappears silently where the user needs to understand
   it: a short Arabic line ("مش من صلاحياتك - كلّم الأدمن") on the disabled row.

## Tests before handover
- API: agent with leads.view_all removed still gets 1 contact; with it added gets
  15; users.manage removed -> 403 on the users list; unknown key -> 422.
- App at 390x844: sign in as salma with a restricted set and photograph the tab
  bar, a lead card with the call button disabled, and the admin matrix.
