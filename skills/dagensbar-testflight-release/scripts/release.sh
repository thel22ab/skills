#!/bin/zsh
set -euo pipefail
SECONDS=0
RELEASE_START=$SECONDS

typeset -a phase_labels phase_seconds phase_states
phase_labels=(
  'Build setup'
  'Archive'
  'Export'
  'Signature check'
  'Apple upload'
  'Apple verification'
  'Release notes'
  'Testing group verification'
)
phase_seconds=(0 0 0 0 0 0 0 0)
phase_states=('not run' 'not run' 'not run' 'not run' 'not run' 'not run' 'not run' 'not run')
report_timing=false
ASC_TOOL=""
EXPORT_OPTIONS=""
NOTES_FILE_TMP=""
ACTIVE_STAGE=0
ACTIVE_STAGE_START=0

format_duration() {
  local total=$1
  local minutes=$(( total / 60 ))
  local seconds=$(( total % 60 ))
  if (( minutes > 0 )); then
    local minute_word=minutes
    (( minutes == 1 )) && minute_word=minute
    local second_word=seconds
    (( seconds == 1 )) && second_word=second
    print -r -- "${minutes} ${minute_word} ${seconds} ${second_word}"
  else
    local second_word=seconds
    (( seconds == 1 )) && second_word=second
    print -r -- "${seconds} ${second_word}"
  fi
}

print_timing_report() {
  [[ "$report_timing" == true ]] || return 0
  print ""
  print "Time taken for release:"
  local index rendered
  for index in {1..8}; do
    if [[ "${phase_states[$index]}" == 'not run' ]]; then
      rendered='not run'
    else
      rendered="$(format_duration "${phase_seconds[$index]}")"
      [[ "${phase_states[$index]}" != failed ]] || rendered+=' (failed)'
    fi
    print -r -- "${index}. ${phase_labels[$index]}: ${rendered}"
  done
  print "Total: $(format_duration "$(( SECONDS - RELEASE_START ))")"
}

start_phase() {
  ACTIVE_STAGE=$1
  ACTIVE_STAGE_START=$SECONDS
  phase_states[$ACTIVE_STAGE]=running
}

finish_phase() {
  phase_seconds[$ACTIVE_STAGE]=$(( SECONDS - ACTIVE_STAGE_START ))
  if (( $1 == 0 )); then
    phase_states[$ACTIVE_STAGE]=done
  else
    phase_states[$ACTIVE_STAGE]=failed
  fi
  ACTIVE_STAGE=0
}

run_phase() {
  start_phase "$1"
  shift
  local phase_exit_code=0
  if "$@"; then
    phase_exit_code=0
  else
    phase_exit_code=$?
  fi
  finish_phase "$phase_exit_code"
  if (( phase_exit_code != 0 )); then exit "$phase_exit_code"; fi
}

on_exit() {
  local release_exit_code=$?
  if (( ACTIVE_STAGE > 0 )); then finish_phase "$release_exit_code"; fi
  [[ -z "$ASC_TOOL" ]] || rm -f "$ASC_TOOL"
  [[ -z "$EXPORT_OPTIONS" ]] || rm -f "$EXPORT_OPTIONS"
  [[ -z "$NOTES_FILE_TMP" ]] || rm -f "$NOTES_FILE_TMP"
  print_timing_report
  return "$release_exit_code"
}
trap on_exit EXIT

usage() {
  print -u2 "Usage: $0 [--dry-run|--release|--status] [--allow-dirty] [--notes <text> | --notes-file <path>] [--notes-locale <locale>]"
}

