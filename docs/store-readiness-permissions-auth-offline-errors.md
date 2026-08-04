# Store readiness deep audit — permissions, auth/storage, offline, errors

**App:** سبوره / Sabora `1.0.5+6` (`com.sabora.sabora`)  
**Date:** 2026-08-04  
**Scope:** (1) Android/iOS permissions · (2) Auth & secure storage · (3) Offline handling · (4) Error handling  
**Method:** Source review of `lib/`, platform manifests, merged release `AndroidManifest.xml`, and plugin manifests from pub-cache.

## Overall verdict

| Area | Status | Notes |
|------|--------|-------|
| 1. Permissions | **Ready** | Minimal surface; no unnecessary sensitive permissions |
| 2. Auth & secure storage | **Ready** (with optional hardening) | JWT in Keychain/Keystore; password not persisted; SQLite plaintext is acceptable for this content class |
| 3. Offline / no-internet | **Ready** (with known gaps) | Clear UX + reconnect sync; interface-level connectivity only |
| 4. Error handling | **Ready** (optional Crashlytics) | Global handlers present; no empty crash-hiding catches on critical paths |

**Store-blocking Critical findings in these four areas: none.**

Remaining blockers for public launch remain **operational** (signing key, Supabase Email provider, Mac IPA), not in this audit scope.

---

## 1) Android & iOS permissions

### Verdict: Ready

### Declared Android permissions

| Permission | Source | Necessary? | Severity if wrong |
|------------|--------|------------|-------------------|
| `INTERNET` | `android/app/src/main/AndroidManifest.xml` | Yes — Supabase Auth/sync, legal URLs, Snapchat links | — |
| `ACCESS_NETWORK_STATE` | App manifest + `connectivity_plus` plugin | Yes — offline banner / preflight checks | — |

**Merged release manifest** (`build/app/intermediates/merged_manifests/release/.../AndroidManifest.xml`) confirms **only** those two runtime permissions. Also present (normal AndroidX):

