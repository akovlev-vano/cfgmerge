# cfgmerge

`cfgmerge` merges layered JSON configuration files in left-to-right order. It is a shell entry point with a stdlib-only Python fallback for deterministic parsing and serialization.

## Quick start

```sh
printf '%s\n' '{"db":{"host":"127.0.0.1","port":5432},"features":["audit"]}' > base.json
printf '%s\n' '{"db":{"port":6543},"features":["merge"]}' > local.json
bin/cfgmerge base.json local.json
```

```json
{
  "db": {
    "host": "127.0.0.1",
    "port": 6543
  },
  "features": [
    "merge"
  ]
}
```

## How it works

1. The wrapper validates flags and collects input paths.
2. The fallback loads each document with `json`.
3. Objects merge recursively; later scalar values replace earlier ones.
4. Arrays replace by default. `--array append` concatenates arrays.
5. Output is emitted on stdout or written with `--output`.

The merge depth is bounded to keep malformed nested input from exhausting the process stack. Input files are read as UTF-8.

## Options

| Flag | Meaning |
| --- | --- |
| `--array replace` | Replace arrays in later layers (default). |
| `--array append` | Append later arrays to earlier arrays. |
| `--indent N` | JSON indentation, 0 through 8. |
| `--output PATH` | Write the merged document to a file. |
| `-h`, `--help` | Print usage text. |

Exit codes: `0` for success, `2` for usage or input errors.

## Configuration

`config/cfgmerge.toml` records the default merge policy used by local profiles:

```toml
[merge]
array_mode = "replace"
max_depth = 32
```

The shell entry point accepts the same choices as flags; the TOML file is a reference profile rather than a runtime dependency.

## Project layout

- `bin/cfgmerge` — executable entry point.
- `lib/merge.sh` — flag parsing and dispatch.
- `lib/fallback_merge.py` — JSON loading and merge implementation.
- `examples/layered.json` — representative merged output.
- `tests/run_tests.sh` — regression checks.

## Development and tests

Run the test suite with:

```sh
tests/run_tests.sh
```

The checks cover deep object merge, array replacement, array append, output file creation, invalid JSON handling, and help text.

## Limitations

The merger does not resolve references, interpolate environment variables, or validate a schema. Object key order follows the first layer, with new keys appended by later layers. Use a dedicated schema validator when configuration shape is part of the contract.
