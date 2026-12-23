#!/usr/bin/env bash
set -euo pipefail

REPO="drstrangerujn/WeChatTweak-Next"
TAG="${1:-}"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "error: WeChatTweak-Next only supports macOS." >&2
  exit 1
fi

if [[ -z "$TAG" ]]; then
  EFFECTIVE_URL="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/${REPO}/releases/latest")"
  TAG="$(basename "$EFFECTIVE_URL")"
  if [[ "$TAG" != v* ]]; then
    echo "error: failed to resolve latest release tag (got: ${EFFECTIVE_URL})" >&2
    exit 1
  fi
fi

ARCHIVE="wechattweak-${TAG}-macos-universal.tar.gz"
BASE_URL="https://github.com/${REPO}/releases/download/${TAG}"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "Downloading WeChatTweak-Next ${TAG}..."
curl -fsSL "${BASE_URL}/${ARCHIVE}" -o "${TMP}/${ARCHIVE}"
curl -fsSL "${BASE_URL}/SHA256SUMS.txt" -o "${TMP}/SHA256SUMS.txt"

(
  cd "$TMP"
  grep "  ${ARCHIVE}\$" SHA256SUMS.txt | shasum -a 256 -c -
)

tar -xzf "${TMP}/${ARCHIVE}" -C "$TMP"

if [[ -n "${INSTALL_DIR:-}" ]]; then
  TARGET_DIR="$INSTALL_DIR"
elif [[ -d "/opt/homebrew/bin" && -w "/opt/homebrew/bin" ]]; then
  TARGET_DIR="/opt/homebrew/bin"
elif [[ -d "/usr/local/bin" && -w "/usr/local/bin" ]]; then
  TARGET_DIR="/usr/local/bin"
else
  TARGET_DIR="${HOME}/.local/bin"
fi

mkdir -p "$TARGET_DIR"
DEST="${TARGET_DIR}/wechattweak"
install -m 755 "${TMP}/wechattweak" "$DEST"
xattr -d com.apple.quarantine "$DEST" 2>/dev/null || true

VERSION="$("$DEST" --version)"
echo "Installed wechattweak ${VERSION} to ${DEST}"

case ":${PATH}:" in
  *":${TARGET_DIR}:"*) ;;
  *)
    echo "Note: ${TARGET_DIR} is not in your PATH. Add it to your shell config:"
    echo "  export PATH=\"${TARGET_DIR}:\$PATH\""
    ;;
esac
