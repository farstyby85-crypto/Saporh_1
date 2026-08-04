# Security / Store Re-Audit — Saboora (post round-2 fixes)

**Date:** 2026-08-04  
**Branch / tip:** `cursor/audit-fixes-round2-828d` @ `6f42649`  
**Repo visibility:** PRIVATE (`farstyby85-crypto/Saporh_1`)  
**Scope:** (1) Hardcoded secrets · (2) Network/TLS · (3) API protection (JWT / RLS / ownership)

## Verdict

| Area | Status |
|------|--------|
| 1. Hardcoded secrets (current tree) | **Ready** for HEAD — **Needs-fix** for git history |
| 2. Network / TLS | **Ready** (pinning optional) |
| 3. API protection (SQL + client) | **Ready** in code — **Needs-fix** ops: confirm `setup_all.sql` / `003` applied in Supabase |

No open **Critical** issues in the current tracked working tree. Highest residual risk is **signing material still recoverable from git history** (mitigated while the repo stays private).

---

## 1) Hardcoded secrets

### Findings

| ID | Severity | Status | Finding | Paths |
|----|----------|--------|---------|-------|
| S1 | **High** | **Needs-fix** | Android release keystore + passwords were committed in `b0d541a` and removed in `6f42649`, but **blobs remain in git history** (`CREDENTIALS.txt`, `key.properties`, `.keystore`, `.p12`, `.cer`). Anyone with clone/history access can recover them. Passwords are weak (`sabora-release-store` / `sabora-release-key`). | History: `android/signing/sabora-release.keystore`, `…p12`, `…cer`, `key.properties`, `CREDENTIALS.txt` |
| S2 | **Info** | **Ready** | Supabase **publishable / anon** key embedded by design. Prefix `sb_publishable_…` (not JWT, not `service_role`). Client-visible; protection is RLS. | `lib/sync/supabase_config.dart`, `.env.example`, `.env.local.example` |
| S3 | **Info** | **Ready** | No `service_role` / `sb_secret` / legacy service JWT in app code, env examples, or SQL. Mentions are warnings only. | `README.md`, `.env*.example`, `docs/*` |
| S4 | **Info** | **Ready** | `android/signing/` at HEAD tracks only templates/docs. | `android/signing/README.md`, `android/signing/key.properties.example` |
| S5 | **Low** | **Ready** (local) | Workspace still has **gitignored** local signing files for builds (`android/key.properties`, `android/app/sabora-release.keystore`). Not in HEAD. Weak passwords → rotate for production if this key ships to Play. | `android/key.properties` (ignored), `android/app/sabora-release.keystore` (ignored), backup under `/opt/cursor/artifacts/android-signing-backup/` |
| S6 | **Info** | **Ready** | `.gitignore` / `android/.gitignore` ignore keystores, `key.properties`, `.env*`, p12/pem. Examples use placeholders. | `.gitignore`, `android/.gitignore`, `android/signing/key.properties.example` |
| S7 | **Info** | **Ready** | iOS signing folder has no secrets tracked (README + `team.env.example` only). | `ios/signing/` |

### Distinguishing public-by-design vs real leaks

| Item | Classification |
|------|----------------|
| `SUPABASE_URL` + `sb_publishable_…` anon key | **Public-by-design** (shipped in client) |
| `service_role` / DB password / JWT secret | **Not present** in current tree |
| Android keystore + store/key passwords in git history | **Real secret exposure** (history) |
| Telegraph / Snapchat username / legal URLs | Public config, not secrets |

### Remediation for S1 (ops)

1. Keep repo **private**, or history-purge (`git filter-repo` / BFG) then force-push.  
2. If this keystore was ever used for a Play upload → treat as compromised for upload-key purposes; use Play App Signing and rotate upload key if Google allows.  
3. If never uploaded → generate a **new** keystore with strong passwords; do not re-commit.

---

## 2) Network / TLS

### Findings

| ID | Severity | Status | Finding | Paths |
|----|----------|--------|---------|-------|
| N1 | **Info** | **Ready** | Android cleartext disabled globally. | `android/app/src/main/res/xml/network_security_config.xml` (`cleartextTrafficPermitted="false"`), wired in `android/app/src/main/AndroidManifest.xml` |
| N2 | **Info** | **Ready** | App network targets are HTTPS only (`supabase.co`, Telegraph, jsDelivr, Snapchat web). No `http://` API calls in `lib/`. | `lib/sync/supabase_config.dart`, `lib/config/contact_config.dart` |
| N3 | **Info** | **Ready** | iOS ATS: no `NSAllowsArbitraryLoads` / `NSExceptionDomains`. Default ATS applies. `LSApplicationQueriesSchemes` includes `http` only for can-open queries, not cleartext app traffic. | `ios/Runner/Info.plist` |
| N4 | **Info** | **Ready** | No `HttpOverrides`, `badCertificateCallback`, or custom trust-all `HttpClient` in Dart. | `lib/**/*.dart` (absent) |
| N5 | **Low** | **Ready** (optional) | No certificate pinning for `*.supabase.co`. Acceptable for consumer apps; optional hardening. | — |
| N6 | **Info** | **Ready** | `ITSAppUsesNonExemptEncryption=false` for App Store export compliance. | `ios/Runner/Info.plist` |