- Signature-protected `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (framework, not user-facing)
- `url_launcher` `WebViewActivity` (`exported=false`)
- Package-visibility `<queries>` for `PROCESS_TEXT`, `https`, `snapchat`, `com.snapchat.android`

### Plugin-added permissions (verified)

| Plugin | Manifest permission |
|--------|---------------------|
| `connectivity_plus` | `ACCESS_NETWORK_STATE` (already declared by app) |
| `flutter_secure_storage` | none |
| `url_launcher_android` | none (activity only) |
| `shared_preferences_android` | none |
| `path_provider` / `sqflite` (library) | none |

### Intentionally absent (correct)

No `CAMERA`, `RECORD_AUDIO`, `ACCESS_FINE/COARSE_LOCATION`, `READ/WRITE_EXTERNAL_STORAGE`, `READ_MEDIA_*`, `READ_CONTACTS`, `POST_NOTIFICATIONS`, `USE_BIOMETRIC` / `USE_FINGERPRINT`.

### Android backup / extraction

| Control | File | Status |
|---------|------|--------|
| `android:allowBackup="false"` | main `AndroidManifest.xml` | Ready |
| `android:fullBackupContent="false"` | same | Ready |
| Data extraction excludes | `android/app/src/main/res/xml/data_extraction_rules.xml` | Ready — excludes root/database/sharedpref/external |
| Cleartext blocked | `network_security_config.xml` (`cleartextTrafficPermitted="false"`) | Ready |

### iOS Info.plist usage descriptions

**File:** `ios/Runner/Info.plist`

| Key | Present? | Assessment |
|-----|----------|------------|
| `NSCameraUsageDescription` etc. | No | Correct — unused |
| `NSLocation*UsageDescription` | No | Correct |
| `NSPhotoLibrary*UsageDescription` | No | Correct |
| `NSMicrophoneUsageDescription` | No | Correct |
| `NSAppTransportSecurity` / `NSAllowsArbitraryLoads` | No ATS exceptions | Ready (HTTPS default) |
| `LSApplicationQueriesSchemes` | `snapchat`, `https`, `http` | Ready — support link openers |
| `ITSAppUsesNonExemptEncryption` | `false` | Ready for export compliance |

Plugin privacy manifests exist in dependencies (`connectivity_plus`, `flutter_secure_storage_darwin`, `shared_preferences_foundation`, `path_provider_foundation`, `sqflite_darwin`, `url_launcher_ios`). App target has **no** custom `PrivacyInfo.xcprivacy` — acceptable when only plugin APIs are used; Apple merges pod manifests.

### Findings — permissions

| ID | Severity | Status | Finding |
|----|----------|--------|---------|
| P1 | Info | Ready | Permission set is minimal and justified |
| P2 | Low | Optional | `http` in `LSApplicationQueriesSchemes` is unused by app code (all links HTTPS). Harmless; can remove for cleanliness |
| P3 | Info | Ready | No unnecessary permissions flagged for Play/App Store review |

---

## 2) Auth & local secure storage

### Verdict: Ready (optional hardening)

### Session / JWT storage

| Item | Detail | Status |
|------|--------|--------|
| Implementation | `lib/sync/secure_session_storage.dart` → `FlutterSecureStorage` | Ready |
| Wired into Supabase | `lib/sync/supabase_sync_service.dart` `FlutterAuthClientOptions(localStorage: SecureSessionLocalStorage())` | Ready |
| Android crypto | Default `AndroidOptions()` = RSA-OAEP key wrap + AES-GCM storage (v10; EncryptedSharedPreferences deprecated/ignored) | Ready |
| iOS Keychain | `KeychainAccessibility.first_unlock` | Ready |
| Default Supabase SharedPreferences session store | **Overridden** — JWT session does **not** go to SharedPreferences | Ready |
| App uses of SharedPreferences for secrets | **None** in `lib/` | Ready |

### Password handling

| Item | File | Status |
|------|------|--------|
| Sent only to Supabase Auth over HTTPS | `supabase_auth_service.dart` `signInWithPassword` / `signUp` | Ready |
| Never written to SQLite / secure storage / prefs | codebase scan | Ready |
| Client policy ≥8 chars + letter + digit | `lib/utils/validators.dart` | Ready |
| UI `obscureText: true` | `profile_screen.dart` | Ready |
| Controllers disposed | `profile_screen.dart` | Ready |

### PKCE / SharedPreferences (transitive)

`supabase_flutter` still defaults `pkceAsyncStorage` to `SharedPreferencesGotrueAsyncStorage` when not overridden (`supabase.dart`). This app uses **email/password**, not OAuth PKCE flows, so impact is low. PKCE verifier is not the JWT session.

| ID | Severity | Status | Finding |
|----|----------|--------|---------|
| A1 | Low | Optional fix | Override `pkceAsyncStorage` with a secure-storage-backed impl if OAuth is added later |

### Encryption at rest

| Data | Storage | Encrypted? | Assessment |
|------|---------|------------|------------|
| Auth session / JWT / refresh token | Keychain / Keystore-backed secure storage | Yes | Ready |
| Password | Not persisted | N/A | Ready |
| Courses, posts, discussions, replies, progress | SQLite `sabora_community.db` via `sqflite` | No (OS app sandbox only) | Acceptable for this content; see A2 |
| Sync metadata (`sync_state`) | SQLite | No | Ready / low sensitivity |

| ID | Severity | Status | Finding |
|----|----------|--------|---------|
| A2 | Medium (product risk, not store-blocker) | Needs-fix only if storing highly sensitive PII later | Local DB is plaintext under app sandbox. Community text + display names are not high-sensitivity secrets; SQLCipher would be hardening, not a store requirement today |
| A3 | Low | Optional | `AndroidOptions` defaults `resetOnError: true` — Keystore errors can wipe session (user re-login). Intentional fail-safe; document for support |
| A4 | Low | Optional | Auth error fallback appends raw server text: `_mapAuthError` → `'خطأ في المصادقة: $message'` in `supabase_auth_service.dart` — can surface English/API wording |
| A5 | Info | Ready | `accessToken` getter exists on `SupabaseAuthService` but is not logged or written to disk by app code |

### Sign-out

`signOut()` stops Realtime then `auth.signOut()` — Supabase clears persisted session via `LocalStorage.removePersistedSession()`. Errors return a user message (no crash).

---

## 3) Offline / no-internet handling

### Verdict: Ready (known architectural gaps)

### Connectivity stack

| Component | File | Behavior |
|-----------|------|----------|
| Monitor | `lib/services/connectivity_service.dart` | `connectivity_plus`; fail-closed to offline on check errors |
| UX gate | `lib/widgets/connectivity_gate.dart` | Persistent top banner + snackbars; auto `syncNow` on reconnect |
| Scope | `lib/widgets/connectivity_scope.dart` + `main.dart` | App-wide |
| Auth preflight | `profile_screen.dart` + `isOnline` callbacks in auth service | Blocks sign-in/up when offline |
| Sync preflight | `supabase_sync_service.syncNow` | Returns Arabic offline message when `isOnline() == false` |
| Local reads/writes | SQLite repository | Works without network |
| Tests | `test/widget_test.dart` | Asserts offline sync message |

### Offline UX copy

Clear Arabic messages:

- Full: “لا يوجد اتصال بالإنترنت حالياً…”
- Short + back-online messages in `ConnectivityService`

### Reconnect sync

`ConnectivityGate._autoSyncOnReconnect` calls `syncNow` inside try/catch — soft failure, no UI crash. Owned local posts/discussions/replies are pushed on next successful sync (`_pushOwnedContent`), so offline-created community content is eventually uploaded when signed in — without a dedicated outbox table.

### Findings — offline

| ID | Severity | Status | Finding |
|----|----------|--------|---------|
| O1 | Medium | Needs-fix (quality) | `connectivity_plus` reports **link** status, not true Internet reachability. Captive portal / Wi‑Fi without WAN can show online while API calls fail. Mitigated by sync/auth catch blocks mapping socket/network errors to offline message |
| O2 | Medium | Known gap / optional | Course **progress/lessons completion are not pushed** in `_pushOwnedContent` — multi-device progress will diverge. Local offline progress still works |
| O3 | Low | Optional | No explicit “pending sync” badge for locally created discussions/replies; users may think content is live immediately |
| O4 | Low | Ready | Realtime soft-pull failures are swallowed with debug logs — correct for offline |
| O5 | Info | Ready | Offline does not crash startup; DB + UI function without Supabase |
| O6 | Low | Optional | `syncNow(isOnline: …)` defaults `isOnline` to `true` if omitted — all call sites currently pass a checker |

### Crash risks when offline

Reviewed network call sites (auth, sync, url_launcher, realtime). Failures return `SyncResult` / `AuthActionResult` or show snackbars. No uncaught offline path identified that would terminate the isolate under normal use. Global `PlatformDispatcher.onError` returns `true` as backstop.

---

## 4) Error handling

### Verdict: Ready (add crash reporting before scale)

### Global handlers (`lib/main.dart`)

| Handler | Present | Behavior |
|---------|---------|----------|
| `runZonedGuarded` | Yes | Zone errors logged in debug only |
| `FlutterError.onError` | Yes | `presentError` + debug log |
| `PlatformDispatcher.instance.onError` | Yes | Returns `true` (marks handled); debug log |
| Startup failure UI | `_StartupErrorApp` | User-safe message; raw error only in `kDebugMode` |

### Catch-block audit

| Location | Pattern | Assessment |
|----------|---------|------------|
| `contact_config.dart` `catch (_) {}` | Empty | **Low** — dotenv may be uninitialized; falls back to constants. Safe |
| `supabase_config.dart` `catch (_) {}` | Empty | **Low** — same dotenv fallback to production defaults |
| `supabase_config.dart` asset/`File` reads | Catch → null / skip | Ready |
| `secure_session_storage.dart` read/delete | Catch → null / ignore; write rethrows | Ready |
| Auth / sync services | Catch → user Arabic messages | Ready |
| UI screens (home, discussions, detail, course) | Catch → `showAppErrorSnackBar` | Ready |
| `settings_screen` / `privacy_policy_screen` url_launcher | Catch → show URL / failure snackbar | Ready (not empty) |
| `connectivity_gate` auto-sync | Catch → soft log | Ready |

**No empty catch on auth, sync, database init, or payment-critical paths.**

### Force casts / crash surfaces

| Location | Risk | Severity | Status |
|----------|------|----------|--------|
| `community_repository.dart` `row['…']! as String/int` | Corrupt/migrated DB row → `TypeError` | Medium | Needs-fix if DB ever receives unexpected remote types; today writers are controlled |
| `supabase_sync_service.dart` `as String` / `as Map` on pull | Malformed remote row → sync fails (caught by `syncNow`) | Low | Ready — outer catch converts to user message |
| `AppScope` / `ConnectivityScope` asserts | Missing ancestor → crash | Info | Dev mistake only; widget tree wires them in `main.dart` |

### Uncaught async / logging

| Item | Status |
|------|--------|
| `print(` in `lib/` | None found |
| `debugPrint` gated by `kDebugMode` | Yes on reviewed paths |
| Crash reporting (Sentry / Crashlytics) | **Absent** — release zone/`PlatformDispatcher` errors are swallowed silently |

| ID | Severity | Status | Finding |
|----|----------|--------|---------|
| E1 | Medium (ops) | Needs-fix before growth | No crash/analytics reporter — production failures are invisible |
| E2 | Low | Optional | Empty dotenv catches are intentional; add a one-line comment where missing (`privacy`/`terms` getters) for future readers |
| E3 | Medium | Optional hardening | Soften repository force-casts (`as String?` + defaults) to avoid rare TypeError from bad remote data |
| E4 | Info | Ready | Framework error handlers installed before app run |

---

## Ready vs needs-fix summary

### Ready for store (these four areas)

1. Minimal Android permissions; no unnecessary sensitive grants  
2. No unjustified iOS usage-description keys  
3. JWT/session in platform secure storage (not SharedPreferences)  
4. Passwords not stored locally; validated before send  
5. Backup/extraction disabled for app data domains  
6. Offline banner + auth/sync preflight + reconnect sync  
7. Global Flutter/zone/async error handlers + user-facing Arabic errors  

### Needs-fix (non-blocking for v1 store submit)

| Priority | ID | Action |
|----------|----|--------|
| Should | E1 | Add Crashlytics/Sentry for release |
| Should | O1 | Optional reachability probe (e.g. lightweight HEAD to Supabase) before treating status as online |
| Nice | O2 | Sync course progress under authenticated user |
| Nice | A2 | SQLCipher only if threat model requires encrypted local community DB |
| Nice | A1 | Secure `pkceAsyncStorage` before adding OAuth |
| Nice | E3 | Defensive parsing in repository mappers |
| Nice | P2 | Drop unused `http` from `LSApplicationQueriesSchemes` |

### Out of scope but still required for launch

- Strong Android upload keystore (operational)  
- Enable Email provider in Supabase Auth  
- IPA build on Mac with Team ID  

---

## File index (primary evidence)

| Path | Role |
|------|------|
| `android/app/src/main/AndroidManifest.xml` | Declared permissions, backup flags |
| `android/app/src/debug|profile/AndroidManifest.xml` | Debug INTERNET only |
| `android/app/src/main/res/xml/data_extraction_rules.xml` | Backup exclusion |
| `android/app/src/main/res/xml/network_security_config.xml` | No cleartext |
| `ios/Runner/Info.plist` | Usage descriptions / queries / encryption flag |
| `lib/sync/secure_session_storage.dart` | Secure JWT persistence |
| `lib/sync/supabase_sync_service.dart` | Auth init, sync, realtime |
| `lib/sync/supabase_auth_service.dart` | Sign-in/up/out, password path |
| `lib/services/connectivity_service.dart` | Online/offline state |
| `lib/widgets/connectivity_gate.dart` | Offline UX + reconnect sync |
| `lib/main.dart` | Global error handlers, wiring |
| `lib/database/app_database.dart` | Unencrypted SQLite |
| `lib/utils/validators.dart` | Password rules |
| `lib/repositories/community_repository.dart` | Local CRUD / cast sites |
| `pubspec.yaml` | `flutter_secure_storage`, `connectivity_plus`, `supabase_flutter` |