MODE="dry-run"
ALLOW_DIRTY=false
NOTES_ARG=""
NOTES_ARG_SET=false
NOTES_FILE_ARG=""
NOTES_LOCALE="${ASC_NOTES_LOCALE:-}"
while (( $# > 0 )); do
  case "$1" in
    --release) MODE="release" ;;
    --dry-run) MODE="dry-run" ;;
    --status) MODE="status" ;;
    --allow-dirty) ALLOW_DIRTY=true ;;
    --notes)
      (( $# >= 2 )) || { usage; exit 64; }
      NOTES_ARG="$2"
      NOTES_ARG_SET=true
      shift
      ;;
    --notes=*)
      NOTES_ARG="${1#--notes=}"
      NOTES_ARG_SET=true
      ;;
    --notes-file)
      (( $# >= 2 )) || { usage; exit 64; }
      NOTES_FILE_ARG="$2"
      shift
      ;;
    --notes-file=*)
      NOTES_FILE_ARG="${1#--notes-file=}"
      ;;
    --notes-locale)
      (( $# >= 2 )) || { usage; exit 64; }
      NOTES_LOCALE="$2"
      shift
      ;;
    --notes-locale=*)
      NOTES_LOCALE="${1#--notes-locale=}"
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage
      exit 64
      ;;
  esac
  shift
done

if [[ "$NOTES_ARG_SET" == true && -n "$NOTES_FILE_ARG" ]]; then
  print -u2 "Pass either --notes or --notes-file, not both."
  exit 64
fi

if [[ "$MODE" == "release" ]]; then
  report_timing=true
  start_phase 1
fi

ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
cd "$ROOT"

SPEC="ios/project.yml"
PROJECT="ios/DagensBar.xcodeproj"
SCHEME="DagensBar"
APP_NAME="DagensBar.app"

[[ -f "$SPEC" ]] || { print -u2 "Dagens Bar iOS project spec not found: $ROOT/$SPEC"; exit 1; }

if [[ "$MODE" == "release" && "$ALLOW_DIRTY" != true && -n "$(git status --porcelain)" ]]; then
  print -u2 "Checkout is dirty. Commit/stash changes, or re-run with --allow-dirty when explicitly authorized."
  exit 1
fi

NOTES_CHAR_COUNT=0
if [[ "$MODE" != "status" ]]; then
  NOTES_FILE_TMP="$(mktemp -t dagensbar-notes).txt"
  RAW_NOTES=""
  if [[ "$NOTES_ARG_SET" == true ]]; then
    RAW_NOTES="$NOTES_ARG"
  elif [[ -n "$NOTES_FILE_ARG" ]]; then
    [[ -f "$NOTES_FILE_ARG" ]] || { print -u2 "Release notes file not found: $NOTES_FILE_ARG"; exit 1; }
    RAW_NOTES="$(cat "$NOTES_FILE_ARG")"
  elif [[ -n "${ASC_RELEASE_NOTES:-}" ]]; then
    RAW_NOTES="$ASC_RELEASE_NOTES"
  fi
  NOTES_CHAR_COUNT="$(RAW_NOTES="$RAW_NOTES" python3 - "$NOTES_FILE_TMP" <<'PY'
import os, sys
from pathlib import Path
text = os.environ.get("RAW_NOTES", "").strip()
if len(text) > 4000:
    raise SystemExit(f"Release notes are too long ({len(text)} chars; TestFlight maximum is 4000).")
Path(sys.argv[1]).write_text(text, encoding="utf-8")
print(len(text))
PY
  )"
  if [[ "$MODE" == "release" && "$NOTES_CHAR_COUNT" -eq 0 ]]; then
    print -u2 "Release notes are required for TestFlight releases. Pass --notes \"<text>\", --notes-file <path>, or set ASC_RELEASE_NOTES."
    exit 1
  fi
fi

KEY_ID="${ASC_KEY_ID:?Set ASC_KEY_ID to your App Store Connect API Key ID}"
ISSUER_ID="${ASC_ISSUER_ID:?Set ASC_ISSUER_ID to your App Store Connect Issuer ID}"
KEY_PATH="${ASC_KEY_PATH:-$HOME/.appstoreconnect/private_keys/AuthKey_${KEY_ID}.p8}"
BUNDLE_ID="${ASC_BUNDLE_ID:-dk.dagensbar.app}"
APP_ID="${ASC_APP_ID:-}"
TEAM_ID="${ASC_TEAM_ID:?Set ASC_TEAM_ID to your Apple Developer Team ID}"
GROUP_NAME="${ASC_BETA_GROUP:-Testing}"
DISTRIBUTION_PROFILE="${ASC_DISTRIBUTION_PROFILE:-Dagens Bar App Store Universal Links}"

