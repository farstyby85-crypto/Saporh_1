# Store readiness re-audit (post-fixes) — سبوره 1.0.5+6

**Date:** 2026-08-04  
**Tree:** `main` @ `f847a0e` (PR #32 preview-demo merged)  
**App:** سبوره / Sabora · `com.sabora.sabora` · `1.0.5+6`  
**Repo visibility:** **PUBLIC** (`gh repo view`)

Verdict: **no CRITICAL code defects in the current tip**. App code is largely store-ready; remaining blockers are mostly **operational** (signing history on a public repo, iOS Mac build) plus a few **MEDIUM** engineering gaps (R8 minify, Crashlytics, progress/likes cloud sync).

---

## 1) Debug logs — **OK**

| Check | Result | Evidence |
|-------|--------|----------|
| `print(` in `lib/` | **0** | `rg '\bprint\s*\(' lib` → no matches |
| `debugPrint(` in `lib/` | **22**, all gated | every call nested under `if (kDebugMode)` |
| Ungated `debugPrint` | **0** | AST window scan: gated=22, ungated=0 |

Gated sites (sample):

- `lib/utils/crash_reporter.dart:11-14`, `:25-27`
- `lib/sync/supabase_sync_service.dart:238-240`, `:253-255`, `:297-299`, `:328-330`
- `lib/widgets/connectivity_gate.dart:73-75`
- `lib/screens/home_screen.dart:167-168` (+ course/discussion screens)

Release builds do not emit these logs.

---

## 2) Memory / perf — **OK** (with known product gaps)

### Dispose patterns — **OK**

| Resource | Disposed? | Evidence |
|----------|-----------|----------|
| `AnimationController` (onboarding) | Yes | `lib/screens/onboarding_screen.dart:40-42` |
| `TextEditingController` (reply / auth) | Yes | `discussion_detail_screen.dart:48-51`, `profile_screen.dart:465-469` |
| Dialog controllers | Yes (finally) | `discussions_screen.dart:68-69`, `:164-165` |
| Realtime listeners | Yes | `RealtimeRefreshMixin.unbindRealtimeRefresh` + screen `dispose` (e.g. `home_screen.dart:39-42`) |
| Search debounce `Timer` | Yes | `courses_screen.dart:80-83` |
| Connectivity subscription | Yes | `connectivity_gate.dart:111-114`, `connectivity_service.dart:98-101` |
| Soft-pull timer | Cancelled on stop | `supabase_sync_service.dart:260-262` |

`mounted` guards present on async UI paths (home like, course enroll, auth, reconnect sync).

### Pagination — **OK** (server pull) / **LOW** (UI)

- Sync pull pages of **200** with SQLite transaction per page: `supabase_sync_service.dart:447-468` (`_pullPageSize = 200`, `.range(from, to)`).
- Local lists use `LIMIT` (feed/discussions/courses/replies/enrolled): `community_repository.dart:41-90`, `:117-135`, `:165-196`, `:269-276`.
- No UI infinite-scroll / offset — fine at current seed size; **LOW** if catalog grows large.

### N+1 sync — **LOW / residual**

- Per-page transaction removed the worst N+1 commit pattern (`:459-464`).
- Residual: each `_writeCourse` / `_writeLesson` still does `query` then `insert` per row (`:563-623`). Acceptable at catalog scale; batch SELECT would be nicer.

### Progress / likes push — **NOT present (MEDIUM product gap)**

| Action | Local | Cloud push | Evidence |
|--------|-------|------------|----------|
| Course progress / lesson complete | Yes (SQLite) | **No** | `updateCourseProgress` / `toggleLessonCompleted` only update local DB (`community_repository.dart:99-115`). `_pushOwnedContent` pushes members/posts/discussions/replies only (`supabase_sync_service.dart:370-416`). RLS: **no write policies** on courses/lessons (`003_auth_uid_rls.sql:120` comment; `setup_all.sql:311`). Pull preserves local progress via max (`:576-578`). |
| Like post | Yes | **No** for others’ posts | `likePost` is local `UPDATE … likes + 1` (`community_repository.dart:158-162`). Push only upserts `owner_id = uid` posts (`:386-394`); liking a non-owned post never leaves the device. Owned-post likes ride along on full sync only — no immediate like push. |

**Answer to “progress/likes push now present?” → No.** Pull-side progress preservation exists; dedicated push does not.

---

## 3) Error handling — **OK** (Crashlytics still stub)

| Item | Status | Evidence |
|------|--------|----------|
| `runZonedGuarded` | Present | `main.dart:27-80` |
| `FlutterError.onError` → CrashReporter | Present | `main.dart:30` |
| `PlatformDispatcher.instance.onError` | Present | `main.dart:32-35` |
| Startup catch → friendly UI | Present | `main.dart:74-76`, `_StartupErrorApp` `:150-199` (raw message only if `kDebugMode \|\| PreviewConfig.isPreview` `:185`) |
| CrashReporter release sink | **Stub / silent** | `crash_reporter.dart:16-17`, `:29` — Crashlytics/Sentry commented, not wired → **MEDIUM (Should)** |
| Force unwraps | Mostly safe | `snapshot.data!` after `hasData` (`home_screen.dart:76-82`). Repo `row['x']! as T` on SQL columns (`community_repository.dart:140+`). `AppScope` / `ConnectivityScope` use `assert` + `!` (`app_scope.dart:23-24`) — crashes only if miswired. `_formKey.currentState!` (`profile_screen.dart:479`) standard Form pattern. |

No empty swallow of fatal startup errors outside CrashReporter.

---

## 4) Offline — **OK**

| Item | Status | Evidence |
|------|--------|----------|
| Initial probe before `runApp` | Yes | `main.dart:63-64` `await connectivity.start()` → `refresh()` |
| Default `_online = true` | Optimistic before first probe | `connectivity_service.dart:17` — mitigated because `start()` awaits `refresh()` (`:32-35`) and fails closed to offline on check error (`:50-51`) |
| HTTPS reachability probe | Yes | `:66-87` HEAD to `${SupabaseConfig.url}/rest/v1/` |
| Offline banner | Yes | `connectivity_gate.dart:122-165` |
| Snackbars on transition | Yes | `:58-62` |
| Auto-sync on reconnect | Yes | `:60-76` → `sync.syncNow(...)` |
| Auth/sync blocked offline | Yes | auth/sync use connectivity messages |

---

## 5) Responsive / RTL / orientation — **OK** (one LOW)

| Item | Status | Evidence |
|------|--------|----------|
| App-wide RTL | Yes | `main.dart:110-114`, `Directionality(textDirection: TextDirection.rtl)` `:130-131` |
| Locale `ar` + localizations | Yes | `main.dart:110-119` |
| LTR for email/password fields | Yes | `profile_screen.dart:620`, `:637` |
| Portrait lock Flutter | Yes | `main.dart:37-40` |
| Portrait Android | Yes | `AndroidManifest.xml:30` |
| Portrait iPhone + iPad | Yes | `Info.plist:32-41` |
| Tablet rail ≥600 | Yes | `shell_screen.dart:44-88`, `responsive.dart:7` |
| Adaptive padding / max width | Yes | `responsive.dart:10-44`; used across screens |
| Text scale clamp | Yes | `main.dart:122-126` |
| `android:supportsRtl` | **Missing** | `AndroidManifest.xml:15-23` has no `android:supportsRtl="true"` → **LOW** (Flutter paints UI; still recommended for Arabic) |

---

## 6) Version / minify / production URLs / legal — **OK** with notes

| Item | Status | Evidence |
|------|--------|----------|
| `pubspec.yaml` | `1.0.5+6` | `pubspec.yaml:19` |
| Android version from Flutter | Yes | `android/app/build.gradle.kts:39-40` |
| iOS Info.plist from Flutter | Yes | `Info.plist:19-24` `$(FLUTTER_BUILD_*)` |
| Runner target MARKETING_VERSION | Uses Flutter vars | `project.pbxproj:364-365` (and Release/Profile counterparts) |
| RunnerTests hardcoded `1.0.4` / `5` | Stale test target only | `project.pbxproj:385-387`, `:402-404`, `:417-419` → **LOW** |
| Stale `ios/Flutter/Generated.xcconfig` `1.0.4`/`5` | Regenerated at build | ignore for release |
| Dart obfuscation | Yes in release scripts | `scripts/build_android_release.sh:22-24`, `build_ios_release.sh:108-110` |
| Android R8 `minifyEnabled` / `shrinkResources` | **Not set** | `build.gradle.kts:70-74` release only sets signing → **MEDIUM** |
| Production Supabase URL/key defaults | Yes | `supabase_config.dart:18-21`, scripts dart-defines |
| No localhost/staging in Dart | Yes | production URL only |
| Legal defaults (Telegraph) | HTTP **200** | `contact_config.dart:41-44`, `:56-58`; curl verified |
| jsDelivr mirrors | HTTP **200** | `contact_config.dart:46-49` |
| GitHub Pages mirrors | HTTP **404** | `contact_config.dart:51-54` — not used as defaults → **LOW** (dead mirror constants / commented `.env.example`) |
| Cleartext disabled | Yes | `network_security_config.xml` |
| `ITSAppUsesNonExemptEncryption` | false | `Info.plist:59-60` |

---

## 7) Remaining Play / App Store gaps

### CRITICAL
**None in current tip source tree.**

### HIGH

1. **Signing secrets still in git history on a PUBLIC repo**  
   - Tip is clean (`android/signing/` = README + example only; keystore gitignored).  
   - History still contains `android/signing/sabora-release.keystore` + `android/signing/key.properties` with plaintext passwords (`storePassword=sabora-release-store`, …) at commit `b0d541a` (ancestor of `main`).  
   - **Action:** rotate Play upload key / enable Play App Signing; consider `git filter-repo` history purge.

2. **No signed IPA without Mac + Apple team**  
   - `scripts/build_ios_release.sh:23-55` exits on non-Darwin. Operational blocker for App Store.

### MEDIUM

3. **Crash reporting not wired** — `crash_reporter.dart:16-29`  
4. **Android R8 minify/shrink off** — `build.gradle.kts:70-74`  
5. **Progress / likes not pushed to cloud** — see §2 (needs `user_progress` table + RLS, and like RPC or owned-row strategy)  
6. **Paste legal URLs in Play Console / ASC** (app defaults work: Telegraph 200)  
7. **No `PrivacyInfo.xcprivacy`** under `ios/Runner/` — may be required depending on plugin API usage at submission time

### LOW

8. Missing `android:supportsRtl="true"`  
9. RunnerTests version `1.0.4+5` drift  
10. GitHub Pages legal URLs 404  
11. No UI list pagination / offset  
12. Residual per-row SELECT in pull writers  
13. Password field not cleared after successful auth (`profile_screen.dart` `_submitAuth`)  
14. `ConnectivityService` / `realtimeTick` app-lifetime (no dispose from `main`) — acceptable for process lifetime

---

## What’s 100% ready

- Debug logging gated for release (`print`=0, ungated `debugPrint`=0)  
- Global error zone + startup failure UI  
- Offline banner, reachability probe, reconnect auto-sync  
- RTL + portrait + tablet rail + responsive padding  
- Version `1.0.5+6` / `com.sabora.sabora` wired through Flutter → Android/iOS  
- Production HTTPS Supabase defaults; cleartext blocked  
- Legal URLs publicly reachable (Telegraph + jsDelivr)  
- Minimal permissions; JWT in secure storage; seed profile not claimed  
- Sync pull pagination + transaction batching  
- Dart `--obfuscate --split-debug-info` in release scripts  
- Live RLS verification docs present (`docs/rls-live-verification.md`)

---

## Suggested remaining code fixes (priority order)

```kotlin
// 1) android/app/build.gradle.kts — release R8
buildTypes {
    release {
        signingConfig = signingConfigs.getByName("release")
        isMinifyEnabled = true
        isShrinkResources = true
        proguardFiles(
            getDefaultProguardFile("proguard-android-optimize.txt"),
            "proguard-rules.pro",
        )
    }
}
```

```xml
<!-- 2) AndroidManifest.xml application -->
android:supportsRtl="true"
```

```dart
// 3) crash_reporter.dart — wire Crashlytics/Sentry in release branch
// 4) contact_config.dart — optionally default to jsDelivr now that repo is public
// 5) After auth success: _passwordController.clear();
// 6) Progress sync: add user_course_progress / user_lesson_progress tables
//    owned by auth.uid(), push in _pushOwnedContent; stop storing progress on shared courses
// 7) Likes: RPC increment or likes table; do not rely on upserting others' posts
```

Operational (not code): rotate Android signing material exposed in history; build IPA on Mac; paste Telegraph (or jsDelivr) URLs into store consoles.

---

## Platform readiness

| Platform | Judgment |
|----------|----------|
| **Google Play Internal testing** | Code ready after local/Play signing + legal URL paste; rotate key if history leak matters |
| **App Store / TestFlight** | Needs Mac + Apple Developer signing; add Privacy Manifest if App Store Connect flags plugins |
| **Production public** | Prefer Crashlytics + R8 minify + key rotation first |

**Overall: OK for engineering readiness; HIGH remaining items are signing-history (public repo) and iOS packaging ops — not regressions from recent code fixes.**
