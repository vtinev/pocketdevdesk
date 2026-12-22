/// Must equal the pocketd the APK bundles and the version in pubspec.yaml and pocketd/Cargo.toml.
/// release-please bumps this line; `tool/check-version.sh` and a test fail if they disagree.
const appVersion = '0.21.0'; // x-release-please-version

/// `pre.N` in a pre-release build (`--dart-define=PRERELEASE=pre.N`), else empty.
const _prerelease = String.fromEnvironment('PRERELEASE');

/// What this build is: `appVersion`, or `appVersion-pre.N` for a pre-release.
const appRelease = _prerelease == '' ? appVersion : '$appVersion-$_prerelease';
