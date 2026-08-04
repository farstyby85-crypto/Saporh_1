# Store readiness re-audit — post round-2 fixes

**App:** سبوره / Sabora · `com.sabora.sabora` · `1.0.5+6`  
**Tree:** `cursor/audit-fixes-round2-828d` @ `6f42649` (+ this report branch)  
**Date:** 2026-08-04  
**Verify:** `flutter analyze lib` ✅ · `flutter test` 6/6 ✅  
**Merged release manifest:** only `INTERNET` + `ACCESS_NETWORK_STATE` (+ signature-protected dynamic-receiver)

## Overall verdict

| Judgment | Detail |
|----------|--------|
| **App code vs store blockers** | **Ready** for the nine scoped areas — no Critical code defects remain in the current tip |
| **Operational launch** | Still **Needs-fix / manual**: merge round-2 PR (main still has signing secrets), rotate/purge keystore history if exposed, enable Supabase Email Auth, Mac IPA, paste Telegraph legal URLs in consoles |
| **Quality backlog** | Medium/Low known gaps (reachability, course-progress push, Crashlytics, partial `pagePadding`) — not store-blocking |

---

## Already fixed (visible in current tree)

From `docs/audit-fixes-round2.md` + source verification:

| Prior finding | Fix evidence |
|---------------|--------------|
| Critical: Android keystore/passwords in tracked `android/signing/` | Tip tracks only `README.md` + `key.properties.example`; secrets gitignored |
| High: legal URLs tied to private-repo jsDelivr | Defaults → Telegraph (`lib/config/contact_config.dart`); HTTP 200 |
| High: open SQL demo policies in `001`/`002` | `001` enables RLS with no open writes; `002` SELECT-only; writes in `003` / `setup_all.sql` |
| Medium: `HomeScreen._refresh` unmounted `setState` | `mounted` guard in `lib/screens/home_screen.dart` |
| Medium: SQLite feed/discussions/courses/replies without LIMIT | Defaults in `lib/repositories/community_repository.dart` |
| Medium: raw Auth error text in UI | Static Arabic fallback in `supabase_auth_service.dart` `_mapAuthError` |
| Medium: text overflow on feed/discussions | `Flexible` / `ellipsis` |
| Medium: responsive padding unused on main lists | `pagePadding` on Home / Courses / Discussions |
| Low: `FlutterError.presentError` in release | Gated by `kDebugMode` in `lib/main.dart` |
| Medium: reply ownership by display name | Removed; comment + insert-time `owner_id` only |
| Sync pull N× commit cost | Page apply inside SQLite `transaction` (`_pullTable`) |

---

## 1) Permissions — Android / iOS

**Status: Ready**

| ID | Severity | Ready / Needs-fix | Finding | Paths |
|----|----------|---------------------|---------|-------|
| P1 | Info | **Ready** | Minimal permissions only; no CAMERA / LOCATION / CONTACTS / STORAGE / MEDIA / NOTIFICATIONS | `android/app/src/main/AndroidManifest.xml` |
| P2 | Info | **Ready** | Merged release manifest confirms only network + signature-protected dynamic-receiver | `build/app/intermediates/merged_manifests/release/.../AndroidManifest.xml` |
| P3 | Info | **Ready** | iOS has no sensitive Usage Description keys; no ATS exceptions | `ios/Runner/Info.plist` |
| P4 | Info | **Ready** | `allowBackup=false`, `fullBackupContent=false`, extraction excludes DB/prefs | Manifest + `android/app/src/main/res/xml/data_extraction_rules.xml` |
| P5 | Low | Optional | `http` in `LSApplicationQueriesSchemes` unused (all app links HTTPS) | `ios/Runner/Info.plist` |

**Unnecessary?** No unnecessary sensitive permissions declared.

---

## 2) Secure storage / auth / password handling

**Status: Ready** (optional hardening remains)

| ID | Severity | Ready / Needs-fix | Finding | Paths |
|----|----------|---------------------|---------|-------|
| A1 | Info | **Ready** | JWT session via `FlutterSecureStorage` (Keystore AES-GCM / Keychain `first_unlock`), wired into Supabase `localStorage` | `lib/sync/secure_session_storage.dart`, `lib/sync/supabase_sync_service.dart` |
| A2 | Info | **Ready** | Password sent only to Supabase Auth over HTTPS; not written to SQLite/prefs/secure storage | `lib/sync/supabase_auth_service.dart` |
| A3 | Info | **Ready** | Client policy ≥8 + letter + digit; `obscureText: true`; controllers disposed | `lib/utils/validators.dart`, `lib/screens/profile_screen.dart` |
| A4 | Medium | Optional / product | Local SQLite community DB is plaintext under app sandbox (acceptable for this content class; SQLCipher only if PII sensitivity rises) | `lib/database/app_database.dart` |
| A5 | Low | Optional | PKCE async storage still defaults to SharedPreferences if OAuth is added later — email/password today | transitive `supabase_flutter` |
| A6 | Low | Optional | Password field lacks `AutofillHints` / does not clear after successful auth | `lib/screens/profile_screen.dart` |
| A7 | Info | **Ready** | Auth errors mapped to fixed Arabic strings (no raw server dump) | `lib/sync/supabase_auth_service.dart` |

