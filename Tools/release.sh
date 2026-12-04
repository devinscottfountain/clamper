#!/bin/zsh
# Builds a Clamper DMG ready to put on the internet, and adds it to the Sparkle update feed.
#
#   CLAMPER_NOTES=notes.md Tools/release.sh --adhoc
#       Free public release: ad-hoc signed, not notarized. People approve it once on first launch
#       (right-click › Open, or System Settings › Privacy & Security › Open Anyway).
#   CLAMPER_NOTES=notes.md Tools/release.sh
#       Developer ID signed and notarized, so it opens without any warning (needs a
#       "Developer ID Application" certificate, see below).
#   Tools/release.sh --local
#       Same as --adhoc but leaves appcast.xml alone, for testing the packaging only.
#
# Each release:
#   1. Bump MARKETING_VERSION and CURRENT_PROJECT_VERSION for the ClamperApp target (Xcode › target ›
#      General › Identity). Sparkle compares CURRENT_PROJECT_VERSION, so it must go up every release.
#   2. Write what's new as a short Markdown list (it's what the in-app update window shows), then run:
#        CLAMPER_NOTES=notes.md Tools/release.sh --adhoc
#      It makes dist/Clamper-<version>.dmg, signs it for Sparkle, and adds it to appcast.xml.
#   3. Publish the DMG; this also creates the v<version> tag:
#        gh release create v<version> dist/Clamper-<version>.dmg --title "Clamper <version>" --notes "…"
#   4. Only then commit and push appcast.xml. Pushing it is what tells existing copies to update,
#      so the DMG has to be downloadable first.
#
# Sparkle signs updates with an EdDSA key kept in your login Keychain (account "clamper"); its public
# half is SUPublicEDKey in ClamperApp/Info.plist. Back it up (generate_keys --account clamper -x <file>,
# then keep the file somewhere safe and delete it). If it's lost, existing copies can never update again.
#
# Only for Developer ID releases:
#   - A "Developer ID Application" certificate in your keychain (Xcode › Settings › Accounts).
#   - xcrun notarytool store-credentials clamper-notary --apple-id <email> --team-id <team id>
#     (prompts for an app-specific password from account.apple.com)
#
# Environment:
#   SIGN_IDENTITY     codesigning identity (default: "Developer ID Application")
#   NOTARY_PROFILE    notarytool keychain profile (default: clamper-notary)
#   CLAMPER_NOTES     Markdown file with what's new, shown in the update window (required for
#                     public releases; a few "- " bullets is plenty)
set -euo pipefail

ROOT="${0:A:h:h}"
LOCAL=false   # ad-hoc signature, no notarization
PUBLIC=true   # signs the DMG for Sparkle and adds it to appcast.xml
case "${1:-}" in
  --local) LOCAL=true; PUBLIC=false ;;
  --adhoc) LOCAL=true ;;
esac
IDENTITY="${SIGN_IDENTITY:-Developer ID Application}"
PROFILE="${NOTARY_PROFILE:-clamper-notary}"
NOTES="${CLAMPER_NOTES:-}"
REPO_URL="https://github.com/devinscottfountain/clamper"
APP_NAME="ClamperApp"   # the bundle's file name; people see "Clamper"
DIST="$ROOT/dist"

step() { print -P "%F{yellow}==>%f %B$1%b"; }
fail() { print -P "%F{red}error:%f $1"; exit 1; }

# --- Preflight ------------------------------------------------------------------------------------
if ! $LOCAL; then
  security find-identity -v -p codesigning | grep -q "$IDENTITY" \
    || fail "No \"$IDENTITY\" certificate in your keychain. Create one in Xcode › Settings › Accounts › Manage Certificates, or use --adhoc."
  xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1 \
    || fail "No notarytool profile \"$PROFILE\". Run: xcrun notarytool store-credentials $PROFILE"
fi
if $PUBLIC; then
  [[ -f "$NOTES" ]] || fail "Set CLAMPER_NOTES to a Markdown file with what's new. It's shown in the in-app update window."
fi

if $LOCAL; then
  SIGN=(codesign --force --options runtime --sign -)
else
  SIGN=(codesign --force --options runtime --timestamp --sign "$IDENTITY")
fi

