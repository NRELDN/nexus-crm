# نيكسوس CRM (demo)

Arabic-first CRM client in Flutter. Glass design system, spring motion, RTL throughout.

```bash
flutter pub get
flutter run -d chrome              # dev
```

Deep links: `?tab=dashboard`, `?tab=pipeline`, `?tab=contacts`, `?tab=tasks`.

Data comes from `MockCrmRepository`. See `docs/ARCHITECTURE.md` for the PHP API contract,
auth model and where each layer sits.
