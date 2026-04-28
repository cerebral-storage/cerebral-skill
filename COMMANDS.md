# Command Reference

Detailed reference for every `tilde` CLI command relevant to running sandboxes.

## `tilde exec` — Run a Command

Runs a command in a sandbox, streams stdout/stderr to the terminal, and exits with the sandbox's exit code. Writes under `/sandbox` are committed atomically on clean exit.

```bash
tilde exec organization/repository [flags] -- command [args...]
```

### Flags

| Flag | Description |
|---|---|
| `--image` | Docker image reference, e.g. `python:3.12` (default: `ubuntu:22.04`) |
| `-e, --env KEY=VALUE` | Set an environment variable (repeatable) |
| `--timeout DUR` | Cap sandbox runtime: `30s`, `5m`, `1h`, etc. |

### Examples

Simple command:

```bash
tilde exec my-team/my-repo -- ls -la /sandbox
```

Python script with a specific image:

```bash
tilde exec my-team/my-repo --image python:3.12 -- python /sandbox/analyze.py
```

Shell pipeline and env vars:

```bash
tilde exec my-team/my-repo --image alpine \
  -e LOG_LEVEL=debug \
  -e OUTPUT_DIR=/sandbox/results \
  -- sh -c 'mkdir -p "$OUTPUT_DIR" && ./run.sh > "$OUTPUT_DIR/log.txt"'
```

Install dependencies then run:

```bash
tilde exec my-team/my-repo --image python:3.12 -- \
  bash -c 'pip install pandas && python /sandbox/analyze.py'
```

## `tilde shell` — Interactive Shell

Attaches a fully interactive terminal to a sandbox. Useful for exploration and multi-step debugging.

```bash
tilde shell organization/repository [flags] [-- command [args...]]
```

### Flags

Same as `tilde exec`: `--image`, `-e`, `--timeout`.

### Examples

Default shell:

```bash
tilde shell my-team/my-repo --image python:3.12
```

Specific shell binary:

```bash
tilde shell my-team/my-repo --image alpine -- /bin/sh -l
```

Interactive Python REPL:

```bash
tilde shell my-team/my-repo --image python:3.12 -- python
```

Exiting the shell cleanly (exit code 0) commits any changes made under `/sandbox`. Ctrl-C or a non-zero exit rolls everything back.

## `tilde sandbox run` — Advanced Lifecycle Control

Lower-level command that underlies `exec` and `shell`, with extra flags for detached and interactive modes.

```bash
tilde sandbox run -r organization/repository [flags] -- command [args...]
```

### Flags

| Flag | Description |
|---|---|
| `-r REPO` | Repository in `organization/repository` format (required) |
| `--image` | Docker image reference, e.g. `python:3.12` (required) |
| `-e, --env KEY=VALUE` | Environment variable (repeatable) |
| `--timeout SECS` | Sandbox timeout in seconds (integer, e.g. `300`) |
| `-d` | Detached mode — prints the sandbox ID and exits immediately |
| `-i` | Interactive mode — attaches a terminal to the sandbox |
| `--mountpoint PATH` | Override the default `/sandbox` mount point |
| `--path-prefix PATH` | Only mount a subtree of the repository |

### Streaming Mode (default)

Behaves like `tilde exec`:

```bash
tilde sandbox run -r my-team/my-repo --image alpine -- echo hello
```

### Detached Mode (`-d`)

Prints the sandbox ID to stdout and exits immediately. Use with `sandbox info` and `sandbox logs`.

```bash
SANDBOX_ID=$(tilde sandbox run -r my-team/my-repo --image python:3.12 -d -- \
  python /sandbox/long_job.py)

echo "Started sandbox: $SANDBOX_ID"
```

### Interactive Mode (`-i`)

Behaves like `tilde shell`:

```bash
tilde sandbox run -r my-team/my-repo --image alpine -i -- /bin/sh
```

Do not combine `-d` and `-i`.

### Mounting Options

By default the entire repository is mounted at `/sandbox`. Override with:

```bash
tilde sandbox run -r my-team/my-repo \
  --mountpoint /data \
  --path-prefix datasets/q4/ \
  --image python:3.12 -- \
  python /scripts/read.py
```

This mounts the `datasets/q4/` subtree of the repository at `/data` inside the container.

## `tilde sandbox info` — Inspect a Sandbox

Prints metadata for a specific sandbox, including its current status, exit code, and timestamps.

```bash
tilde sandbox info -r organization/repository SANDBOX_ID
```

Use after detached runs to check whether the sandbox has finished and with what result.

## `tilde sandbox logs` — Stream Sandbox Logs

Prints stdout and stderr from a sandbox. Works for running and completed sandboxes.

```bash
tilde sandbox logs -r organization/repository [-f] SANDBOX_ID
```

### Flags

| Flag | Description |
|---|---|
| `-r REPO` | Repository in `organization/repository` format (required) |
| `-f, --follow` | Follow logs in real time; blocks until the sandbox finishes |

### Examples

Print all logs and exit:

```bash
tilde sandbox logs -r my-team/my-repo $SANDBOX_ID
```

Follow logs until the sandbox finishes:

```bash
tilde sandbox logs -r my-team/my-repo -f $SANDBOX_ID
```

## `tilde sandbox cancel` — Cancel a Sandbox

Cancel a sandbox that is queued or running.

```bash
tilde sandbox cancel -r organization/repository SANDBOX_ID
```

### Flags

| Flag | Description |
|---|---|
| `-r REPO` | Repository in `organization/repository` format (required) |

The cancellation is asynchronous — the CLI returns immediately and the sandbox transitions to `cancelled` once the container stops. No commit occurs on cancellation.

## `tilde repository ls` — List Repositories

The only sandbox-adjacent command that does not launch a sandbox.

```bash
tilde repository ls                    # all repositories you can access
tilde repository ls <organization>     # repositories in one organization
```

### Output Format

One `organization/repository` per line:

```
my-team/my-data
my-team/models
other-org/shared-data
```

Useful for discovering the correct repository slug before `exec`/`shell`/`sandbox run`.

## Flag Placement

All CLI flags (`--image`, `-e`, `--timeout`, `-d`, `-i`, `--mountpoint`, `--path-prefix`) belong **before** the `--` separator. Everything after `--` is passed verbatim as the command inside the sandbox.

```bash
# CORRECT
tilde exec my-team/my-repo --image python:3.12 -- python /sandbox/run.py --verbose

# WRONG — --image would be passed to the python script
tilde exec my-team/my-repo -- python /sandbox/run.py --image python:3.12
```

## Exit Codes

| Exit code | Meaning |
|---|---|
| `0` | Sandbox command exited 0; writes committed |
| non-zero (from `exec`/`shell`/`run`) | Sandbox command failed, or the CLI itself errored |

For detached runs (`sandbox run -d`), the CLI exits 0 as soon as the sandbox ID is printed; the sandbox's actual result comes from `sandbox info` or the exit status reported by `sandbox logs -f`.
