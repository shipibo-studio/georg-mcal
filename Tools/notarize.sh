#!/bin/bash
#
# Notarizes and staples a Developer ID signed app or disk image.
#
# Usage: Tools/notarize.sh <Georg mcal.app | georg-mcal.dmg> <team-id> <keychain-profile>
#
# The keychain profile is the one created once with
#     xcrun notarytool store-credentials <profile> --apple-id … --team-id …
# so no password or key ever reaches this script, the Makefile or the repository.
#
# An app is checked (Developer ID of <team-id>, hardened runtime, secure timestamp),
# zipped and submitted. A disk image is signed first, because hdiutil cannot sign
# and an unsigned image is assessed as unknown. Either way the ticket is stapled, so
# Gatekeeper can accept the download without asking Apple — offline included.

set -euo pipefail

TARGET="${1:?usage: notarize.sh <app|dmg> <team-id> <keychain-profile>}"
TEAM="${2:?usage: notarize.sh <app|dmg> <team-id> <keychain-profile>}"
PROFILE="${3:?usage: notarize.sh <app|dmg> <team-id> <keychain-profile>}"

[ -e "$TARGET" ] || { echo "nothing at $TARGET" >&2; exit 1; }
[[ "$TEAM" =~ ^[A-Z0-9]{10}$ ]] || { echo "not a team id: $TEAM" >&2; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Looked up by team rather than spelled out by name: the name carries the account
# holder's accents, and a Unicode normalisation mismatch would fail the match.
identity() {
    local hits
    hits="$(security find-identity -v -p codesigning \
        | grep "\"Developer ID Application: .* ($TEAM)\"" | awk '{print $2}' || true)"
    [ "$(printf '%s\n' "$hits" | grep -c .)" -eq 1 ] || {
        echo "expected exactly one Developer ID Application identity for $TEAM" >&2
        exit 1
    }
    printf '%s' "$hits"
}

check_app_signature() {
    local info
    codesign --verify --deep --strict "$TARGET" \
        || { echo "invalid signature on $TARGET" >&2; exit 1; }
    info="$(codesign -dvv "$TARGET" 2>&1)"
    grep -q "^Authority=Developer ID Application: .* ($TEAM)$" <<<"$info" \
        || { echo "$TARGET is not signed with a Developer ID of $TEAM" >&2; exit 1; }
    grep -q "^TeamIdentifier=$TEAM$" <<<"$info" \
        || { echo "$TARGET has the wrong team identifier" >&2; exit 1; }
    # The app and any helper inside it: Apple rejects nested code
    # without the runtime or a timestamp as firmly as the app itself.
    local code
    for code in "$TARGET" "$TARGET"/Contents/Helpers/*; do
        [ -e "$code" ] || continue
        info="$(codesign -dvv "$code" 2>&1)"
        grep -q "^TeamIdentifier=$TEAM$" <<<"$info" \
            || { echo "$code has the wrong team identifier" >&2; exit 1; }
        grep -q "flags=.*runtime" <<<"$info" \
            || { echo "$code lacks the hardened runtime; notarization would reject it" >&2; exit 1; }
        grep -q "^Timestamp=" <<<"$info" \
            || { echo "$code lacks a secure timestamp; notarization would reject it" >&2; exit 1; }
        # A debuggable build is rejected by Apple; better to learn it before the upload.
        if codesign -d --entitlements - --xml "$code" 2>/dev/null | grep -q "get-task-allow"; then
            echo "$code carries get-task-allow; build with CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO" >&2
            exit 1
        fi
    done
}

submit() {
    local file="$1" result status id
    echo "submitting $(basename "$file") (this waits for Apple, usually a few minutes)…"
    result="$WORK/result.json"
    # notarytool exits 0 on Invalid as well; the verdict is in the status field.
    xcrun notarytool submit "$file" --keychain-profile "$PROFILE" --wait \
        --output-format json >"$result"
    status="$(plutil -extract status raw -o - "$result")"
    id="$(plutil -extract id raw -o - "$result")"
    if [ "$status" != "Accepted" ]; then
        echo "notarization $status (submission $id). Apple's log:" >&2
        xcrun notarytool log "$id" --keychain-profile "$PROFILE" >&2 || true
        exit 1
    fi
    echo "  accepted (submission $id)"
}

case "$TARGET" in
    *.app|*.app/)
        TARGET="${TARGET%/}"
        check_app_signature
        ditto -c -k --keepParent "$TARGET" "$WORK/upload.zip"
        submit "$WORK/upload.zip"
        xcrun stapler staple -q "$TARGET"
        xcrun stapler validate -q "$TARGET"
        spctl --assess --type execute "$TARGET" \
            || { echo "Gatekeeper still rejects $TARGET" >&2; exit 1; }
        echo "  ok      Gatekeeper accepts $(basename "$TARGET")"
        ;;
    *.dmg)
        # Assigned first: a failure inside "$(…)" used as an argument would be ignored.
        SIGNER="$(identity)"
        codesign --force --sign "$SIGNER" --timestamp "$TARGET"
        submit "$TARGET"
        xcrun stapler staple -q "$TARGET"
        xcrun stapler validate -q "$TARGET"
        spctl --assess --type open --context context:primary-signature "$TARGET" \
            || { echo "Gatekeeper still rejects $TARGET" >&2; exit 1; }
        echo "  ok      Gatekeeper accepts $(basename "$TARGET")"
        ;;
    *)
        echo "expected a .app or a .dmg: $TARGET" >&2
        exit 1
        ;;
esac
