# Stable Android updates

Use the **IronTide-Android-release** artifact to install updates. It contains
`IronTide-Release.apk`. The workflow produces this artifact from trusted
`main` pushes or manual runs on `main` only, and checks the finished APK against
the configured signing certificate's SHA-256 fingerprint before uploading it.
The **IronTide-Android-debug** artifact is still available for testing; it does
not use this identity.

## One-time setup (repository owner or trusted collaborator)

Do this on a trusted computer with JDK 17 and authenticated GitHub CLI (or set
the same names under **Settings → Secrets and variables → Actions**). First,
back up the release key and its password somewhere private and separate. Never
commit the key or its password, share either in chat, or place either in a
build artifact. Limit repository write access and require review for workflow
changes; a trusted workflow that runs with release secrets can use them.

Use an **existing release key** if you already have one for this package. For
the first stable build only, create a new key in a private directory outside
the repository. Use a strong password and respond to prompts on your computer:

```sh
umask 077
keytool -genkeypair -storetype PKCS12 -keystore irontide-release.p12 \
  -alias irontide -keyalg RSA -keysize 3072 -validity 10000 \
  -dname 'CN=Iron Tide Android Release'
```

From that private directory, set these three **repository secrets**:

```sh
base64 < irontide-release.p12 | tr -d '\r\n' |
  gh secret set IRONTIDE_ANDROID_KEYSTORE_B64 --repo Brilord/IronTide-Godot
printf '%s' irontide | gh secret set IRONTIDE_ANDROID_KEY_ALIAS --repo Brilord/IronTide-Godot
gh secret set IRONTIDE_ANDROID_KEY_PASSWORD --repo Brilord/IronTide-Godot
```

The last command prompts for the same password you supplied to `keytool`. Use
your actual alias if it differs from `irontide`. For PKCS12, use the same
password for the keystore and its key. The SHA-256 certificate fingerprint is
public information. To get it without printing your signing key, enter the
password when `keytool` prompts and run:

```sh
keytool -list -v -keystore irontide-release.p12 -alias irontide
```

Copy the value labeled **SHA256** into a **repository variable** named
`IRONTIDE_ANDROID_CERT_SHA256` (colons are allowed). That public pin is required
so a changed signing key cannot silently produce an incompatible update.
Run the **Godot smoke tests and Android APKs** workflow on `main` and download
the release artifact. If none of the four values are set, the release build
is explicitly skipped; partial settings fail the release step without
relabeling the debug APK as a release. Do not change the pin simply to clear a
build error: investigate the cause first.

## Updating without losing your save

To try a build without replacing an existing install, use **IronTide-Android-preview**. It installs as **Iron Tide Preview**, uses a separate Android package, and starts with separate storage. The workflow verifies the preview package ID in the actual APK. Preview APKs use disposable test keys, not the release identity. Export a save code before replacing a preview that contains progress you want to keep.

- Android updates require the same application ID and signing certificate
  as the installed app. For future versions, keep the existing Android
  package identity and the **same release signing key**, and increment
  `version/code` in `export_presets.cfg`. Verify and install the release APK
  over the old release without uninstalling it.
- Previous CI debug builds generated a fresh debug signing key on each runner.
  A release signed with a new key **cannot** update one of those debug builds
  in place. Another debug artifact generally cannot update it either.
- If Android rejects the first release as incompatible, **do not uninstall
  the old app until you have a verified copy of the save and a way to restore
  it**. If the installed build cannot export that save, keep it installed
  rather than assuming Android backups will survive the transition.
- This workflow does not publish a GitHub Release, upload to a store, or
  migrate any existing installs automatically.

References: [Godot Android export](https://docs.godotengine.org/en/4.3/tutorials/export/exporting_for_android.html),
[GitHub Actions repository secrets](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets).
