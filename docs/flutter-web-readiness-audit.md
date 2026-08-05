# Flutter / Web readiness audit — سبوره `1.0.5+6`

> التقرير الشامل بكل المحاور (أسرار، مصادقة، أوفلاين، أداء، أخطاء…):  
> [`comprehensive-web-launch-audit.md`](comprehensive-web-launch-audit.md)

**Date:** 2026-08-05  
**Scope:** permissions · versioning · web build · responsive UI · SSL/TLS & API · dependencies / R8  
**Tree:** current `main` (+ this report branch)  
**Method:** source review of `lib/`, platform manifests, `web/`, `public/`, `scripts/`, merged release AndroidManifest, `flutter pub outdated`, and a clean `flutter build web --release`

---

## Executive summary

| Area | Verdict |
|------|---------|
| Permissions (Android / iOS / web meta) | **OK** — minimal, justified |
| Versioning | **OK** with one stale test-target mismatch |
| Web build / deploy | **High** gaps (hosting + LFS APK; local serve path is solid) |
| Responsive UI / RTL | **OK** with Medium overflow edge cases |
| SSL/TLS & API | **OK** — HTTPS-only; no pinning (optional) |
| Dependencies / R8 | **OK** minify; Medium outdated packages |

**Store-blocking Critical in this scope: none.**  
**Web product-blocking High:** APK download is a Git LFS pointer unless the host smudges LFS; GitHub Pages workflow does not deploy `public/`.

---

## 1) Permissions

### Android — `android/app/src/main/AndroidManifest.xml`

| Permission / flag | Necessary? | Notes |
|-------------------|------------|--------|
| `INTERNET` | Yes | Supabase Auth/sync, legal URLs, Snapchat |
| `ACCESS_NETWORK_STATE` | Yes | Declared in app + required by `connectivity_plus` plugin |
| Camera / Location / Contacts / Storage / Notifications / Mic | **Absent** | Correct — unused |
| `allowBackup="false"` + `data_extraction_rules.xml` | Good | Excludes DB / prefs |
| `networkSecurityConfig` → cleartext **false** | Good | See §5 |
| `queries` for `https` + `snapchat` | Good | `url_launcher` package visibility |

Merged release manifest confirms **only** those two normal permissions (+ AndroidX signature-protected dynamic-receiver permission).

**Unnecessary permissions: none.**

### iOS — `ios/Runner/Info.plist`

| Key | Status |
|-----|--------|
| `NSCamera*`, `NSPhoto*`, `NSLocation*`, `NSMicrophone*`, `NSUserTracking*` | **Absent** — correct |
| `NSAppTransportSecurity` / `NSAllowsArbitraryLoads` | **Absent** — default ATS (HTTPS) |
| `LSApplicationQueriesSchemes`: `snapchat`, `https`, `http` | Support links |
| `ITSAppUsesNonExemptEncryption` = `false` | Export compliance OK |
| App `PrivacyInfo.xcprivacy` | Absent — plugin manifests merge; acceptable for current APIs |

### Web — `web/index.html` / `public/index.html`

| Item | Status |
|------|--------|
| No Permissions-Policy / geolocation / camera meta | OK |
| `viewport`, `lang="ar"`, `dir="rtl"`, theme-color, PWA meta | Present in `web/index.html` |
| Landing `public/index.html` | Separate marketing page with viewport + RTL |

### Findings

| Sev | ID | Finding | Fix |
|-----|-----|---------|-----|
| **OK** | P1 | Permission surface is minimal and justified | — |
| **Medium** | P2 | `http` in iOS `LSApplicationQueriesSchemes` unused (all app links HTTPS) | Remove `http` from `ios/Runner/Info.plist` |
| **OK** | P3 | No unnecessary Android dangerous permissions | — |

---

## 2) Versioning

| Source | Value |
|--------|--------|
| `pubspec.yaml` | `1.0.5+6` |
| Android `versionName` / `versionCode` | From Flutter (`flutter.versionName` / `flutter.versionCode`) → **1.0.5 / 6** |
| iOS Runner `CFBundleShortVersionString` / `CFBundleVersion` | `$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)` → **aligned** |
| `build/web/version.json` / `public/app/version.json` | `"version":"1.0.5","build_number":"6"` |
| Scripts / docs / preview artifact labels | `1.0.5+6` |
| **RunnerTests** in `ios/Runner.xcodeproj/project.pbxproj` | `MARKETING_VERSION = 1.0.4`, `CURRENT_PROJECT_VERSION = 5` |

| Sev | ID | Finding | Fix |
|-----|-----|---------|-----|
| **Medium** | V1 | `RunnerTests` still at **1.0.4+5** while app is **1.0.5+6** | Bump test target versions in `project.pbxproj` (or wire to Flutter vars) |
| **OK** | V2 | App targets (Android + iOS Runner + web `version.json`) match `pubspec` | — |

---

## 3) Web build

### Source & packaging

