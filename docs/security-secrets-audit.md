# Security & Secrets Audit — Saboora / Sabora (Flutter)

**Date:** 2026-08-04  
**Branch audited:** `main` @ `f847a0e` (also verified local workspace)  
**Repo:** `farstyby85-crypto/Saporh_1` — **PUBLIC**  
**App ID:** `com.sabora.sabora` · version `1.0.5+6`

Scope: hardcoded secrets, SSL/TLS & endpoints, permissions, secure storage / local DB encryption.

---

## Executive summary

| Severity | Count | Top issue |
|----------|------:|-----------|
| CRITICAL | 1 | Android upload keystore + passwords still recoverable from **public Git history** |
| HIGH | 1 | Weak signing passwords + same keystore present on agent disk (gitignored) |
| MEDIUM | 3 | Plaintext SQLite; no cert pinning; PKCE SharedPreferences default (unused OAuth path) |
| LOW | 3 | Preview localhost HTTP; Info.plist `http` query scheme; anon key duplicated widely |
| OK | many | No `service_role`; HTTPS-only API; cleartext disabled; JWT in secure storage; minimal permissions |

**Bottom line:** Current *working tree* has no tracked signing secrets or `service_role` keys. The **blocking** issue is that commit `b0d541aa` (ancestor of `main`) still contains the release keystore, PKCS12, and plaintext passwords on a **public** repository. Treat the upload key as compromised until rotated / Play App Signing is confirmed and history is purged.

---

## 1) HARDCODED SECRETS

### CRITICAL — Android signing material in public Git history

| Field | Evidence |
|-------|----------|
| Commit | `b0d541aa` — *Add Android release signing key under android/signing* |
| Still ancestor of `main`? | **Yes** (`git merge-base --is-ancestor b0d541aa HEAD`) |
| Blobs still in object store | `android/signing/sabora-release.keystore`, `.p12`, `.cer`, `key.properties`, `CREDENTIALS.txt` |

**Evidence quotes (from history, not current tree):**

```
# git show b0d541aa:android/signing/key.properties
storePassword=sabora-release-store
keyPassword=sabora-release-key
keyAlias=sabora
storeFile=signing/sabora-release.keystore
```

```
# git show b0d541aa:android/signing/CREDENTIALS.txt (excerpt)
keyAlias:      sabora
storePassword: sabora-release-store
keyPassword:   sabora-release-key
```

Later commit `6f426499` removed these from the *tree*, but did **not** rewrite history. Anyone cloning the public repo can extract the upload key.

**Remediation:** Assume compromise → enable/confirm Play App Signing → rotate upload key → `git filter-repo` (or BFG) to purge paths → force-push all branches/tags → revoke any mirrored copies.

---

### HIGH — Weak signing passwords still used locally (untracked)

| Path | Tracked? | Evidence |
|------|----------|----------|
| `android/key.properties` | **No** (ignored by `android/.gitignore:18`) | `storePassword=sabora-release-store` / `keyPassword=sabora-release-key` |
| `android/app/sabora-release.keystore` | **No** (ignored by `android/.gitignore:19`) | Present on disk (2231 bytes); same fingerprint as historical key |

Passwords are dictionary-simple and already published via Git history. Even as local-only files they are not production-grade.

---

### OK — Supabase anon / publishable key (intentional client key)

Hardcoded production defaults (public by design; must be paired with RLS):

```18:21:lib/sync/supabase_config.dart
  static const productionUrl =
      'https://rpcdbplmlfryajoonyzb.supabase.co';
  static const productionAnonKey =
      'sb_publishable_mSOQlKPwHHtSbtwz8qqZuw_SBiuv6Ad';
```

Also present (same publishable value) in:

| Path | Line(s) |
|------|---------|
| `.env.example` | 4–5 |
| `.env.local.example` | 5–6 |
| `scripts/build_android_release.sh` | 8–9 |
| `scripts/build_ios_release.sh` | 64–65 |
| `scripts/build_preview.sh` | 7–8 |
| `docs/manual-launch-checklist.md` | 21–22 |
| `docs/ios-app-store-release.md` | 94–95 |

**Classification:** Public anon / `sb_publishable_*` — **OK if RLS is enforced**. Not a secret key.

---

### OK — No `service_role`, classic JWT secrets, Firebase, Google API keys

| Pattern | Result |
|---------|--------|
| `service_role` | Mentions only as “do not commit” warnings (e.g. `.env.example:2`, `README.md:53`) |
| `eyJhbGci…` live JWTs | Only placeholder in `README.md:66` (`eyJhbGciOi...`) |
| `AIza…`, `sk_live_`, `BEGIN PRIVATE`, AWS keys | **Not found** in app/source |
| Firebase / Google client secrets | **Not present** (Crashlytics only commented stubs in `lib/utils/crash_reporter.dart`) |

---

### OK — Current tracked tree excludes signing secrets