---

## 3) API protection (JWT, RLS, ownership)

### JWT / session

| ID | Severity | Status | Finding | Paths |
|----|----------|--------|---------|-------|
| A1 | **Info** | **Ready** | Client initializes with publishable key; writes/Realtime require `auth.currentSession` (JWT). Anon path is pull-only. | `lib/sync/supabase_sync_service.dart`, `lib/sync/supabase_auth_service.dart` |
| A2 | **Info** | **Ready** | Session persisted via `FlutterSecureStorage` (Keychain / Keystore-backed). | `lib/sync/secure_session_storage.dart` |

### RLS SQL (current files)

| ID | Severity | Status | Finding | Paths |
|----|----------|--------|---------|-------|
| A3 | **Info** | **Ready** (code) | `001` enables RLS and **drops** legacy open `*_all` policies; does **not** create open writes. | `supabase/migrations/001_sabora_schema.sql` |
| A4 | **Info** | **Ready** (code) | `002` public SELECT only; open authenticated `FOR ALL … using (true)` write policies **removed** in round-2. | `supabase/migrations/002_production_rls.sql` |
| A5 | **Info** | **Ready** (code) | `003` / `setup_all.sql`: writes `TO authenticated` with `owner_id = auth.uid()` / `auth_user_id = auth.uid()`. Catalog (`courses`/`lessons`) client-read-only. | `supabase/migrations/003_auth_uid_rls.sql`, `supabase/setup_all.sql` |
| A6 | **High** | **Needs-fix** (ops) | Security depends on these scripts having been **applied** on project `rpcdbplmlfryajoonyzb`. This audit cannot verify live Supabase policy state from the repo alone. Re-run `setup_all.sql` (or 001→002→003) before store launch if unsure. | Supabase Dashboard SQL |

### Ownership claiming

| ID | Severity | Status | Finding | Paths |
|----|----------|--------|---------|-------|
| A7 | **Info** | **Ready** | Reply claiming by **display name** removed (name-collision takeover fixed). New replies set `owner_id` at insert when signed in. | `lib/sync/supabase_sync_service.dart` (~146–147), `lib/screens/discussion_detail_screen.dart` |
| A8 | **Medium** | **Needs-fix** (hardening) | Local claim still stamps `owner_id` on posts/discussions where `author_id` matches the seeded current member (`u0`). Seed topic `d2` is authored by `currentUser`. First successful remote INSERT of shared seed IDs wins; RLS blocks later users from updating others’ rows, but shared deterministic IDs (`u0`, `d2`, …) remain a multi-install race / sync-friction design smell. Prefer UUID local member IDs and never claim seed rows. | `lib/sync/supabase_sync_service.dart` (133–145), `lib/data/sample_data.dart`, `lib/database/app_database.dart` |
| A9 | **Low** | **Ready** (known limit) | Authenticated users may UPDATE their own `members` row fields (`role`, `points`, etc.) under RLS — integrity, not cross-user takeover. | `003` / `setup_all.sql` member update policies |
| A10 | **Info** | **Ready** | Public `SELECT using (true)` on community/catalog is intentional for the product model. | `002`, `003`, `setup_all.sql` |
| A11 | **Info** | **Ready** | Server upsert of foreign-owned or `owner_id IS NULL` rows fails RLS `USING (owner_id = auth.uid())` — remote orphan takeover via claim+push is blocked when policies are applied. | `lib/sync/supabase_sync_service.dart` + RLS |

---

## Summary matrix

| Severity | Count | Action |
|----------|-------|--------|
| Critical | 0 | — |
| High | 2 | History purge / keystore rotate (S1); confirm live RLS applied (A6) |
| Medium | 1 | Stop shared-seed ownership claim (A8) |
| Low | 2 | Optional pinning (N5); member self-field integrity (A9) |
| Info | many | Public anon key, HTTPS/ATS, JWT session, reply-claim fix |

### Ready vs Needs-fix (store gate)

| Gate | Result |
|------|--------|
| Secrets in **current HEAD** | **Ready** |
| Secrets in **git history** | **Needs-fix** before making repo public / before trusting this upload key |
| TLS / cleartext / ATS / no trust-all overrides | **Ready** |
| RLS + JWT design in repo | **Ready** |
| Live Supabase policies applied | **Needs-fix** (verify in dashboard) |
| Ownership claiming (replies by name) | **Ready** (fixed) |
| Ownership claiming (seed `author_id`) | **Needs-fix** (recommended hardening, not launch-blocker if RLS live) |
