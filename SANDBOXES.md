# Sandbox Lifecycle

Every `tilde exec`, `tilde shell`, and `tilde sandbox run` invocation creates a sandbox: an isolated container with the repository mounted at `/sandbox` as a versioned FUSE volume. Writes inside the sandbox are staged in a session; the session commits atomically on clean exit, or is discarded on failure.

## The Sandbox Model

```
tilde exec/shell/run
    │
    ▼
  container starts (image, env, /sandbox mounted)
    │
    ├─► command runs, reads/writes /sandbox
    │
    ▼
  container exits
    ├─► exit code 0  → session commits atomically → new version
    └─► non-zero /     → session is discarded       → no change
        cancelled
```

- Each sandbox has its own container, its own network namespace, and its own session.
- Writes outside `/sandbox` are not persisted — they live and die with the container.
- All outbound network traffic passes through the sandbox's proxy sidecar and is logged.

## Choosing a Command

| Use | Command |
|---|---|
| Run a single command, stream output, block until done | `tilde exec` |
| Multi-command interactive debugging | `tilde shell` |
| Run and stream (lower-level, extra flags) | `tilde sandbox run` |
| Fire-and-forget background job | `tilde sandbox run -d` |
| Interactive with full lifecycle control | `tilde sandbox run -i` |

For agent workflows, prefer `tilde exec` for one-shot jobs and `tilde sandbox run -d` for longer jobs where you want to return the sandbox ID and check progress later.

## Detached Jobs

Detached sandboxes let you start a long-running job and monitor it asynchronously:

```bash
# Start the sandbox; capture the ID
SANDBOX_ID=$(tilde sandbox run -r my-team/my-repo --image python:3.12 -d -- python /sandbox/train.py)

# Check metadata (status, exit code, timestamps)
tilde sandbox info -r my-team/my-repo $SANDBOX_ID

# Stream logs live until the sandbox finishes
tilde sandbox logs -r my-team/my-repo -f $SANDBOX_ID
```

`sandbox info` is the source of truth for status and final exit code. `sandbox logs -f` blocks until the sandbox exits.

## Commit Semantics

On clean exit, all writes under `/sandbox` commit as a single atomic snapshot tied to the agent that launched the sandbox. There is no explicit `commit` command — the transaction boundary *is* the sandbox lifecycle.

- **Exit 0** — all staged writes are committed together with an auto-generated message referencing the sandbox.
- **Non-zero exit or cancellation** — session is rolled back; the repository is unchanged.
- **Timeout** — treated as cancellation; no commit.

### Approval Flow

Repositories configured with **Require approval for agent commits** do not commit immediately. The sandbox exits cleanly, but the commit remains pending until a human reviewer approves or rolls it back in the Tilde web UI.

When a sandbox run reports a pending approval:
1. Surface any approval URL or pending-commit ID printed by the CLI.
2. Explain to the user that the changes are staged but not yet visible until approved.
3. Do not re-run the same sandbox — that creates a second pending commit.

## Timeouts

Use `--timeout` to cap sandbox runtime. Formats: `30s`, `5m`, `1h`. On timeout the sandbox is cancelled and no commit occurs.

```bash
tilde exec my-team/my-repo --image alpine --timeout 10m -- ./long-job.sh
```

Pick a timeout slightly larger than the expected runtime. If a job hits the timeout frequently, investigate before increasing it blindly — it may indicate the job is stuck.

## Environment Variables

Pass environment variables into the sandbox with `-e`:

```bash
tilde exec my-team/my-repo --image python:3.12 \
  -e DATASET=q4-2024 \
  -e BATCH_SIZE=256 \
  -- python /sandbox/train.py
```

Secrets configured at the organization or repository level are injected automatically and do not need to be passed on the command line. Precedence (highest to lowest): explicit `-e` flags, agent secrets, repository secrets.

## Sandbox Statuses

| Status | Meaning |
|---|---|
| `created` | Sandbox is queued |
| `starting` | Container is being pulled and started |
| `running` | Container is executing |
| `committed` | Completed successfully; changes committed |
| `awaiting_approval` | Completed; waiting for human review |
| `failed` | Exited with an error, or commit failed due to conflict |
| `cancelled` | Cancelled by user |

## Conflict Resolution

If another commit lands on the repository while a sandbox is running, Tilde reconciles the sandbox's session at commit time:

- **No overlapping files** — the sandbox's commit goes through cleanly.
- **Same file changed by both** — the commit fails and the sandbox is marked `failed` with reason `commit_failed`.

Conflicts are rare in practice. If they occur, re-run the sandbox after the conflicting commit.

## Error Recovery Reference

| Symptom | Meaning | Action |
|---|---|---|
| Auth error (401) | `TILDE_API_KEY` missing/invalid | Set or rotate the key; agent keys start with `tak-` |
| Permission denied (403) | Key lacks access to this repository | Verify the agent has a role/policy granting sandbox access |
| Repository "not found" | Wrong slug, or no access | Check with `tilde repository ls` |
| Sandbox exits non-zero | Command inside the sandbox failed | Read stderr; nothing was committed |
| Timeout | Sandbox hit `--timeout` | Increase the timeout or fix the underlying hang |
| Pending approval | Repo requires human review | Present the approval URL; do not retry |
| Status `failed` + `commit_failed` | Conflicting commit while sandbox ran | Re-run the sandbox |

## Sandbox Scope

- **One repository per sandbox.** To read from one repository and write to another, use two sandboxes (or pull data over the network inside a single sandbox).
- **Sandbox state is ephemeral.** Files outside `/sandbox`, installed packages, and background processes do not survive the sandbox exit.
- **Each run is a fresh container.** There is no caching between sandboxes; install dependencies as part of the command or bake them into the image.