xml_escape() {
  print -r -- "$1" | sed -e 's/\&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

[[ -f "$KEY_PATH" ]] || { print -u2 "App Store Connect API key not found: $KEY_PATH"; exit 1; }

ASC_TOOL="$(mktemp -t dagensbar-asc).py"
EXPORT_OPTIONS="$(mktemp -t dagensbar-export).plist"

cat > "$ASC_TOOL" <<'PY'
import base64
import json
import re
import ssl
import sys
import time
import certifi
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.asymmetric.utils import decode_dss_signature
from urllib.error import HTTPError
from urllib.request import Request, urlopen

key_id, issuer, key_path, bundle_id, app_id, cmd = sys.argv[1:7]
extra = sys.argv[7:]


def format_http_error(error: HTTPError, path: str) -> str:
    raw = error.read().decode("utf-8", errors="replace")
    try:
        payload = json.loads(raw)
        first = (payload.get("errors") or [{}])[0]
        code = first.get("code", "")
        title = first.get("title", "")
        detail = first.get("detail", "")
        if code == "FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED":
            return (
                "App Store Connect blocked the API request (403: required agreement missing or expired).\n"
                "Accept the pending agreement at https://appstoreconnect.apple.com/business (and https://developer.apple.com/account if prompted) and retry."
            )
        return f"App Store Connect API error {error.code} on {path}: {code} — {title} ({detail})"
    except Exception:
        return f"App Store Connect API error {error.code} on {path}: {raw[:300]}"


def api(method: str, path: str, body=None):
    b64 = lambda x: base64.urlsafe_b64encode(
        json.dumps(x, separators=(",", ":")).encode()
    ).rstrip(b"=")
    header = b64({"alg": "ES256", "kid": key_id, "typ": "JWT"})
    payload = b64(
        {
            "iss": issuer,
            "iat": int(time.time()),
            "exp": int(time.time()) + 900,
            "aud": "appstoreconnect-v1",
        }
    )
    key = serialization.load_pem_private_key(open(key_path, "rb").read(), password=None)
    r, s = decode_dss_signature(
        key.sign(header + b"." + payload, ec.ECDSA(hashes.SHA256()))
    )
    sig = base64.urlsafe_b64encode(
        r.to_bytes(32, "big") + s.to_bytes(32, "big")
    ).rstrip(b"=")
    token = (header + b"." + payload + b"." + sig).decode()
    data = json.dumps(body).encode() if body is not None else None
    headers = {"Authorization": "Bearer " + token}
    if body is not None:
        headers["Content-Type"] = "application/json"
    req = Request(
        "https://api.appstoreconnect.apple.com/v1/" + path,
        data=data,
        headers=headers,
        method=method,
    )
    try:
        with urlopen(req, context=ssl.create_default_context(cafile=certifi.where())) as resp:
            raw = resp.read()
            return json.loads(raw) if raw else None
    except HTTPError as error:
        if cmd == "approved" and error.code == 403 and path.startswith("appStoreVersions"):
            raise
        raise SystemExit(format_http_error(error, path))


def resolve_app_id() -> str:
    if app_id:
        return app_id
    res = api("GET", f"apps?filter[bundleId]={bundle_id}&limit=5")
    matches = res.get("data", [])
    if not matches:
        raise SystemExit(
            f"No App Store Connect app found for bundle ID '{bundle_id}'.\n"
            f"Create the app in App Store Connect (Apps -> New App -> Bundle ID {bundle_id}), "
            f"or set ASC_APP_ID explicitly."
        )
    return matches[0]["id"]


def builds(resolved_id: str):
    return api("GET", f"builds?filter[app]={resolved_id}&sort=-uploadedDate&limit=200")["data"]


def version_parts(value: str):
    if not re.fullmatch(r"\d+(?:\.\d+){0,2}", value):
        raise SystemExit(f"Unsupported app version: {value}")
    return tuple(int(part) for part in (value.split(".") + ["0", "0"])[:3])


resolved_id = resolve_app_id()

if cmd == "resolve":
    print(resolved_id)
elif cmd == "primary-locale":
    info = api("GET", f"apps/{resolved_id}?fields[apps]=primaryLocale")
    print(info["data"]["attributes"].get("primaryLocale") or "da")
elif cmd == "status":
    recent = builds(resolved_id)[:5]
    groups = api("GET", f"betaGroups?filter[app]={resolved_id}")["data"]
    summary = {
        "appId": resolved_id,
        "bundleId": bundle_id,
        "recentBuilds": [
            {
                "build": b["attributes"].get("version"),
                "state": b["attributes"].get("processingState"),
                "uploadedDate": b["attributes"].get("uploadedDate"),
            }
            for b in recent
        ],
        "internalGroups": [
            {
                "name": g["attributes"].get("name"),
                "hasAccessToAllBuilds": g["attributes"].get("hasAccessToAllBuilds"),
            }
            for g in groups
            if g["attributes"].get("isInternalGroup")
        ],
    }
    print(json.dumps(summary, indent=2))
elif cmd == "next":
    nums = [
        int(b["attributes"]["version"])
        for b in builds(resolved_id)
        if b["attributes"].get("version", "").isdigit()
    ]
    print(max(nums, default=0))
elif cmd == "approved":
    states = {
        "ACCEPTED",
        "PENDING_APPLE_RELEASE",
        "PENDING_DEVELOPER_RELEASE",
        "PROCESSING_FOR_DISTRIBUTION",
        "READY_FOR_DISTRIBUTION",
        "REPLACED_WITH_NEW_VERSION",
    }
    approved = []
    try:
        versions = api(
            "GET", f"appStoreVersions?filter[app]={resolved_id}&filter[platform]=IOS&limit=200"
        )["data"]
        approved = [
            v["attributes"]["versionString"]
            for v in versions
            if v["attributes"].get("appVersionState") in states
        ]
    except HTTPError as error:
        if error.code != 403:
            raise SystemExit(format_http_error(error, "appStoreVersions"))
        for country in ("dk", "us"):
            url = f"https://itunes.apple.com/lookup?id={resolved_id}&country={country}"
            data = json.load(
                urlopen(url, context=ssl.create_default_context(cafile=certifi.where()))
            )
            approved.extend(v["version"] for v in data.get("results", []) if v.get("version"))
    print(max(approved, key=version_parts) if approved else "none")
elif cmd == "wait":
    wanted = extra[0]
    deadline = time.time() + 1800
    while time.time() < deadline:
        b = next((x for x in builds(resolved_id) if x["attributes"].get("version") == wanted), None)
        if b:
            state = b["attributes"].get("processingState")
            print(json.dumps({"id": b["id"], "build": wanted, "state": state}), flush=True)
            if state == "VALID":
                sys.exit(0)
            if state in {"FAILED", "INVALID"}:
                sys.exit(2)
        time.sleep(20)
    raise SystemExit("Timed out waiting for App Store Connect processing")
elif cmd == "notes":
    wanted, locale, notes_path = extra[0], extra[1], extra[2]
    notes_text = open(notes_path, "r", encoding="utf-8").read().strip()
    if not notes_text:
        raise SystemExit("Release notes cannot be empty.")
    if len(notes_text) > 4000:
        raise SystemExit(f"Release notes exceed 4000 characters ({len(notes_text)}).")
    b = next((x for x in builds(resolved_id) if x["attributes"].get("version") == wanted), None)
    if not b:
        raise SystemExit(f"Uploaded build {wanted} was not found in App Store Connect")
    build_id = b["id"]
    locs = api("GET", f"builds/{build_id}/betaBuildLocalizations?limit=50")["data"]
    existing = next((x for x in locs if x["attributes"].get("locale") == locale), None)
    if existing:
        api(
            "PATCH",
            f"betaBuildLocalizations/{existing['id']}",
            {
                "data": {
                    "type": "betaBuildLocalizations",
                    "id": existing["id"],
                    "attributes": {"whatsNew": notes_text},
                }
            },
        )
    else:
        api(
            "POST",
            "betaBuildLocalizations",
            {
                "data": {
                    "type": "betaBuildLocalizations",
                    "attributes": {"locale": locale, "whatsNew": notes_text},
                    "relationships": {
                        "build": {"data": {"type": "builds", "id": build_id}}
                    },
                }
            },
        )
    locs = api("GET", f"builds/{build_id}/betaBuildLocalizations?limit=50")["data"]
    saved = next((x for x in locs if x["attributes"].get("locale") == locale), None)
    if not saved or (saved["attributes"].get("whatsNew") or "").strip() != notes_text:
        raise SystemExit(f"Release notes for build {wanted} ({locale}) could not be verified in App Store Connect.")
    print(json.dumps({"build": build_id, "locale": locale, "chars": len(notes_text), "verified": True}))
elif cmd == "group":
    wanted, group_name = extra[0], extra[1]
    b = next((x for x in builds(resolved_id) if x["attributes"].get("version") == wanted), None)
    if not b:
        raise SystemExit(f"Uploaded build {wanted} was not found in App Store Connect")
    all_groups = api("GET", f"betaGroups?filter[app]={resolved_id}")["data"]
    internal_groups = [g for g in all_groups if g["attributes"].get("isInternalGroup")]
    g = next((x for x in internal_groups if x["attributes"].get("name") == group_name), None)
    if not g:
        g = next((x for x in internal_groups if x["attributes"].get("hasAccessToAllBuilds")), None)
    if not g:
        names = [x["attributes"].get("name") for x in internal_groups]
        raise SystemExit(
            f"Internal beta group '{group_name}' not found (available internal groups: {names}). "
            f"Build {wanted} is VALID in TestFlight; create an internal group in App Store Connect to distribute it."
        )
    actual_name = g["attributes"].get("name")
    if g["attributes"].get("hasAccessToAllBuilds"):
        print(json.dumps({"build": b["id"], "group": actual_name, "member": True, "autoAllBuilds": True}))
        sys.exit(0)
    members = api("GET", f"betaGroups/{g['id']}/builds?limit=200")["data"]
    if not any(x["id"] == b["id"] for x in members):
        api("POST", f"betaGroups/{g['id']}/relationships/builds", {"data": [{"type": "builds", "id": b["id"]}]})
    members = api("GET", f"betaGroups/{g['id']}/builds?limit=200")["data"]
    if not any(x["id"] == b["id"] for x in members):
        raise SystemExit(f"Build {wanted} could not be verified in beta group '{actual_name}'")
    print(json.dumps({"build": b["id"], "group": actual_name, "member": True, "autoAllBuilds": False}))
else:
    raise SystemExit(f"Unknown command: {cmd}")
PY

asc() {
  python3 "$ASC_TOOL" "$KEY_ID" "$ISSUER_ID" "$KEY_PATH" "$BUNDLE_ID" "$APP_ID" "$@"
}

if [[ "$MODE" == "status" ]]; then
  asc status
  exit 0
fi

APP_ID="$(asc resolve)"
LOCAL_BUILD="$(rg -o 'CURRENT_PROJECT_VERSION: "?[0-9]+"?' "$SPEC" | rg -o '[0-9]+' | sort -n | tail -1)"
LOCAL_VERSION="$(rg -o 'MARKETING_VERSION: "?[0-9]+(\.[0-9]+){0,2}"?' "$SPEC" | head -1 | sed -E 's/.*: "?([0-9.]+)"?/\1/')"
REMOTE_BUILD="$(asc next)"
APPROVED_VERSION="$(asc approved)"

SELECTED_VERSION="$(python3 - "$LOCAL_VERSION" "$APPROVED_VERSION" <<'PY'
import re, sys
local, approved = sys.argv[1:3]
def parts(value):
    if not re.fullmatch(r"\d+(?:\.\d+){0,2}", value):
        raise SystemExit(f"Unsupported app version: {value}")
    return tuple(int(part) for part in (value.split(".") + ["0", "0"])[:3])
if approved == "none" or parts(local) > parts(approved):
    print(local)
else:
    raised = [int(part) for part in approved.split(".")]
    raised[-1] += 1
    print(".".join(map(str, raised)))
PY
)"

