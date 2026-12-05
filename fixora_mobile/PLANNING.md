# PLANNING — Fixora implementation

| Stage | Action | Completion |
|---|---|---|
| P0 | Backup Windows project, web database and uploads | Backup verified and restore rehearsed on separate test environment |
| P1 | Install generated source, dependencies, run static checks | Flutter analyze/test, Python pytest pass locally |
| P2 | Configure existing MariaDB and shared Laravel storage | Check command validates schema and write probe |
| P3 | Alembic additive migration | Only after verified DB backup, inspect actual schema; migration account DDL temporarily |
| P4 | Start FastAPI; register test student, login real technician | JWT and role isolated; no dummy rows automatically |
| P5 | Run Flutter on Android emulator | Screens and form validations working |
| P6 | End-to-end | Create report, admin sees it, assign, update/finish, close, student photo; test unauthorized access |
| P7 | Google and email | OAuth Web ID/Android SHA-1, SMTP sender configured and tested |
| P8 | Admin constraints | Verify assign only after verification, prevent repeated closure, ensure one login per technician, protect public media |
| P9 | Production | Docker/Nginx template adapted to actual network/storage/TLS; DB port restricted, least privileges, isolated backup restore, tests and release APK |

## Checkpoints
- [ ] User code backup saved outside project; do not commit backups/secrets.
- [ ] Web baseline works and backup verified.
- [ ] Windows Flutter SDK unchanged; dependency override for path_provider_foundation tested locally.
- [ ] Python pytest: 3 isolated tests included (auth/admin/logout; ownership/location/photo; technician workflow). Run on local Windows too.
- [ ] Flutter widget tests pass on Windows; no device test performed in generation environment.
- [ ] Alembic upgrade against copy of DB then existing dev DB. No `migrate:fresh`, no `create_all` on actual data.
- [ ] Actual Filament feature test with separate test DB and E2E demo.
- [ ] Actual Google, SMTP, photo permissions, file paths and network tested.
- [ ] No mock data or hardcoded production credentials.

## Migration policy
Retain Laravel historical migrations. Alembic checks current schema and adds mobile extensions, version table `fixora_mobile_alembic_version`. Do not rerun Laravel migrations for the same new columns or autogenerate an entire legacy schema. The module uses Alembic as domain owner and separate admins; migration to fully match that pattern is deferred for safety. Confirm adaptation with lecturer; do not move existing admin FK or Spatie pivots without a separate plan.
