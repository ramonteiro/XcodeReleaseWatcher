#!/bin/bash
#
# Build xcReleaseWatcher and install it into /Applications.
#
#   ./scripts/release.sh 1.1   bump the marketing version to 1.1 and tag v1.1
#   ./scripts/release.sh       reinstall the current version, build number only
#
# The build always lands outside the repo. Running the app from a build
# directory is what made it die silently: rebuilding deletes the bundle out
# from under the running process and macOS kills it without a crash report.
#
# Env overrides: SIGN_ID, ALLOW_BRANCH=1

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$REPO_ROOT/xcReleaseWatcher/xcReleaseWatcher.xcodeproj"
PBXPROJ="$PROJECT/project.pbxproj"
SCHEME="xcReleaseWatcher"
BUNDLE_ID="com.ramonteiro.xcReleaseWatcher"
INSTALLED="/Applications/xcReleaseWatcher.app"
EXECUTABLE="$INSTALLED/Contents/MacOS/xcReleaseWatcher"
DD="$HOME/Library/Caches/$BUNDLE_ID/dd"
SIGN_ID="${SIGN_ID:-Developer ID Application}"
TEAM_ID="L2CXY69P7P"
LOG="$(mktemp -t xcrw-release)"

trap 'rm -f "$LOG"' EXIT

step() { printf '\e[1m▸\e[0m %-30s' "$1"; }
ok()   { printf '\e[32m%s\e[0m\n' "$1"; }
die()  { printf '\e[31mfailed\e[0m\n\n\e[31m%s\e[0m\n' "$1" >&2; exit 1; }

# Dump the tail of the xcodebuild log, then abort.
die_with_log() {
    printf '\e[31mfailed\e[0m\n\n' >&2
    tail -30 "$LOG" >&2
    printf '\n\e[31m%s\e[0m\n' "$1" >&2
    exit 1
}

# ---------------------------------------------------------------- guards ----
# Everything that can abort runs before the first mutation, so a failed
# release never leaves a half-applied version bump behind.

cd "$REPO_ROOT"

VERSION="${1:-}"
if [[ -n "$VERSION" && ! "$VERSION" =~ ^[0-9]+(\.[0-9]+)*$ ]]; then
    die "Version must look like 1.1 or 1.2.3, got: $VERSION"
fi

step "checking working tree"
BRANCH="$(git rev-parse --abbrev-ref HEAD)"
git diff --quiet && git diff --cached --quiet \
    || die "Working tree is dirty. Commit or stash first, so the version bump commit contains only the bump."
if [[ "$BRANCH" != "main" && "${ALLOW_BRANCH:-}" != "1" ]]; then
    die "On branch '$BRANCH', not main. Re-run with ALLOW_BRANCH=1 to release anyway."
fi
ok "clean ($BRANCH)"

step "checking signing identity"
# Capture first, then match. Piping straight into `grep -q` makes grep exit on
# the first hit, the producer take SIGPIPE, and `pipefail` report the failure.
IDENTITIES="$(security find-identity -v -p codesigning 2>/dev/null)"
grep -qF "$SIGN_ID" <<<"$IDENTITIES" \
    || die "No codesigning identity matching '$SIGN_ID'. Available:
$(sed 's/^/  /' <<<"$IDENTITIES")"
ok "$SIGN_ID"

if [[ -n "$VERSION" ]] && git rev-parse -q --verify "refs/tags/v$VERSION" >/dev/null; then
    die "Tag v$VERSION already exists."
fi

# --------------------------------------------------------------- version ----
# agvtool needs VERSIONING_SYSTEM = apple-generic, which this project does not
# set, so rewrite the pbxproj directly. Both keys appear four times (app and
# test target, Debug and Release); all four stay in sync.

step "bumping version"
CURRENT_MARKETING="$(xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
    -showBuildSettings 2>/dev/null | awk '/ MARKETING_VERSION = /{print $3}')"
CURRENT_BUILD="$(xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
    -showBuildSettings 2>/dev/null | awk '/ CURRENT_PROJECT_VERSION = /{print $3}')"
[[ -n "$CURRENT_MARKETING" && -n "$CURRENT_BUILD" ]] || die "Could not read current version from the project."

NEW_BUILD=$(( CURRENT_BUILD + 1 ))
NEW_MARKETING="${VERSION:-$CURRENT_MARKETING}"

sed -i '' "s/CURRENT_PROJECT_VERSION = .*;/CURRENT_PROJECT_VERSION = $NEW_BUILD;/" "$PBXPROJ"
if [[ -n "$VERSION" ]]; then
    sed -i '' "s/MARKETING_VERSION = .*;/MARKETING_VERSION = $NEW_MARKETING;/" "$PBXPROJ"
fi

# Undo the bump if anything downstream fails, so a broken build leaves no trace.
restore_pbxproj() { git checkout -- "$PBXPROJ" 2>/dev/null || true; }
trap 'restore_pbxproj; rm -f "$LOG"' EXIT

