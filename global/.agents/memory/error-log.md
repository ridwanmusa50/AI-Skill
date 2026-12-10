# Error Log (global, curated)

Cross-project log of hard-won root causes. Append-only. Only add errors the user asks to save, or non-obvious root causes worth remembering across projects.

Format:

```markdown
## [Date] — [Short title]

**Symptom:** [exact error message or behavior]
**Root cause:** [specific, not "fixed it"]
**Fix:** [what changed and why]
**Project:** [name]
**Files:** [paths]
**Tags:** [android, gradle, compose, api, node, etc.]
```

---

<!-- Entries below. Newest first. -->

## 2026-11-23 — Bitbucket SSH host moved to ssh.bitbucket.org

**Symptom:** `fatal: Could not read from remote repository` / Bitbucket message that `bitbucket.org` no longer accepts SSH; host key verification failed for new host.
**Root cause:** Bitbucket Cloud SSH endpoint is now `ssh.bitbucket.org`. Local `~/.ssh/config` still used `HostName bitbucket.org`, and `git@bitbucket.org` remotes did not match `bitbucket-work` / `bitbucket-personal` aliases (fell through to default keys). New host not in `known_hosts`.
**Fix:** Set `HostName ssh.bitbucket.org`; map `Host bitbucket.org bitbucket-work` to work IdentityFile; `ssh-keyscan` `ssh.bitbucket.org` into `known_hosts`.
**Project:** hud-android (applies to any Bitbucket git SSH remote)
**Files:** `~/.ssh/config`, `~/.ssh/known_hosts`
**Tags:** git, ssh, bitbucket, windows

## 2026-11-23 — AAPT strips trailing spaces in strings.xml

**Symptom:** UI showed `Next prayer isAsar` despite resource value `Next prayer is ` (trailing space).
**Root cause:** Android resource compiler (AAPT) strips leading/trailing whitespace from string resources.
**Fix:** Do not put spacing in XML edges; use `%1$s` format args or insert the space in the Compose call site (e.g. `" $name"`). Documented in `AGENTS.md` §3.9.
**Project:** hud-android
**Files:** `hudhudsdk/src/main/res/values/strings.xml`, `hudhudsdk/.../homescreen/SummaryActivitiesScreen.kt`, `AGENTS.md`
**Tags:** android, strings, aapt, compose

## 2026-06-28 — MITM dashboard empty + Trust anchor not found

**Symptom:** Monitored app logcat shows HTTPS requests; Runut dashboard empty in Full API details mode. Later: `SSLHandshakeException: CertPathValidatorException: Trust anchor for certification path not found` and RunutVpn `SSLV3_ALERT_CERTIFICATE_UNKNOWN`.
**Root cause:** (1) Full-details MITM path skipped host-only SNI parser — no Flutter events when handshake failed. (2) Target app does not trust user-installed CA (Android Network Security Config default excludes user anchors unless app opts in).
**Fix:** Emit SNI host-only event when MITM bridge starts (`parser.feed` on ClientHello before `TlsMitmBridge.start`). Document that full decrypt requires app trusting user CAs; use Host name only mode otherwise.
**Project:** runut
**Files:** `RunutVpnService.kt` (`handleHttpsClientData`), `TlsMitmBridge.kt`, `app_strings.dart`
**Tags:** android, vpn, flutter, tls, mitm

## 2026-06-28 — MITM WRONG_VERSION_NUMBER crash on app switch

**Symptom:** `SSLHandshakeException: Unsupported or unrecognized SSL message` / `WRONG_VERSION_NUMBER`; app crash when returning from monitored app.
**Root cause:** TCP retransmissions fed duplicate ClientHello into SSLEngine.
**Fix:** `acceptClientPayload()` dedup in `TcpForwarder`; catch `SSLException` in `TlsMitmBridge.feedClientCiphertext`; update `clientAck` before MITM ServerHello via `forwardClientPayload()`.
**Project:** runut
**Files:** `RunutVpnService.kt`, `TlsMitmBridge.kt`
**Tags:** android, vpn, tls, mitm

## [2026-07-15] � Kotlin sealed interface subtype package restriction

**Symptom:** e: A class can only extend a sealed class or interface declared in the same package. for 18 event data classes in a different subpackage from the sealed interface.

**Root cause:** Kotlin 2.0 sealed types still require subtypes to be in the same package (or compilation unit), even though the documentation says "same module" since 1.5. The error message is misleading.

**Fix:** Move all subtypes to the same package as the sealed interface. Used PowerShell script:
`powershell
Get-ChildItem "...\api\events\*.kt" | ForEach-Object {
     = Get-Content .FullName -Raw
     =  -replace 'package io.x.api.events', 'package io.x.api'
     = .FullName -replace '\\events\\', '\'
    Set-Content -Path  -Value  -NoNewline
    Remove-Item .FullName
}
`
Then update all import lines in dependent files: 'import io.x.api.events.' ? 'import io.x.api.'.