NEXT_BUILD=$(( ( LOCAL_BUILD > REMOTE_BUILD ? LOCAL_BUILD : REMOTE_BUILD ) + 1 ))
if [[ -z "$NOTES_LOCALE" ]]; then
  NOTES_LOCALE="$(asc primary-locale)"
fi
print "App: $BUNDLE_ID (ASC ID: $APP_ID)"
print "Version: local=$LOCAL_VERSION, latest approved=$APPROVED_VERSION -> selected=$SELECTED_VERSION"
print "Build: local=$LOCAL_BUILD, App Store Connect=$REMOTE_BUILD -> selected=$NEXT_BUILD"
if (( NOTES_CHAR_COUNT > 0 )); then
  print "Release notes: locale=$NOTES_LOCALE ($NOTES_CHAR_COUNT chars)"
else
  print "Release notes: MISSING (required for --release)"
fi

if [[ "$MODE" != "release" ]]; then
  print "Dry run complete. Re-run with --release --notes \"...\" to upload v$SELECTED_VERSION ($NEXT_BUILD)."
  exit 0
fi

xcodegen generate --spec "$SPEC"
finish_phase 0

ARCHIVE="build/DagensBar-TestFlight-${NEXT_BUILD}.xcarchive"
EXPORT="build/DagensBar-TestFlight-${NEXT_BUILD}-export"

