#!/usr/bin/env bash
# Fail when a tracked source or docs file is missing a trailing newline.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

is_checked_file() {
  local path="$1"
  case "$path" in
    *.cs|*.csproj|*.json|*.md|*.yml|*.yaml|*.config|*.slnx|*.props|*.targets|*.xml|*.sh)
      return 0
      ;;
    nuget.config|.gitignore|.cursorignore|.editorconfig|dotnet-tools.json|docker-compose.yml)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

missing=0
while IFS= read -r path; do
  if ! is_checked_file "$path"; then
    continue
  fi
  if [[ ! -f "$path" ]]; then
    continue
  fi
  if [[ ! -s "$path" ]]; then
    continue
  fi
  last_byte="$(tail -c 1 "$path" | od -An -t x1 | tr -d ' \n')"
  if [[ "$last_byte" != "0a" ]]; then
    echo "Missing trailing newline: $path"
    missing=1
  fi
done < <(git ls-files)

if [[ "$missing" -ne 0 ]]; then
  echo "Source and docs files must end with a newline."
  exit 1
fi

echo "All checked source and docs files end with a newline."