| Path | Role |
|------|------|
| `web/index.html` | Flutter shell: RTL, viewport, dynamic `<base>`, boot splash, error UI |
| `web/sqflite_sw.js` + `web/sqlite3.wasm` | sqflite ffi web worker assets |
| `scripts/build_website.sh` | `flutter build web --release --pwa-strategy=none` → copy to `public/app/`; strips SW registration |
| `scripts/serve_website.py` / `.sh` | Serves `public/` with **COOP** `same-origin`, **COEP** `credentialless`, **CORP** `cross-origin`, correct `.wasm` MIME |
| `scripts/serve_preview.sh` | Plain `python3 -m http.server` on `build/web` (**no** COOP/COEP) |
| `public/` | Landing + `/app/` + `/downloads/` + privacy/terms |

### Service worker / PWA

- Website path **intentionally disables** Flutter PWA worker (`--pwa-strategy=none` + bootstrap strip) → empty `public/app/flutter_service_worker.js` + `_flutter.loader.load({})` is **by design**.
- Default `flutter build web` (without `--pwa-strategy=none`) produces a real SW (~8KB) — use only if you want offline caching; do not mix with the empty-SW website artifact.

### Flutter web DB

- `lib/database/app_database.dart` uses `databaseFactoryFfiWebBasicWebWorker` (avoids SharedArrayBuffer requirement).
- Still forces **`inMemory || kIsWeb`** → web DB is **ephemeral** (lost on refresh). Documented tradeoff; not durable offline web.

### CSP / production headers

- **No Content-Security-Policy** in app HTML, `serve_website.py`, or GitHub Actions.
- COOP/COEP exist **only** in local `serve_website.py` — not in `.github/workflows/deploy-pages.yml` (that workflow deploys **legal pages only**, not `public/`).

### Findings

| Sev | ID | Finding | Fix |
|-----|-----|---------|-----|
| **High** | W1 | `public/downloads/sabora.apk` is a **Git LFS pointer** (133 B text) in a normal checkout; download button serves garbage unless host runs `git lfs pull` / LFS-aware CDN | Ensure deploy smudges LFS, or CI copies real APK into artifact; add a size/magic-byte check in `build_website.sh` |
| **High** | W2 | No automated deploy of `public/` with COOP/COEP; Pages workflow only publishes `privacy/` + `terms/` | Add hosting (Pages from `public/`, Netlify/Cloudflare) with the same headers as `serve_website.py`; or document the required host |
| **Medium** | W3 | Web SQLite always in-memory → progress/auth-linked local state resets on reload | Persist via OPFS/`sqflite` web path when stable, or document “web = demo / sync-from-cloud” |
| **Medium** | W4 | `serve_preview.sh` has no COOP/COEP/wasm MIME helpers (mitigated by BasicWebWorker) | Prefer `serve_website.sh` for demos; or reuse `SabooraHandler` for preview |
| **Medium** | W5 | No CSP | Add a tight CSP on the website host (`default-src 'self'`; allow Supabase origin, wasm/`blob:`/`worker-src` as needed) |
| **OK** | W6 | Dynamic base href, RTL meta, boot UI, wasm MIME + COOP/COEP on local website server | — |
| **OK** | W7 | PWA SW disabled for `/app/` deliberately (avoids stale-cache white screens) | Keep; document that offline install is via APK/PWA-from-landing if added later |
| **OK** | W8 | `sqflite_sw.js` / `sqlite3.wasm` present under `web/` and copied into `public/app/` | — |

---

## 4) Responsive UI

### Platform behavior

| Mechanism | Location | Status |
|-----------|----------|--------|
| Portrait lock | `main.dart` `SystemChrome` + Android `screenOrientation` + iOS orientations | Consistent |
| RTL Arabic | `Directionality(rtl)` + `locale: ar` + Cairo font | OK |
| Text scale clamp | `textScaler.clamp(0.9–1.25)` in `MaterialApp.builder` | OK |
| Breakpoints | `lib/widgets/responsive.dart` (`isCompactPhone` &lt;380, tablet ≥600, max width) | OK |
| Shell | Phone bottom `NavigationBar`; tablet `NavigationRail` + `constrainContent` | OK |
| Onboarding | `LayoutBuilder` + `SingleChildScrollView` + compact sizing | OK |

### Key screens sampled

| Screen | Responsive notes |
|--------|------------------|
| **Home** | `pagePadding`, `Expanded` stats, feed ellipsis; **course title** / greeting lack `maxLines` |
| **Onboarding** | Scroll + compact logo/padding — solid |
| **Profile** | Name ellipsis; stats `Expanded`; settings rows use `Expanded` |
| **Discussions** | Horizontal filter chips; list ellipsis; FAB + `bottom: 100` padding; tile header `Flexible`+`Flexible`+bare `timeAgo` can crowd narrow widths |

### Findings