if [[ -n "$VERSION" ]]; then
    ok "$CURRENT_MARKETING → $NEW_MARKETING (build $CURRENT_BUILD → $NEW_BUILD)"
else
    ok "$NEW_MARKETING (build $CURRENT_BUILD → $NEW_BUILD)"
fi

# ----------------------------------------------------------------- build ----

step "running tests"
xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Debug \
    -derivedDataPath "$DD-test" test >"$LOG" 2>&1 \
    || die_with_log "Tests failed. Version bump reverted."
TEST_COUNT="$(grep -oE 'Test run with [0-9]+ tests' "$LOG" | tail -1 | grep -oE '[0-9]+' || echo '?')"
ok "$TEST_COUNT passed"

step "building Release"
xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
    -derivedDataPath "$DD" \
    CODE_SIGN_STYLE=Manual \
    CODE_SIGN_IDENTITY="$SIGN_ID" \
    DEVELOPMENT_TEAM="$TEAM_ID" \
    PROVISIONING_PROFILE_SPECIFIER="" \
    OTHER_CODE_SIGN_FLAGS="--timestamp" \
    build >"$LOG" 2>&1 \
    || die_with_log "Build failed. Version bump reverted."

BUILT="$DD/Build/Products/Release/xcReleaseWatcher.app"
[[ -d "$BUILT" ]] || die_with_log "Build reported success but $BUILT is missing."
ok "Developer ID, timestamped"

# The build succeeded, so the bump is worth keeping from here on.
trap 'rm -f "$LOG"' EXIT

# --------------------------------------------------------------- install ----

step "quitting running instance"
if OLD_PID="$(pgrep -f "$EXECUTABLE")"; then
    kill "$OLD_PID" 2>/dev/null || true
    for _ in $(seq 20); do
        kill -0 "$OLD_PID" 2>/dev/null || break
        sleep 0.25
    done
    kill -0 "$OLD_PID" 2>/dev/null && kill -9 "$OLD_PID" 2>/dev/null || true
    ok "pid $OLD_PID"
else
    ok "not running"
fi

step "installing to /Applications"
rm -rf "$INSTALLED"
cp -R "$BUILT" /Applications/
ok "ok"

step "relaunching"
open -a "$INSTALLED"
NEW_PID=""
for _ in $(seq 20); do
    NEW_PID="$(pgrep -f "$EXECUTABLE" || true)"
    [[ -n "$NEW_PID" ]] && break
    sleep 0.25
done
[[ -n "$NEW_PID" ]] || die "App did not start. Try: open -a $INSTALLED"
ok "pid $NEW_PID"

# ---------------------------------------------------------------- verify ----

step "verifying signature"
codesign --verify --strict "$INSTALLED" 2>/dev/null || die "Signature does not verify."
SIG_INFO="$(codesign -dv --verbose=2 "$INSTALLED" 2>&1)"
grep -q "Authority=Developer ID" <<<"$SIG_INFO" \
    || die "Not signed with a Developer ID authority:
$(grep '^Authority=' <<<"$SIG_INFO" | sed 's/^/  /')"
grep -q "^Timestamp=" <<<"$SIG_INFO" \
    || die "Signature has no secure timestamp; it will stop verifying when the certificate expires."
ok "valid"

# The regression check for the bug this script exists to prevent: the login
# item must point at /Applications, never at a build directory. SMAppService
# rewrites this record itself on launch, so this normally just confirms.
step "verifying login item"
BTM_URL="$(sfltool dumpbtm 2>/dev/null \
    | awk -v id="$BUNDLE_ID" '/URL: /{u=$2} /Bundle Identifier: /{if ($3 == id) print u}' \
    | tail -1)"
if [[ -z "$BTM_URL" ]]; then
    ok "not registered (enable Start at Login in the menu)"
elif [[ "$BTM_URL" == "file://$INSTALLED/" ]]; then
    ok "$BTM_URL"
else
    die "Login item points at $BTM_URL, not $INSTALLED.
Toggle Start at Login off and on from the menu to re-register it."
fi

# ---------------------------------------------------------------- commit ----

step "committing bump"
git add "$PBXPROJ"
git commit -q -m "chore: release v$NEW_MARKETING (build $NEW_BUILD)

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KDe4xySbCiVrKPcgo2aYyk"
TAG_NOTE=""
if [[ -n "$VERSION" ]]; then
    git tag "v$NEW_MARKETING"
    TAG_NOTE=" + tag v$NEW_MARKETING"
fi
ok "$(git rev-parse --short HEAD)$TAG_NOTE"

SHORT="$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$INSTALLED/Contents/Info.plist")"
BUILD="$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "$INSTALLED/Contents/Info.plist")"
printf '\n\e[1;32mInstalled %s (build %s)\e[0m\n' "$SHORT" "$BUILD"
printf 'Push when ready:  \e[1mgit push --follow-tags\e[0m\n'
