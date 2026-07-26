#!/usr/bin/env python3
"""Fallback JSON merge implementation for bin/cfgmerge."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

MAX_DEPTH = 32


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(prog="fallback_merge.py", add_help=False)
    parser.add_argument("--array", choices=("replace", "append"), default="replace")
    parser.add_argument("--indent", type=int, default=2)
    parser.add_argument("--output")
    parser.add_argument("files", nargs="+")
    return parser.parse_args(argv)


def load_layer(path: str) -> Any:
    try:
        raw = Path(path).read_text(encoding="utf-8")
    except OSError as exc:
        raise SystemExit(f"cfgmerge: cannot read {path}: {exc}") from exc
    try:
        return json.loads(raw)
    except json.JSONDecodeError as exc:
        raise SystemExit(f"cfgmerge: invalid JSON in {path}: {exc}") from exc


def merge_value(base: Any, overlay: Any, array_mode: str, depth: int = 0) -> Any:
    if depth > MAX_DEPTH:
        raise ValueError("merge depth exceeds 32")
    if isinstance(base, dict) and isinstance(overlay, dict):
        merged = dict(base)
        for key, value in overlay.items():
            if key in merged:
                merged[key] = merge_value(merged[key], value, array_mode, depth + 1)
            else:
                merged[key] = value
        return merged
    if isinstance(base, list) and isinstance(overlay, list) and array_mode == "append":
        return base + overlay
    return overlay


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv if argv is not None else sys.argv[1:])
    if args.indent < 0 or args.indent > 8:
        raise SystemExit("cfgmerge: indent must be between 0 and 8")
    layers = [load_layer(path) for path in args.files]
    merged = layers[0]
    for layer in layers[1:]:
        try:
            merged = merge_value(merged, layer, args.array)
        except ValueError as exc:
            raise SystemExit(f"cfgmerge: {exc}") from exc
    text = json.dumps(merged, indent=args.indent, sort_keys=False) + "\n"
    if args.output:
        try:
            Path(args.output).write_text(text, encoding="utf-8")
        except OSError as exc:
            raise SystemExit(f"cfgmerge: cannot write {args.output}: {exc}") from exc
    else:
        sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