verify_ipa_signature() (
  local ipa="$1"
  local tmp_dir
  tmp_dir="$(mktemp -d -t dagensbar-verify)" || return 1
  trap 'rm -rf "$tmp_dir"' EXIT

  local app="$tmp_dir/Payload/$APP_NAME"
  local entitlements="$tmp_dir/entitlements.plist"
  unzip -q "$ipa" -d "$tmp_dir" || return 1
  codesign --verify --deep --strict "$app" || return 1
  codesign --display --xml --entitlements - "$app" > "$entitlements" || return 1

  if [[ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.applesignin:0' "$entitlements" 2>/dev/null)" != Default ]]; then
    print -u2 "The signed IPA is missing the Sign in with Apple entitlement."
    return 1
  fi
  if [[ "$(/usr/libexec/PlistBuddy -c 'Print :aps-environment' "$entitlements" 2>/dev/null)" != production ]]; then
    print -u2 "The signed IPA is missing the production push entitlement."
    return 1
  fi
  if [[ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.associated-domains:0' "$entitlements" 2>/dev/null)" != applinks:dagensbar.vercel.app ]]; then
    print -u2 "The signed IPA is missing the challenge link domain."
    return 1
  fi
  print "Verified Sign in with Apple, Universal Links and production push entitlements in the signed IPA."
)

run_phase 2 xcodebuild archive \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination 'generic/platform=iOS' \
  -configuration Release \
  -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  "DEVELOPMENT_TEAM=$TEAM_ID" \
  CODE_SIGN_STYLE=Manual \
  'CODE_SIGN_IDENTITY=Apple Distribution' \
  "PROVISIONING_PROFILE_SPECIFIER=$DISTRIBUTION_PROFILE" \
  "MARKETING_VERSION=$SELECTED_VERSION" \
  "CURRENT_PROJECT_VERSION=$NEXT_BUILD"

cat > "$EXPORT_OPTIONS" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key>
  <string>app-store-connect</string>
  <key>signingStyle</key>
  <string>manual</string>
  <key>signingCertificate</key>
  <string>Apple Distribution</string>
  <key>provisioningProfiles</key>
  <dict>
    <key>$(xml_escape "$BUNDLE_ID")</key>
    <string>$(xml_escape "$DISTRIBUTION_PROFILE")</string>
  </dict>
  <key>teamID</key>
  <string>$(xml_escape "$TEAM_ID")</string>
</dict>
</plist>
PLIST

run_phase 3 xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$EXPORT_OPTIONS" \
  -exportPath "$EXPORT" \
  -allowProvisioningUpdates

IPA="$(rg --files "$EXPORT" -g '*.ipa' | head -1)"
[[ -n "$IPA" ]] || { print -u2 "IPA was not exported"; exit 1; }

run_phase 4 verify_ipa_signature "$IPA"

run_phase 5 xcrun altool --upload-app \
  -f "$IPA" \
  -t ios \
  --apiKey "$KEY_ID" \
  --apiIssuer "$ISSUER_ID"

run_phase 6 asc wait "$NEXT_BUILD"
run_phase 7 asc notes "$NEXT_BUILD" "$NOTES_LOCALE" "$NOTES_FILE_TMP"
run_phase 8 asc group "$NEXT_BUILD" "$GROUP_NAME"

print "TestFlight release complete: v$SELECTED_VERSION build $NEXT_BUILD is VALID, has verified release notes ($NOTES_LOCALE), and is available in $GROUP_NAME."
