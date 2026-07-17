#!/usr/bin/env bash

ROOT_DIR="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

usage() {
  cat <<'USAGE'
Usage: cfgmerge [options] BASE.json [OVERLAY.json ...]

Merge JSON configuration layers from left to right.

Options:
  --array replace   Replace arrays in later layers (default)
  --array append    Append later arrays to earlier arrays
  --indent N        JSON indentation, 0 through 8 (default: 2)
  --output PATH     Write merged JSON to PATH
  -h, --help        Show this help text
USAGE
}

die() {
  printf 'cfgmerge: %s\n' "$*" >&2
  exit 2
}

find_python() {
  if command -v python3 >/dev/null 2>&1; then
    command -v python3
  elif command -v python >/dev/null 2>&1; then
    command -v python
  else
    return 1
  fi
}

merge_main() {
  local array_mode="replace"
  local indent="2"
  local output=""
  local files=()

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --array)
        shift
        [ "$#" -gt 0 ] || die "--array requires a value"
        array_mode="$1"
        ;;
      --array=*)
        array_mode="${1#*=}"
        ;;
      --indent)
        shift
        [ "$#" -gt 0 ] || die "--indent requires a value"
        indent="$1"
        ;;
      --indent=*)
        indent="${1#*=}"
        ;;
      --output)
        shift
        [ "$#" -gt 0 ] || die "--output requires a path"
        output="$1"
        ;;
      --output=*)
        output="${1#*=}"
        ;;
      -h|--help)
        usage
        return 0
        ;;
      --)
        shift
        while [ "$#" -gt 0 ]; do
          files+=("$1")
          shift
        done
        break
        ;;
      -*)
        die "unknown option: $1"
        ;;
      *)
        files+=("$1")
        ;;
    esac
    shift
  done

  [ "${#files[@]}" -gt 0 ] || die "at least one config file is required"
  case "$array_mode" in
    replace|append) ;;
    *) die "--array must be replace or append" ;;
  esac
  case "$indent" in
    ''|*[!0-9]*) die "--indent must be an integer from 0 through 8" ;;
  esac
  [ "$indent" -le 8 ] || die "--indent must be an integer from 0 through 8"

  local python_bin
  python_bin="$(find_python)" || die "python3 or python is required"
  local script="$ROOT_DIR/lib/fallback_merge.py"

  if [ -n "$output" ]; then
    "$python_bin" "$script" --array "$array_mode" --indent "$indent" --output "$output" -- "${files[@]}"
  else
    "$python_bin" "$script" --array "$array_mode" --indent "$indent" -- "${files[@]}"
  fi
}