**Project:** noorix-security
**Files:** 
oorix-security-core/src/main/java/io/noorix/security/core/api/{SecurityEvent,RootingEvent,...}.kt
**Tags:** kotlin, sealed, packaging

---

## [2026-07-15] � kxml2 mocked out in Android unit tests

**Symptom:** RuntimeException: Method newInstance in org.xmlpull.v1.XmlPullParserFactory not mocked. or Method android.util.Xml.newPullParser not mocked. in unit tests for XML parsing.

**Root cause:** Android unit tests run on the JVM with Android framework calls mocked (returning null/0 by default). XmlPullParserFactory.newInstance() and ndroid.util.Xml.newPullParser() are static factory methods that throw this exception in unit tests.

**Fix:** Instantiate KXmlParser (the actual implementation kxml2 provides) directly, and add 
et.sf.kxml:kxml2:2.3.0 as an implementation dependency:
`kotlin
import org.kxml2.io.KXmlParser
import org.xmlpull.v1.XmlPullParser
val parser = KXmlParser().apply {
    setFeature(XmlPullParser.FEATURE_PROCESS_NAMESPACES, false)
}
`
Android also bundles kxml2 in the platform, so adding it explicitly is harmless (just 50KB).

**Project:** noorix-security
**Files:** 
oorix-security-config/src/main/java/io/noorix/security/config/parser/ConfigXmlParser.kt, 
oorix-security-config/build.gradle.kts
**Tags:** android, testing, xml, kxml2, robolectric

---

## [2026-07-15] � Gradle plugin Property<T> requires project.objects.property()

**Symptom:** e: Interface 'interface Property<T : Any!>' does not have constructors. when defining al foo: Property<String> = Property(String::class.java).

**Root cause:** Gradle's Property<T> is an interface, not a class. It must be created via the project object factory: project.objects.property(String::class.java).

**Fix:**
`kotlin
open class MyExtension(project: Project) {
    val configFile: Property<String> = project.objects.property(String::class.java)
    val autoBaseline: Property<Boolean> = project.objects.property(Boolean::class.java)
    // ...
}
`

**Project:** noorix-security
**Files:** 
oorix-security-gradle-plugin/src/main/kotlin/io/noorix/security/plugin/NoorixSecurityExtension.kt
**Tags:** gradle, plugin, property, agp

---

## [2026-07-15] � Play Integrity 1.4.0 API uses IntegrityTokenRequest, not StandardIntegrityManager

**Symptom:** Unresolved reference 'setNonce' on StandardIntegrityManager.StandardIntegrityTokenRequest.Builder.

**Root cause:** Play Integrity 1.4.0 has two APIs:
- **Classic** (in IntegrityManager): IntegrityTokenRequest.builder().setNonce().setCloudProjectNumber().build() ? integrityManager.requestIntegrityToken(request) ? esponse.token(). Works.
- **Standard** (in StandardIntegrityManager): multi-step prepare?request flow. The StandardIntegrityTokenRequest.Builder has only setRequestHash and setVerdictOptOut, NOT setNonce or setCloudProjectNumber.

**Fix:** Use the classic API:
`kotlin
val integrityManager = IntegrityManagerFactory.create(context)
val nonce = Base64.encodeToString(SecureRandom().generateSeed(16), Base64.URL_SAFE or Base64.NO_WRAP)
val request = IntegrityTokenRequest.builder()
    .setNonce(nonce)
    .apply { cloudProjectNumber?.let { setCloudProjectNumber(it) } }
    .build()
val response = integrityManager.requestIntegrityToken(request).await() // suspendCancellableCoroutine
val token = response.token()
`

**Project:** noorix-security
**Files:** 
oorix-security-integrity/src/main/java/io/noorix/security/integrity/detectors/PlayIntegrityDetector.kt
**Tags:** android, play-integrity, google-play-services

---

## [2026-07-15] � GitHub SSH push times out on Windows

**Symptom:** git push via git@github.com:... hangs indefinitely (timed out after 5+ minutes).

**Root cause:** SSH agent / key forwarding issue on Windows with the existing ~/.ssh/config setup.

**Fix:** Use HTTPS with a Personal Access Token instead. gh auth login (already done for idwanmusa50 with epo scope) configures this. Switch remote:
`ash
git remote set-url origin https://github.com/ridwanmusa50/noorix-security.git
git push -u origin main
`

**Project:** noorix-security
**Tags:** git, github, windows, ssh
