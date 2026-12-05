# Fixora Mobile — Windows / Android Studio

Generated MVP installer; not a proven production release. It replaces `lib/`, `test/`, `pubspec.yaml`, and `backend/` with a coordinated implementation after a source backup; preserves `android` project identity, SDK path, existing assets, and web source. Existing custom Flutter edits and tests are saved in backup, not merged automatically. Keep the backup. The original `maintenance.zip` is the schema source; module 10–14 informs FastAPI/JWT/Alembic, uploads and testing; mockup is visual reference. Do not upload MariaDB dumps or .env to GitHub.

## Steps from PowerShell in Android Studio

1. Stop Flutter and any running FastAPI. Ensure Flutter project exists at `C:\Users\LENOVO LOQ\pemmob\fixora_mobile`. Python 3.11 or 3.12 installed on Windows (check `py -3 --version`); Flutter SDK unchanged. Start existing web via its normal Docker Compose in WSL. Backup web DB and photos **before migration**.
2. `Set-ExecutionPolicy -Scope Process Bypass`
3. `& "$env:USERPROFILE\Downloads\Fixora_Full_Setup.ps1" -Action Install`
   - Prompts before replacing source. Saves backup alongside project; no DB migration, no web edit. Installs dependencies and runs Python tests, Dart format, Flutter analyze/test. A dependency override pins path_provider_foundation 2.5.1 to avoid the earlier objective_c hook on Android development. If dependencies fail, do not change SDK; examine error. `-SkipChecks` skips installation and checks (source-only); use `-Action Dependencies` later. It does not bypass migration confirmation.
4. `& "$env:USERPROFILE\Downloads\Fixora_Full_Setup.ps1" -Action Configure`
   - MariaDB host 127.0.0.1, port 13306 from archive; use actual DB_NAME (check Laravel .env), dedicated account, password. Supply Windows-accessible exact existing Laravel `src/storage/app/public` path. In WSL web root run `pwd` and `explorer.exe ./src/storage/app/public` to locate it, e.g. `\\wsl.localhost\Ubuntu\home\<your-user>\maintenance\src\storage\app\public`. Do not use a new directory. If WSL path cannot be accessed/written, stop and resolve permissions; no chmod 777. Verify Docker web uses that directory. Google/SMTP blank allowed.
5. `& "$env:USERPROFILE\Downloads\Fixora_Full_Setup.ps1" -Action Check`
   - Validates DB schema and writes/removes one small probe in shared storage. No domain data writes. If port 13306 blocked, inspect Docker port in actual web compose. Avoid opening DB to LAN/public. Existing Compose publishes 13306 on all interfaces; for local dev change to `127.0.0.1:13306:3306` and restart only with user approval.
6. After verifying DB backup and photo backup, use `-Action Migrate -DatabaseBackup "C:\path\to\verified-maintenance.sql"`. Migrate validates baseline then adds columns/tables. MariaDB DDL not atomic; recover using verified backup in case of unexpected schema issue. No DB reset. DDL privilege required temporarily for migration. Runtime account should not have DDL. `DatabaseBackup` is checked for non-empty file; user must verify actual dump completeness.
7. In Terminal 1: `& "$env:USERPROFILE\Downloads\Fixora_Full_Setup.ps1" -Action StartApi` (foreground, leave running). `http://127.0.0.1:8000/docs` in browser; process health at `/health`. StartApi requires migration done, tests DB schema and shared directory. API binds 127.0.0.1 for development; Android emulator accesses 10.0.2.2.
8. In Terminal 2: `& "$env:USERPROFILE\Downloads\Fixora_Full_Setup.ps1" -Action RunApp` (default emulator-5554). Register a new test student in UI, choose actual existing master data, submit a photo. In admin web reload report list, verify/assign existing active technician, login as technician in mobile, submit progress and finish; inspect web photos and close; log in as student and refresh dashboard. No dummy credentials are inserted. Use existing technician account credentials, not admin password.
9. If testing real phone, use a secure reachable HTTPS development URL (or adb reverse and appropriate local dev settings). Release uses `-Action BuildApk -ApiUrl 'https://your-server/api/v1'`. Production API URL must be HTTPS; no server shipped inside APK. Do not expose unauthenticated MariaDB.

## Database and backup (WSL / Docker, existing web)
Check `docker compose ps` in web root and actual container names. Example in WSL shell (substitute service/database/user):

```sh
mkdir -p ~/fixora-backups
# Prompt for the existing root password inside the container; no password in command history.
# Replace maintenance with the actual DB name. Do not continue if mariadb-dump exits nonzero.
docker compose exec db sh -c 'umask 077; mariadb-dump --single-transaction --routines --triggers --events -uroot -p maintenance > /tmp/fixora-backup.sql'
docker compose cp db:/tmp/fixora-backup.sql ~/fixora-backups/maintenance.sql
docker compose exec db rm /tmp/fixora-backup.sql
tar -C src/storage/app -czf ~/fixora-backups/storage-public.tar.gz public
```
Check dump size, tail/footer, restore on a *separate* test DB. Do not restore over live data blindly. Copy verified SQL to Windows or use a WSL UNC path. The example is not run by installer. Keep backups private.

