#!/usr/bin/env bash
set -euo pipefail

REPO="agrafe-hq/releases"
DMG_NAME="Agrafe-Launcher-macOS.dmg"
SHA_NAME="${DMG_NAME}.sha256"
BASE_URL="https://github.com/${REPO}/releases/latest/download"
APP_DEST="/Applications/Agrafe.app"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Agrafe beta installer currently supports macOS only." >&2
  exit 1
fi

TMP_DIR="$(mktemp -d -t agrafe-install.XXXXXX)"
MOUNT_POINT=""

cleanup() {
  if [[ -n "${MOUNT_POINT}" && -d "${MOUNT_POINT}" ]]; then
    hdiutil detach "${MOUNT_POINT}" -quiet >/dev/null 2>&1 || true
  fi
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

echo "Downloading latest Agrafe for macOS..."
curl -fL --progress-bar "${BASE_URL}/${DMG_NAME}" -o "${TMP_DIR}/${DMG_NAME}"
curl -fsSL "${BASE_URL}/${SHA_NAME}" -o "${TMP_DIR}/${SHA_NAME}"

echo "Verifying SHA-256 checksum..."
(cd "${TMP_DIR}" && shasum -a 256 -c "${SHA_NAME}")

echo "Mounting installer image..."
MOUNT_POINT="$(mktemp -d -t agrafe-mnt.XXXXXX)"
hdiutil attach "${TMP_DIR}/${DMG_NAME}" -nobrowse -readonly -mountpoint "${MOUNT_POINT}" -quiet

if [[ ! -d "${MOUNT_POINT}/Agrafe.app" ]]; then
  echo "Error: Agrafe.app not found inside ${DMG_NAME}." >&2
  exit 1
fi

echo "Installing to ${APP_DEST}..."
if pgrep -x "agrafe_launcher" >/dev/null 2>&1; then
  pkill -x "agrafe_launcher" || true
  sleep 1
fi
rm -rf "${APP_DEST}"
cp -R "${MOUNT_POINT}/Agrafe.app" "${APP_DEST}"
xattr -dr com.apple.quarantine "${APP_DEST}" >/dev/null 2>&1 || true

echo "Agrafe installed successfully."
open "${APP_DEST}"
