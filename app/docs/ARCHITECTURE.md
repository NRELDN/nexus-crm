# نيكسوس CRM — architecture note

Status: this slice is the **demo client**. It runs on in-memory data shaped exactly
like the API payloads. The PHP API, the auth server and the database are the next
slice; nothing in the UI has to change when they land.

## Layers

```
lib/
  main.dart              entry point, deep links (?tab=pipeline)
  app.dart               MaterialApp, RTL, theme, store wiring, loading/error states
  core/
    theme/               colours, type ramp, spacing, ThemeData — no widget sets its own hex
    formatting/ar.dart   Arabic dates, money, compact numbers, relative time
    state/crm_store.dart screen state (ChangeNotifier) + CrmScope (InheritedNotifier)
  data/
    models/              pure Dart, no Flutter imports, 1:1 with API JSON
    repositories/        CrmRepository interface + Mock + Remote implementations
    api/                 ApiClient (auth header, timeout, 401 refresh, error mapping), Endpoints
  design/widgets/        the design system: GlassSurface, SpringSwitch, AnimatedCounter,
                         StableNavBar/Rail, Tilt3D, page transitions, charts, primitives
  features/
    shell/               brand bar, navigation, tab switching
    dashboard/  pipeline/  contacts/  tasks/
```

Rules the code holds to:

- Widgets never call HTTP. They call `CrmStore`, which calls `CrmRepository`.
- Only `data/api` knows a URL. Only `core/theme` knows a colour.
- Models carry no Flutter types, so they can be generated from the PHP schema later.

## Where the PHP API fits

`RemoteCrmRepository` already speaks the intended contract:

| Call | Method + path | Returns |
| --- | --- | --- |
| load dashboard | `GET /api/v1/crm/snapshot` | kpis, revenue, stages, deals, contacts, tasks |
| move a deal | `PATCH /api/v1/crm/deals/{id}/stage` | 204 |
| toggle a task | `PATCH /api/v1/crm/tasks/{id}` | 204 |
| log a note | `POST /api/v1/crm/contacts/{id}/notes` | 201 |

`GET /snapshot` exists so the first screen is one round trip on a phone network.
Everything else is per-resource. Swap the line in `app.dart`:

```dart
CrmRepository buildRepository() => MockCrmRepository();          // demo
CrmRepository buildRepository() => RemoteCrmRepository(api);      // live
```

## Auth and security (the PHP side)

- Login: `POST /auth/login` returns a short-lived access token (15 min) plus a
  refresh token. Web: refresh token in an **HttpOnly, Secure, SameSite=Strict**
  cookie; mobile: platform keystore behind `TokenStore`.
- Every request carries `Authorization: Bearer <access>`; `ApiClient` retries once
  on 401 after a silent refresh, then clears the session and sends the user to login.
- Server side: prepared statements only (PDO with emulation off), CSRF token on the
  cookie-authenticated routes, rate limiting on auth and write endpoints, Argon2id
  password hashes, per-tenant row scoping in every query, audit log on writes.
- Transport: HTTPS only, HSTS, no secrets in the client bundle. The client stores
  no PII beyond the in-memory snapshot.

## Motion

The five behaviours from the reference clips live in `design/widgets`:

1. `GlassSurface` — frosted blur, translucent gradient, hairline border, lit top edge.
2. `SpringSwitch` — a real `SpringSimulation` (mass 1, stiffness 460, damping 24), so the
   thumb overshoots and settles; mirrors in RTL.
3. `AnimatedCounter` — count-up on first paint, re-animates from the current value.
4. `StableNavBar` / `StableNavRail` — items never move, only the highlight slides.
5. `Tilt3D` — pointer-driven tilt clamped to ~4°, springing back on exit.
   Plus `StaggeredEntrance` and `TabSwitcher` for page and tab transitions.

Motion budget: entrances under 650ms, hover under 200ms, nothing animates on scroll.

## Known gaps in this slice

- Data is in-memory (`MockCrmRepository`); nothing persists across a reload.
- Search fields are presentational; filtering needs the API.
- No login screen yet; the app opens straight into the shell.
- Pipeline drag-and-drop updates local state only.
