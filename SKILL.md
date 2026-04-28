---
name: tilde
description: >
  Run sandboxed commands on Tilde (https://tilde.run) using the `tilde` CLI.
  Execute one-shot commands with `tilde exec`, open interactive shells with `tilde shell`,
  and manage detached sandbox jobs with `tilde sandbox run/logs/info`.
  The repository is mounted at `/sandbox` and any changes are committed atomically on clean exit.
---

# Tilde CLI Skill

Use the `tilde` CLI to run sandboxed commands against [Tilde](https://tilde.run) repositories. Tilde mounts the repository at `/sandbox` inside an isolated container — any changes under that path are staged in a session and committed atomically when the sandbox exits cleanly. On non-zero exit or cancellation, nothing is committed.

## Prerequisites

- `tilde` CLI installed and on PATH (install with `curl -fsSL https://tilde.run/install | sh`)
- `TILDE_API_KEY` environment variable set (agent API key, prefixed `tak-`)

## Repository Reference

Repositories are referenced as `organization/repository`:

```
my-team/my-data
```

- **organization** — the Tilde organization slug
- **repository** — the repository name

Always use the full terms "organization" and "repository", never abbreviations.

## Command Reference

### List repositories

```bash
tilde repository ls                    # all accessible repositories
tilde repository ls <organization>     # repositories in one organization
```

### Run a one-shot command (`exec`)

Runs a command in a sandbox, streams output to the terminal, exits with the sandbox's exit code. Changes under `/sandbox` are committed atomically on clean exit.

```bash
tilde exec organization/repository [flags] -- command [args...]
```

Flags:

| Flag | Description |
|---|---|
| `--image` | Docker image reference, e.g. `python:3.12` (default: `ubuntu:22.04`) |
| `-e, --env` | Environment variable `KEY=VALUE` (repeatable) |
| `--timeout` | Sandbox timeout (`30s`, `5m`, `1h`) |

Examples:

```bash
tilde exec my-team/my-repo -- ls -la /sandbox
tilde exec my-team/my-repo --image python:3.12 -- python /sandbox/analyze.py
tilde exec my-team/my-repo --image alpine -e FOO=bar --timeout 5m -- ./run.sh
```

### Open an interactive shell (`shell`)

Attaches a fully interactive terminal to a sandbox. Supports the same flags as `exec`.

```bash
tilde shell organization/repository [flags] [-- command [args...]]
```

Examples:

```bash
tilde shell my-team/my-repo
tilde shell my-team/my-repo --image ubuntu:22.04
tilde shell my-team/my-repo -- /bin/sh -l
```

If no command follows `--`, the container's default shell is used.

### Advanced sandbox control (`sandbox run`)

Lower-level command with full lifecycle control: detached execution, interactive attachment, custom mountpoints.

```bash
tilde sandbox run -r organization/repository [flags] -- command [args...]
```

Flags:

| Flag | Description |
|---|---|
| `-r` | Repository in `organization/repository` format (required) |
| `--image` | Docker image reference, e.g. `python:3.12` (required) |
| `-e, --env` | Environment variable `KEY=VALUE` (repeatable) |
| `--timeout` | Sandbox timeout in seconds (integer, e.g. `30`, `300`) |
| `-d` | Detached — prints the sandbox ID and exits immediately |
| `-i` | Interactive — attaches a terminal to the sandbox |
| `--mountpoint` | Mount point inside the container |
| `--path-prefix` | Path prefix for mounted data |

Examples:

```bash
# Stream output (same as exec)
tilde sandbox run -r my-team/my-repo --image alpine -- echo hello

# Detached — prints SANDBOX_ID and exits
SANDBOX_ID=$(tilde sandbox run -r my-team/my-repo --image alpine -d -- ./long-job.sh)

# Interactive (same as shell)
tilde sandbox run -r my-team/my-repo --image alpine -i -- /bin/sh
```

### Inspect a sandbox (`sandbox info`)

```bash
tilde sandbox info -r organization/repository SANDBOX_ID
```

Prints metadata including status, exit code, and timestamps.

### Stream sandbox logs (`sandbox logs`)

```bash
tilde sandbox logs -r organization/repository [-f] SANDBOX_ID
```

- `-f, --follow` — follow logs in real time until the sandbox finishes

### Cancel a sandbox (`sandbox cancel`)

```bash
tilde sandbox cancel -r organization/repository SANDBOX_ID
```

Cancels a sandbox that is queued or running. The sandbox transitions to `cancelled` asynchronously; no commit occurs.

## Operating Rules

1. **Choose the right command.**
   - `tilde exec` — one-shot, stream output, wait for completion.
   - `tilde shell` — interactive terminal for multi-command debugging.
   - `tilde sandbox run -d` — fire-and-forget jobs; check later with `sandbox info` / `sandbox logs`.
2. **The repository lives at `/sandbox`.** Reads and writes there operate on the versioned volume. Writes outside `/sandbox` do not persist.
3. **Commits are transactional.** A sandbox that exits cleanly (exit 0) commits all writes under `/sandbox` atomically. A non-zero exit or cancellation discards everything.
4. **Some repositories require approval.** When agent commits need human review, the commit lands a pending state. Present any approval URL or pending-commit info returned to the user.
5. **`--image` accepts any Docker image reference.** Pass public image tags like `python:3.12`, `ubuntu:22.04`, `alpine`, or references from private registries. For `exec` and `shell` the default is `ubuntu:22.04`; for `sandbox run` it is required.
6. **Always place flags before `--`.** Everything after `--` is the command run inside the sandbox.
7. **`sandbox run --timeout` takes integer seconds.** Use `300` for five minutes. `exec` and `shell` accept duration strings like `5m`.

## Error Handling

- Exit code `0` = success (matches sandbox exit code for `exec` and `shell`).
- Non-zero exit = the sandbox command failed, or the CLI itself errored.
- Authentication failures (401/403) mean `TILDE_API_KEY` is missing, invalid, or lacks permission for the target repository.
- "not found" on a repository means the `organization/repository` slug is wrong or the agent key lacks access — try `tilde repository ls` first.

## Environment Variables

| Variable | Required | Default |
|---|---|---|
| `TILDE_API_KEY` | Yes | — |
| `TILDE_ENDPOINT_URL` | No | `https://tilde.run` |

## Detailed Guides

- [SANDBOXES.md](./SANDBOXES.md) — Sandbox lifecycle, commit semantics, approval flow, error recovery
- [COMMANDS.md](./COMMANDS.md) — Full reference for exec, shell, sandbox run/logs/info with flags and edge cases
- [WORKFLOWS.md](./WORKFLOWS.md) — Common recipes: running scripts, detached jobs, debugging, pipelines
