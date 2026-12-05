# PRD Fixora Mobile — FastAPI
Version 2.0 (development MVP, 5 December 2026)

## Product
Fixora connects student damage reports, web administrator verification/assignment, technician progress photos and student tracking. One Android app for mahasiswa (`user`) and teknisi (`teknisi`); admin/super_admin remains on the existing Laravel/Filament web. The application uses one MariaDB database and the same photo storage. The mobile codebase (Windows Android Studio) includes FastAPI; the web codebase stays in WSL Ubuntu/VS Code.

## Functional requirements
| ID | Requirement | Acceptance |
|---|---|---|
| FR-P-01 | Student dashboard | Real account name, latest reports, active count; no dummy progress photos |
| FR-P-02..06 | Create report | JWT account owns report; phone 5–15 digits; building-room relationship; category, title, description, priority; photo JPG/PNG/WebP <=5 MB; unique server code |
| FR-P-07..09 | History/detail | Search and filter own reports only; chronological progress; admin rejection/closure note |
| FR-P-10 | Contacts | Configured WhatsApp/email contacts, fallback when absent |
| FR-P-11..12 | Register/login/logout | Unique email/NIM; minimum 8 character password; JWT revocable; student role server-set |
| FR-P-13..16 | Google | Verify Google ID token server-side; student-only; profile completion; link existing account only when authenticated and email matches |
| FR-P-17 | Forgot password | SMTP reset code, expires after 15 minutes, one use, revoke sessions |
| FR-P-18 | Profile | Real name/email and NIM; optional faculty/program/phone; no fake photo |
| FR-A-01..10 | Admin web | Retain existing web; list, filter, verify/reject, assign, monitor, close, master data. Verify existing resource restrictions before production |
| FR-T-01..06 | Technician | Internal existing account; own latest assignments only; start/update/finish with note and photo; completed task immutable through API |
| FR-D-01..05 | Shared data | Existing master data, no dummy inserts; storage linked; role and owner checks; one schema |

## Business states
`diajukan` -> `diverifikasi` -> `ditugaskan` -> `diproses` -> `selesai`. `ditolak` is rejection. Existing Laravel accepts assignment before verification; fix its action before requiring strict state transition across both systems. Technician progress enum: `mulai_dikerjakan`, `sedang_dikerjakan`, `selesai`. Use legacy `catatan_admin` for rejection/closing; no new status. Closing time separate from completion is not implemented in this release.

## Architecture and compatibility
- Flutter: Provider, ChangeNotifier, Navigator, http, repository, secure storage. Android only.
- FastAPI + SQLAlchemy (reflection of existing tables, Core queries and Session transactions), JWT HS256, Argon2 new accounts, legacy bcrypt verification, Alembic additive migrations. SQLAlchemy ORM mappings can be added later if specifically required by lecturer.
- Laravel/Filament retains session and existing Eloquent models. Existing admin, technician and student `users` IDs and Spatie relationships preserved. Both role column and role membership must agree; mismatches denied. No migration to `admins` in this delivery.
- MariaDB existing port 13306; runtime dedicated account, no second DB. `users.nim`, `google_id`, `fakultas`, `program_studi` and two mobile-only session/reset tables are additive. Legacy domain schema remains Laravel baseline; future shared changes coordinate one migration owner. No destructive migration.
- Photos: shared Laravel public disk for legacy compatibility, API endpoints protected by JWT and owner. Public web `/storage` must be hardened separately before production. No dummy photos.
- Google OAuth and SMTP require official configuration; no credentials bundled. Password reset uses email code rather than link in original mockup. NIM not verified by SIAKAD. Announcement management and push notifications outside this delivery; dashboard shows empty notice state.
- APK runs Flutter only; FastAPI server runs Windows or Docker separately. HTTPS production; loopback debug HTTP only.

## API contract
Base `/api/v1`. Public: POST `/auth/register`, `/auth/login`, `/auth/google`, `/auth/forgot`, `/auth/reset`. Private: GET `/auth/me`, POST `/auth/logout`, PUT `/auth/profile`, POST `/auth/google/link`. Student: GET `/locations/buildings`, `/locations/rooms?gedung_id=...`, `/categories`, `/student/dashboard`, GET/POST `/student/reports`, GET `/student/reports/{id}`. Technician: GET `/technician/dashboard`, `/technician/assignments`, `/technician/assignments/{id}`, POST `/technician/assignments/{id}/progress`, `/complete`. Media GET `.../photo` and `.../progress/{pid}/photo` require owner token. Upload multipart field `foto`, other report fields as documented in OpenAPI. Pagination offset/limit max 100. Errors 401/403/404/409/422/429. Health `/health` process liveness only.

## Nonfunctional and acceptance
Protect credentials, no root runtime, no public DB; validation, revocation, authenticated photo endpoint, pagination, atomic DB update for progress. Test Flutter -> report -> same DB -> Filament assignment -> technician progress -> Filament close -> student view. Backend isolated tests are not evidence of integration with MariaDB/Filament. Target demo with Android emulator; production security and backup/restore drill must be verified in actual environment. UI is an adaptation of nine original mockups, not pixel-identical.