`.gitignore` / `android/.gitignore` correctly ignore:

- `.env`, `.env.local`, `*.keystore`, `*.p12`, `key.properties`, `CREDENTIALS.txt`

Tracked under `android/signing/`: only `README.md` + `key.properties.example` (placeholders `YOUR_STORE_PASSWORD`).

Tracked under `ios/signing/`: `.gitkeep`, `README.md`, `team.env.example` (empty `P12_PASSWORD=`).

---

### LOW — Anon key duplicated across many build scripts/docs

Wide duplication of the publishable key increases rotation churn but is not a secret leak by itself. Prefer a single env source + CI secrets for release builds.

---

## 2) SSL/TLS & ENDPOINTS

### OK — Production API is HTTPS-only

```18:19:lib/sync/supabase_config.dart
  static const productionUrl =
      'https://rpcdbplmlfryajoonyzb.supabase.co';
```

Configuration order (`lib/sync/supabase_config.dart`):

1. `--dart-define=SUPABASE_URL` / `SUPABASE_ANON_KEY`
2. `flutter_dotenv` from `.env.local` / `.env`
3. Fallback to `productionUrl` / `productionAnonKey`
4. Example env assets loaded as last resort (publishable only)

Reachability probe also uses HTTPS (`lib/services/connectivity_service.dart:72`):

```72:75:lib/services/connectivity_service.dart
      final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/');
      final request = await client.headUrl(uri).timeout(_probeTimeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set('apikey', SupabaseConfig.anonKey);
```

### OK — Android cleartext disabled

```1:9:android/app/src/main/res/xml/network_security_config.xml
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <!-- Production: HTTPS only. No cleartext HTTP. -->
    <base-config cleartextTrafficPermitted="false">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>
</network-security-config>
```

Wired from `AndroidManifest.xml:23` (`android:networkSecurityConfig="@xml/network_security_config"`).

### OK — iOS ATS default (no arbitrary loads)

`ios/Runner/Info.plist` has **no** `NSAppTransportSecurity` / `NSAllowsArbitraryLoads`. Default ATS applies (HTTPS required for app networking).

### OK — No `localhost` / `127.0.0.1` / `10.0.2.2` / staging URLs in `lib/`

Dart app code uses only production Supabase HTTPS + public legal/Snapchat HTTPS links (`lib/config/contact_config.dart`).

### LOW — Preview / local HTTP (dev tooling only)

| Path | Line | Quote |
|------|------|-------|
| `scripts/serve_preview.sh` | 13 | `Serving preview at http://127.0.0.1:$PREVIEW_PORT` |
| `scripts/build_preview.sh` | 51 | `ثم افتح: http://127.0.0.1:$PREVIEW_PORT` |

Not shipped in the store binary. Apple DTD `http://www.apple.com/DTDs/...` in plists are XML declarations, not app network calls.

### LOW — Info.plist allows querying `http` scheme

```52:57:ios/Runner/Info.plist
	<key>LSApplicationQueriesSchemes</key>
	<array>
		<string>snapchat</string>
		<string>https</string>
		<string>http</string>
	</array>
```

Only affects `canOpenURL` queries, not ATS. Prefer dropping `http` if unused.

### MEDIUM — No certificate pinning

No `badCertificateCallback`, custom `SecurityContext`, or pin configuration found. TLS relies on system CA trust. Optional hardening for `*.supabase.co`.

### OK — Legal / contact endpoints are HTTPS

Defaults: Telegraph privacy/terms; Snapchat `https://www.snapchat.com/add/...` (`lib/config/contact_config.dart:41–82`).

---

## 3) PERMISSIONS

### Android — `android/app/src/main/AndroidManifest.xml`

| Line | Permission / setting | Necessary? |
|------|----------------------|------------|
| 4 | `INTERNET` | **Yes** — Supabase sync, auth, links |
| 5 | `ACCESS_NETWORK_STATE` | **Yes** — `connectivity_plus` / offline UX |
| 20–21 | `allowBackup="false"` / `fullBackupContent="false"` | **Good** — reduces backup exfil of local DB |
| 22 | `dataExtractionRules` excludes db/sharedpref | **Good** |
| — | CAMERA / LOCATION / CONTACTS / STORAGE / SMS | **Not requested** (comment at lines 2–3) |

Debug/profile manifests only add `INTERNET` (Flutter tooling) — OK.

### iOS — `ios/Runner/Info.plist`

| Privacy usage key | Present? |
|-------------------|----------|
| `NSCameraUsageDescription` | No |
| `NSPhotoLibraryUsageDescription` | No |
| `NSLocation*UsageDescription` | No |
| `NSMicrophoneUsageDescription` | No |
| `NSContactsUsageDescription` | No |

`LSApplicationQueriesSchemes`: `snapchat`, `https`, `http` — needed for support deep links.  
`ITSAppUsesNonExemptEncryption` = `false` — appropriate if only standard HTTPS/TLS.

### Verdict