### Dedicated DB account

From the WSL web folder, open the database console using `docker compose exec db mariadb -uroot -p` and enter the existing password when prompted. Verify the database name with `SHOW DATABASES;`. The commands below are an example for a DBA on the **development** database; replace `maintenance` and both password placeholders with actual values. Restrict the published port to localhost first. Never use these example passwords literally or expose the DB to the internet.

```sql
CREATE USER 'fixora_migration'@'%' IDENTIFIED BY '<strong-unique-migration-password>';
GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, ALTER, INDEX ON maintenance.* TO 'fixora_migration'@'%';
```
Use this temporary migration account in Configure for Check/Migrate. After successful migration, create a different runtime user (DDL not granted):

```sql
CREATE USER 'fixora_mobile'@'%' IDENTIFIED BY '<strong-unique-runtime-password>';
GRANT SELECT ON maintenance.* TO 'fixora_mobile'@'%';
GRANT INSERT, UPDATE ON maintenance.users TO 'fixora_mobile'@'%';
GRANT INSERT ON maintenance.model_has_roles TO 'fixora_mobile'@'%';
GRANT INSERT, UPDATE ON maintenance.permintaan_maintenances TO 'fixora_mobile'@'%';
GRANT INSERT ON maintenance.progres_perbaikans TO 'fixora_mobile'@'%';
GRANT INSERT, DELETE ON maintenance.fixora_mobile_sessions TO 'fixora_mobile'@'%';
GRANT INSERT, DELETE ON maintenance.fixora_mobile_resets TO 'fixora_mobile'@'%';
```
Run Configure again with runtime account/password, then Check and StartApi. Retain temporary migration credentials only in protected DBA storage or revoke/drop them when no longer needed. Do not automatically run these commands on production. If accounts already exist, review privileges and do not overwrite them blindly. `fixora_migration` is needed again for future Alembic upgrades. Existing role seed and building/room/category master data must be present. No `migrate:fresh`, `drop_all`, `db:wipe`, or demo seeder on existing database.

## Google and email
Google Cloud Console: register Android OAuth client matching package ID and signing SHA-1 (`cd android; .\gradlew signingReport`), configure consent/test users, Web OAuth Client ID as server audience. Enter Web Client ID at Configure. `RunApp` reads it from backend/.env and passes Dart define. No OAuth secret goes to APK. Google ID token verified by backend; same-email collision requires login password and Profile -> Hubungkan akun Google. Google first login requires complete profile (NIM). SMTP STARTTLS 587, sender and credentials in backend/.env; forgot password sends one-use code valid 15 minutes. If unconfigured, UI receives explicit 503, no fake success. Contact phone/email are optional `-ContactPhone` (international digits) and `-ContactEmail` params for RunApp/BuildApk. Never invent campus contacts.

## Web compatibility
See `WEB_INTEGRATION.md`. Existing web still reads public file paths `foto-kerusakan/...`, `foto-progres/...`. FastAPI authenticates all mobile media reads; legacy Laravel public storage is not private until web is hardened. Existing web allows some invalid transitions/reassignment: do not claim strict enforcement across both services until patched/tested. One technician profile per login is recommended. Verify Spatie pivot `App\\Models\\User` and role field match (no silent privilege fallback).

## Testing and deployment
`-Action Verify` runs Flutter analyze/test and isolated pytest. `-Action BuildApk` requires HTTPS. Local Python tests emulate admin writes in SQLite; no actual MariaDB, WSL, Flutter SDK, Google, SMTP or Filament execution in generation environment. `docker-compose.mobile.yml` and `.prod.yml` are optional templates referencing existing network/storage; not automatically applied. Configure `FIXORA_WEB_NETWORK`, `FIXORA_DB_SERVICE`, `FIXORA_STORAGE_HOST`, `FIXORA_TLS_DIR`, verify user permissions for UID 10001 and certificates; production API docs disabled. Docker Desktop may not accept WSL UNC bind mount: use engine-visible source and verify both services share the identical files. Nginx template listens at loopback 8443; public TLS ingress/domain and firewall must be configured independently. Full combined stack/CI/Filament feature test and backup restore drill are not verified. Follow course rubric separately.

## Restore mobile source
Stop servers, close Android Studio. In sibling backup printed by Install, copy backed-up `lib`, `test`, `backend`, `android`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml` and original `.gitignore` back as needed. Prefer rename failed project and restore backed-up source into clean project directory; caches `.dart_tool`, `build`, `.gradle`, `.venv` excluded; rebuild. No automatic DB rollback. .env must stay private. Installer never modifies WSL web code or database unless Migrate expressly invoked.