| Sev | ID | Finding | Fix |
|-----|-----|---------|-----|
| **Medium** | R1 | `_DiscussionTile` header: two `Flexible` pills + non-flexible `timeAgo` → risk of horizontal overflow on very narrow / large text | Wrap `timeAgo` in `Flexible`/`FittedBox` or move to next line |
| **Medium** | R2 | Home `_ContinueLearningCard` `course.title` and greeting text: no `maxLines`/`overflow` | Add `maxLines: 2` + ellipsis |
| **Medium** | R3 | No `OrientationBuilder` (portrait-only by policy) — landscape tablets forced portrait | Acceptable; if iPad landscape desired later, unlock iPad orientations + test shell |
| **OK** | R4 | RTL + text scaling clamp + tablet rail + safe padding | — |

---

## 5) SSL/TLS & API

| Check | Evidence | Verdict |
|-------|----------|---------|
| Supabase URL HTTPS | `SupabaseConfig.productionUrl` = `https://rpcdbplmlfryajoonyzb.supabase.co` | **OK** |
| Client init | `Supabase.initialize(url:, publishableKey:)` | **OK** |
| Android cleartext | `network_security_config.xml` `cleartextTrafficPermitted="false"`; no `usesCleartextTraffic=true` | **OK** |
| iOS ATS | No arbitrary-load exceptions | **OK** |
| Reachability probe | `ConnectivityService` HTTPS `HEAD` to `/rest/v1/` (native only) | **OK** |
| Web connectivity | `if (kIsWeb) return true` — no real probe | **Medium** |
| Certificate pinning | Not implemented | **Medium** (optional for this threat model) |
| Custom `HttpClient` bad-cert bypass | None | **OK** |

### Findings

| Sev | ID | Finding | Fix |
|-----|-----|---------|-----|
| **OK** | S1 | Production API and legal URLs are HTTPS; cleartext blocked on Android; ATS default on iOS | — |
| **Medium** | S2 | No cert pinning | Optional: pin Supabase/CDN leaves via `http`/`IOClient` or a pinning plugin if threat model requires it |
| **Medium** | S3 | Web always reports online | Use `connectivity_plus` web + `fetch` probe to Supabase like native |
| **OK** | S4 | Publishable/anon key in client is expected; service_role rejected by `SupabaseConfig` | Keep server secrets in `.env.server` only |

---

## 6) Dependencies & release minify

### `flutter pub outdated` (direct) — snapshot 2026-08-05

| Package | Locked | Latest | Risk |
|---------|--------|--------|------|
| `supabase_flutter` | 2.15.4 | 2.17.1 | Medium — auth/realtime fixes |
| `sqflite_common_ffi_web` | 1.0.1+1 | 1.1.2 | Medium — web worker/wasm stability |
| `sqflite` / `sqflite_common_ffi` | 2.4.2 / 2.3.6 | 2.4.3 / 2.4.2 | Low–Medium |
| `flutter_lints` | 5.0.0 | 6.0.0 | Low (dev) |
| Others (`intl`, `path_provider`, …) | patch behind | Low |

Almost nothing is “upgradable” within current constraints without `pub upgrade` / major bumps — versions are intentionally pinned.

### Android release hardening

| Setting | File | Status |
|---------|------|--------|
| `isMinifyEnabled = true` | `android/app/build.gradle.kts` | **OK** |
| `isShrinkResources = true` | same | **OK** |
| ProGuard rules | `android/app/proguard-rules.pro` (Flutter keep + OkHttp dontwarn) | **OK** baseline |
| Release signing required | fails closed without `key.properties` | **OK** |

### Findings

| Sev | ID | Finding | Fix |
|-----|-----|---------|-----|
| **OK** | D1 | R8 minify + resource shrink enabled for release | — |
| **Medium** | D2 | `supabase_flutter` / `sqflite_common_ffi_web` behind latest | Schedule `flutter pub upgrade` + regression test (auth, sync, web DB) |
| **Medium** | D3 | `SecureSessionLocalStorage` uses default `FlutterSecureStorage()` without explicit `WebOptions` | Set web options (e.g. secure storage / indexed DB policy) if web session persistence is a product requirement |
| **OK** | D4 | No unused heavy SDKs (no camera/maps/ads) pulling extra permissions | — |

---

## Priority action list

1. **High — W1:** Fix APK delivery (LFS smudge or CI-produced binary + checksum gate in `build_website.sh`).  
2. **High — W2:** Deploy `public/` to a host that sends COOP/COEP/CORP (or drop COEP if unused and document).  
3. **Medium — V1 / R1–R2 / W3 / W5 / D2 / S3:** Version bump tests target; UI overflow guards; decide web persistence; CSP; dependency bumps; web connectivity probe.  
4. **Medium — P2:** Drop unused iOS `http` query scheme.

---

## OK checklist (keep)

- Android permissions: Internet + network state only  
- iOS: no sensitive usage strings; ATS default  
- Version `1.0.5+6` aligned across pubspec / Android / iOS Runner / web `version.json`  
- HTTPS Supabase + cleartext disabled + no ATS exceptions  
- Release R8 minify + shrink resources  
- RTL Arabic, text scale clamp, portrait lock, tablet rail  
- Local website stack: `build_website.sh` + `serve_website.py` + dynamic base + BasicWebWorker