# --- Build ----------------------------------------------------------------------------------------
step "Building Clamper (Release)"
cd "$ROOT"
xcodebuild -project ClamperApp.xcodeproj -scheme ClamperApp -configuration Release \
  -derivedDataPath build/release -destination 'generic/platform=macOS' \
  CODE_SIGNING_ALLOWED=NO build -quiet
BUILT="$ROOT/build/release/Build/Products/Release/$APP_NAME.app"
[[ -d "$BUILT" ]] || fail "Release build not found at $BUILT"
SPARKLE_BIN="$ROOT/build/release/SourcePackages/artifacts/sparkle/Sparkle/bin"
[[ -x "$SPARKLE_BIN/sign_update" ]] || fail "Sparkle's tools weren't found at $SPARKLE_BIN"
if $PUBLIC; then
  "$SPARKLE_BIN/generate_keys" --account clamper -p >/dev/null 2>&1 \
    || fail "No Sparkle signing key in your keychain (account \"clamper\"). Restore it with generate_keys --account clamper -f <backup>."
fi

rm -rf "$DIST"
mkdir -p "$DIST"
APP="$DIST/$APP_NAME.app"
ditto "$BUILT" "$APP"
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Contents/Info.plist")
BUILD_NUMBER=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$APP/Contents/Info.plist")
if $PUBLIC && [[ -f "$ROOT/appcast.xml" ]] && grep -q "<sparkle:version>$BUILD_NUMBER</sparkle:version>" "$ROOT/appcast.xml"; then
  fail "appcast.xml already has build $BUILD_NUMBER. Bump CURRENT_PROJECT_VERSION."
fi

# --- Sign: Sparkle first, then the app --------------------------------------------------------------
step "Signing $VERSION ($BUILD_NUMBER) ($([[ $LOCAL == true ]] && echo "ad-hoc" || echo "$IDENTITY"))"
# Clamper isn't sandboxed, so Sparkle installs directly and doesn't need its XPC services.
SPARKLE="$APP/Contents/Frameworks/Sparkle.framework"
rm -rf "$SPARKLE/Versions/B/XPCServices" "$SPARKLE/XPCServices"
"${SIGN[@]}" "$SPARKLE/Versions/B/Autoupdate"
"${SIGN[@]}" "$SPARKLE/Versions/B/Updater.app"
"${SIGN[@]}" "$SPARKLE"
if $LOCAL; then
  "${SIGN[@]}" --entitlements "$ROOT/Tools/adhoc.entitlements" "$APP"
else
  "${SIGN[@]}" "$APP"
fi
codesign --verify --deep --strict --verbose=1 "$APP"

# --- DMG ------------------------------------------------------------------------------------------
step "Making the disk image"
STAGE="$DIST/dmg-stage"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/$APP_NAME.app"
ln -s /Applications "$STAGE/Applications"
DMG="$DIST/Clamper-$VERSION.dmg"
hdiutil create -quiet -volname "Clamper" -srcfolder "$STAGE" -ov -format ULMO "$DMG"
rm -rf "$STAGE"

if $LOCAL; then
  step "Ad-hoc build done: not notarized, so each Mac approves it once on first launch"
else
  codesign --force --timestamp --sign "$IDENTITY" "$DMG"

  step "Notarizing (this usually takes a few minutes)"
  result=$(xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait 2>&1 | tee /dev/stderr)
  grep -q "status: Accepted" <<<"$result" || fail "Notarization was not accepted. See: xcrun notarytool log <submission id> --keychain-profile $PROFILE"

  step "Stapling the ticket"
  xcrun stapler staple "$DMG"
  spctl --assess --type open --context context:primary-signature --verbose "$DMG"
fi

# --- Appcast --------------------------------------------------------------------------------------
if $PUBLIC; then
  step "Signing the update and adding it to appcast.xml"
  SIGNATURE=$("$SPARKLE_BIN/sign_update" --account clamper "$DMG")
  python3 "$ROOT/Tools/appcast.py" "$ROOT/appcast.xml" \
    --version "$VERSION" --build "$BUILD_NUMBER" --notes "$NOTES" --signature "$SIGNATURE" \
    --url "$REPO_URL/releases/download/v$VERSION/Clamper-$VERSION.dmg"
  echo "  Publish the DMG first, then commit and push appcast.xml (see the steps at the top)."
fi

echo
echo "  $DMG"
echo "  sha256 $(shasum -a 256 "$DMG" | cut -d' ' -f1)"
echo "  $(du -h "$DMG" | cut -f1)"