---

## 3) `print` / `debugPrint` in release (`kDebugMode`)

**Status: Ready**

| ID | Severity | Ready / Needs-fix | Finding | Paths |
|----|----------|---------------------|---------|-------|
| D1 | Info | **Ready** | Zero `print(` in `lib/` | — |
| D2 | Info | **Ready** | Every `debugPrint` is behind `if (kDebugMode)` | sync/auth/screens/connectivity/`main.dart` |
| D3 | Info | **Ready** | Startup error details rendered only in debug | `lib/main.dart` `_StartupErrorApp` |
| D4 | Info | **Ready** | `FlutterError.presentError` debug-only | `lib/main.dart` |

---

## 4) Memory leaks / unoptimized queries

**Status: Ready** (minor leftovers)

| ID | Severity | Ready / Needs-fix | Finding | Paths |
|----|----------|---------------------|---------|-------|
| M1 | Info | **Ready** | Controllers, Timers, StreamSubscriptions, realtime listeners cancelled/unbound in `dispose` | screens, `connectivity_gate.dart`, `realtime_refresh_mixin.dart`, sync service |
| M2 | Info | **Ready** | Feed/discussions/courses/replies queries have `LIMIT` defaults (50/50/100/100) | `lib/repositories/community_repository.dart` |
| M3 | Info | **Ready** | Remote pull uses `.range(200)` pages + SQLite transaction per page | `lib/sync/supabase_sync_service.dart` `_pullTable` |
| M4 | Info | **Ready** | Soft-pull debounce 900ms; community-only (avoids clobbering lesson progress) | same |
| M5 | Info | **Ready** | Tab realtime refresh uses `mounted` + mixin unbind (no remount-on-tick) | `lib/screens/shell_screen.dart`, screens |
| M6 | Low | Optional | `getEnrolledCourses()` / `getLessonsForCourse()` still unbounded (catalog expected small) | `community_repository.dart` |
| M7 | Low | Optional | Soft-pull still reloads full community tables when Realtime fires (OK at current scale) | `supabase_sync_service.dart` |

---

## 5) Error handling / crash prevention

**Status: Ready** (Crashlytics still missing)

| ID | Severity | Ready / Needs-fix | Finding | Paths |
|----|----------|---------------------|---------|-------|
| E1 | Info | **Ready** | `runZonedGuarded` + `FlutterError.onError` + `PlatformDispatcher.onError` | `lib/main.dart` |
| E2 | Info | **Ready** | Startup failure → dedicated Arabic error app (no silent white screen) | `lib/main.dart` |
| E3 | Info | **Ready** | Auth/sync/like/reply/enroll paths catch → SnackBar / mapped message; no empty crash-hiding on critical UX | screens + services |
| E4 | Medium | Should-fix (pre-scale) | No Crashlytics/Sentry — release errors are swallowed after `onError` returns true | `lib/main.dart` |
| E5 | Info | **Ready** | Empty `catch (_) {}` only around optional dotenv reads | `supabase_config.dart`, `contact_config.dart` |

---

## 6) Offline handling

**Status: Ready** (known architectural gaps)

| ID | Severity | Ready / Needs-fix | Finding | Paths |
|----|----------|---------------------|---------|-------|
| O1 | Info | **Ready** | Persistent offline banner + snackbars; auto-sync on reconnect (soft-fail) | `lib/widgets/connectivity_gate.dart` |
| O2 | Info | **Ready** | Auth + sync preflight with Arabic offline message; fail-closed connectivity check | `connectivity_service.dart`, auth/sync, `profile_screen.dart` |
| O3 | Info | **Ready** | Local SQLite reads/writes work without network; tests cover offline sync message | repository + `test/widget_test.dart` |
| O4 | Medium | Known gap | `connectivity_plus` = link status, not true WAN reachability; mitigated by socket/network error mapping in sync | `connectivity_service.dart`, `supabase_sync_service.dart` |
| O5 | Medium | Known gap | Course progress / lesson completion **not pushed** in `_pushOwnedContent` — multi-device diverge; local offline progress OK | `lib/sync/supabase_sync_service.dart` |
| O6 | Low | Optional | No “pending sync” badge for locally created community content | UX |

---

## 7) Responsive UI / orientation

**Status: Ready** (partial padding consistency)

