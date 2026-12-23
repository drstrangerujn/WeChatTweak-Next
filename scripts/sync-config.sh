#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="${ROOT_DIR}/config.json"
DST="${ROOT_DIR}/Sources/WeChatTweakCore/EmbeddedConfig.swift"

if [[ ! -f "$SRC" ]]; then
  echo "error: missing ${SRC}" >&2
  exit 1
fi

if grep -q '"""#' "$SRC"; then
  echo "error: config.json contains raw string terminator \"\"\"#" >&2
  exit 1
fi

{
  printf "// Auto-generated from config.json by scripts/sync-config.sh — do not edit by hand.\n"
  printf "enum EmbeddedConfig {\n"
  printf "    static let json: String = #\"\"\"\n"
  cat "$SRC"
  printf "\n\"\"\"#\n"
  printf "}\n"
} > "$DST"

echo "Generated ${DST}"