Permissions match the feature set (community / courses / sync / Snapchat support). **No over-privilege found.**

---

## 4) SECURE STORAGE

### OK — Auth session / JWT in platform secure storage

```64:69:lib/sync/supabase_sync_service.dart
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SecureSessionLocalStorage(),
      ),
    );
```

```13:18:lib/sync/secure_session_storage.dart
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );
```

- iOS: Keychain (`first_unlock`)
- Android: Keystore-backed `flutter_secure_storage`
- User passwords are passed only to `signInWithPassword` / `signUp` over HTTPS; **not persisted** (`lib/sync/supabase_auth_service.dart:58–60`, `117–119`)
- No direct `SharedPreferences` usage in `lib/` for secrets

### MEDIUM — PKCE async storage still defaults (transitive)

`supabase_flutter` may still use `SharedPreferencesGotrueAsyncStorage` for PKCE verifier when not overridden. App auth is email/password (not OAuth PKCE), so practical risk is **low**, but optional hardening would override `pkceAsyncStorage` to secure storage.

### MEDIUM — Local SQLite is plaintext (no SQLCipher)

```40:48:lib/database/app_database.dart
    _db = await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
```

| Item | Detail |
|------|--------|
| Engine | `sqflite` / FFI — **no encryption at rest** |
| Path | App sandbox `sabora_community.db` |
| Contents | Members, posts, discussions, courses, `sync_state` (`last_sync_at` only — not tokens) |
| Mitigations | OS app sandbox; Android `allowBackup=false` + data extraction excludes |

Acceptable for community/educational content; upgrade to SQLCipher if storing highly sensitive PII later.

### OK — `sync_state` does not store tokens

```351:367:lib/sync/supabase_sync_service.dart
  Future<String?> lastSyncAt() async {
    ...
      whereArgs: ['last_sync_at'],
```

Only sync timestamps — not JWTs.

### OK — Hive not used

No Hive dependency or usage. Local persistence = SQLite + secure storage for session.

---

## 5) Findings index (path:line)

### CRITICAL

1. **Git history signing leak (public repo)** — `b0d541aa:android/signing/sabora-release.keystore` (+ `.p12`, `key.properties`, `CREDENTIALS.txt`) — quote: `storePassword=sabora-release-store`.

### HIGH

2. **Weak / reused signing passwords on disk** — `android/key.properties:1-2` (untracked) — `storePassword=sabora-release-store` / `keyPassword=sabora-release-key`; same values as public history.

### MEDIUM

3. **No TLS certificate pinning** — no pins in `lib/` or platform configs; optional for `*.supabase.co`.
4. **Plaintext SQLite** — `lib/database/app_database.dart:40` — `openDatabase(` without encryption.
5. **PKCE SharedPreferences default** — transitive via `supabase_flutter` / `shared_preferences` in `pubspec.lock` (not used for JWT; email/password auth).

### LOW

6. **Preview localhost HTTP** — `scripts/serve_preview.sh:13`, `scripts/build_preview.sh:51`.
7. **Info.plist `http` query scheme** — `ios/Runner/Info.plist:56`.
8. **Publishable key duplicated** — e.g. `scripts/build_android_release.sh:9`, `lib/sync/supabase_config.dart:21`.

### OK (selected)

9. **Anon key intentional** — `lib/sync/supabase_config.dart:20-21` (`sb_publishable_…`).
10. **No service_role in tree** — only caution comments (`.env.example:2`).
11. **Cleartext off** — `android/.../network_security_config.xml:4`.
12. **HTTPS API** — `lib/sync/supabase_config.dart:19`.
13. **Secure session storage** — `lib/sync/secure_session_storage.dart:13-18` + wired at `supabase_sync_service.dart:68`.
14. **Minimal Android permissions** — `AndroidManifest.xml:4-5` only.
15. **No iOS sensitive privacy keys** — `Info.plist` (no camera/location/etc.).
16. **Backup hardening** — `AndroidManifest.xml:20-22` + `data_extraction_rules.xml`.
17. **Current tree gitignore for secrets** — `.gitignore:26-70`, `android/.gitignore:12-25`.

---

## Recommended actions (priority)

1. **CRITICAL:** Rotate Android upload keystore; confirm Google Play App Signing; purge `android/signing/sabora-release.*`, `CREDENTIALS.txt`, historical `key.properties` from all refs with `git filter-repo`; force-push; invalidate old key for uploads.
2. **HIGH:** Generate a new keystore with strong random passwords; keep only outside Git / in a secrets manager; never re-commit.
3. **MEDIUM (optional):** Certificate pinning; SQLCipher if threat model requires; override Supabase `pkceAsyncStorage`.
4. **Ops:** Keep repo private **or** accept that only public anon keys + no signing material ever enter Git (history included).
5. **Verify:** Supabase RLS on production (`setup_all.sql` / auth.uid policies) so the public anon key cannot write arbitrary data.