| ID | Severity | Ready / Needs-fix | Finding | Paths |
|----|----------|---------------------|---------|-------|
| R1 | Info | **Ready** | Portrait locked: Flutter `SystemChrome` + Android `screenOrientation` + iPhone/iPad Info.plist | `main.dart`, AndroidManifest, Info.plist |
| R2 | Info | **Ready** | RTL + `locale: ar`; text scale clamp 0.9–1.25; tablet NavigationRail ≥600 | `main.dart`, `shell_screen.dart`, `responsive.dart` |
| R3 | Info | **Ready** | Home/Courses/Discussions use `pagePadding`; overflow hardened on feed/discussion tiles | those screens |
| R4 | Low | Optional | Profile / course detail / discussion detail / settings / legal still hardcode `EdgeInsets.fromLTRB(20,…)` | `profile_screen.dart`, `course_detail_screen.dart`, `discussion_detail_screen.dart`, `settings_screen.dart`, privacy/terms |

---

## 8) Versioning — pubspec / Android / iOS

**Status: Ready**

| Source | Value | Status |
|--------|-------|--------|
| `pubspec.yaml` | `1.0.5+6` | Ready |
| Android `versionName` / `versionCode` | from Flutter → `1.0.5` / `6` (merged manifest confirms) | Ready |
| iOS `CFBundleShortVersionString` / `CFBundleVersion` | `$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)` | Ready |
| Runner `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` | Flutter vars | Ready |
| `applicationId` / Bundle ID | `com.sabora.sabora` | Ready |
| RunnerTests `MARKETING_VERSION` | `1.0.4` (test target only) | Low / ignore |

| ID | Severity | Ready / Needs-fix | Finding | Paths |
|----|----------|---------------------|---------|-------|
| V1 | Info | **Ready** | Single source of truth in pubspec → Android/iOS Flutter build vars | `pubspec.yaml`, `android/app/build.gradle.kts`, `ios/.../project.pbxproj` |
| V2 | Low | Optional | Bump RunnerTests marketing version for hygiene | `ios/Runner.xcodeproj/project.pbxproj` |

---

## 9) Staging / localhost vs production URLs

**Status: Ready**

| ID | Severity | Ready / Needs-fix | Finding | Paths |
|----|----------|---------------------|---------|-------|
| U1 | Info | **Ready** | No `localhost` / `127.0.0.1` / `10.0.2.2` / staging hosts in Dart app code | `lib/` |
| U2 | Info | **Ready** | Production Supabase default HTTPS | `lib/sync/supabase_config.dart` → `https://rpcdbplmlfryajoonyzb.supabase.co` |
| U3 | Info | **Ready** | Android cleartext disabled | `network_security_config.xml` |
| U4 | Info | **Ready** | Legal defaults Telegraph (public, HTTP 200); examples match | `contact_config.dart`, `.env.example`, `.env.local.example` |
| U5 | Low | Ops note | Local untracked `.env.local` may still point at jsDelivr; not shipped in assets — release uses examples/code defaults | workspace `.env.local` (gitignored) |
| U6 | Info | **Ready** | Publishable/anon key in client is intentional; no `service_role` in repo tip | config + env examples |

---

## Outside the nine areas — still blocking launch ops

| ID | Severity | Ready / Needs-fix | Finding |
|----|----------|---------------------|---------|
| OPS1 | **Critical (ops)** | **Needs-fix** | `main` still tracks keystore/p12/cer/`key.properties`/`CREDENTIALS.txt` — merge round-2 PR before any public exposure; secrets remain in **git history** even on tip (purge/rotate if repo was ever shared) |
| OPS2 | High (ops) | Needs-fix | Build signed IPA on Mac + Apple Distribution |
| OPS3 | High (ops) | Needs-fix | Enable Supabase Auth Email provider |
| OPS4 | Medium (ops) | Needs-fix | Paste Telegraph Privacy/Terms URLs into Play / App Store Console |
| OPS5 | Medium (ops) | Should-fix | Keep production keystore offline; agent backup noted under `/opt/cursor/artifacts/android-signing-backup/` |

---

## Scorecard (scoped areas)

| # | Area | Verdict |
|---|------|---------|
| 1 | Permissions Android/iOS | **Ready** |
| 2 | Secure storage / auth / password | **Ready** |
| 3 | print/debugPrint + kDebugMode | **Ready** |
| 4 | Memory / queries / dispose / batches | **Ready** |
| 5 | Error handling / crash prevention | **Ready** (Crashlytics optional) |
| 6 | Offline handling | **Ready** (known Medium gaps) |
| 7 | Responsive UI / orientation | **Ready** |
| 8 | Versioning | **Ready** (`1.0.5+6`) |
| 9 | Staging/localhost vs production | **Ready** |

**Bottom line:** Current tip is **code-ready** for store submission on these nine axes. Remaining work is operational (merge secret removal, history hygiene, Email Auth, IPA, console legal URLs) plus optional quality items (Crashlytics, progress sync, true reachability).
