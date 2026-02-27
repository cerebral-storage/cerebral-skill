---
name: cerebral
description: >
  Manage data in Cerebral Storage repositories using the cerebral CLI.
  Upload, download, list, and delete objects via cb:// URIs.
  Session-based data versioning with atomic commits.
  Supports recursive operations, bulk transfers, and cross-repository workflows.
---

# Cerebral CLI Skill

Use the `cerebral` CLI to interact with data stored in [Cerebral Storage](https://cerebral.storage) repositories. All data operations are session-based: start a session, perform operations, then commit or rollback.

## Prerequisites

- `cerebral` CLI installed and on PATH
- `CEREBRAL_API_KEY` environment variable set (must start with `cak-`)

## URI Scheme

All repository references use the `cb://` scheme:

```
cb://organization/repository[/path]
```

- **organization** — the Cerebral organization slug
- **repository** — the repository name
- **path** — optional object path or prefix

Always use the full terms "organization" and "repository", never abbreviations.

## Command Reference

### List repositories (no session needed)

```bash
cerebral repository ls                    # all accessible repositories
cerebral repository ls <organization>     # repositories in one organization
```

### Session management

```bash
# Start a session — prints session_id to stdout
SESSION_ID=$(cerebral session start cb://organization/repository)

# Commit — prints commit_id (or approval URL if review required)
cerebral session commit --session $SESSION_ID -m "description of changes" cb://organization/repository

# Rollback — discards all staged changes
cerebral session rollback --session $SESSION_ID cb://organization/repository
```

### Copy objects (upload / download)

Direction is determined by which argument is a `cb://` URI:

```bash
# Upload
cerebral cp --session $SESSION_ID ./local/file.csv cb://organization/repository/data/file.csv

# Download
cerebral cp --session $SESSION_ID cb://organization/repository/data/file.csv ./local/file.csv

# Download to stdout
cerebral cp --session $SESSION_ID cb://organization/repository/data/file.csv -

# Recursive upload / download
cerebral cp --session $SESSION_ID -r ./local/data/ cb://organization/repository/data/
cerebral cp --session $SESSION_ID -r cb://organization/repository/data/ ./local/data/

# Verbose (per-file progress on stderr)
cerebral cp --session $SESSION_ID -v -r ./local/data/ cb://organization/repository/data/
```

### List objects

```bash
cerebral ls --session $SESSION_ID cb://organization/repository
cerebral ls --session $SESSION_ID cb://organization/repository/prefix/
cerebral ls --session $SESSION_ID -r cb://organization/repository           # recursive (flat)
cerebral ls --session $SESSION_ID --max-results 100 cb://organization/repository
```

### Delete objects

```bash
cerebral rm --session $SESSION_ID cb://organization/repository/path/to/file.csv
cerebral rm --session $SESSION_ID -r cb://organization/repository/prefix/   # recursive bulk delete
```

## Session Rules

1. **Always close sessions.** Every `session start` must be followed by either `commit` or `rollback`. Abandoned sessions waste resources.
2. **Reuse one session** for related operations on the same repository. Do not start a new session per command.
3. **Use rollback for read-only work.** If you only listed or downloaded data (no uploads or deletes), rollback the session — there is nothing to commit.
4. **Handle the approval flow.** When commit returns an approval URL instead of a commit ID, the repository requires human approval for agent commits. Present the URL to the user.

## Error Handling

- Exit code `0` = success, `1` = error
- Errors are printed to stderr with HTTP status code, error code, and request ID
- "Session not found" (404) means the session was already committed, rolled back, or expired — start a new one
- Authentication failures (401/403) mean `CEREBRAL_API_KEY` is missing, invalid, or lacks permission

## Environment Variables

| Variable | Required | Default |
|---|---|---|
| `CEREBRAL_API_KEY` | Yes | — |
| `CEREBRAL_ENDPOINT_URL` | No | `https://cerebral.storage` |
| `CEREBRAL_CLI_MAX_CONCURRENCY` | No | `16` |

## Detailed Guides

- [SESSIONS.md](./SESSIONS.md) — Session lifecycle, approval flow, error recovery
- [DATA-OPS.md](./DATA-OPS.md) — File operation details, flags, edge cases
- [WORKFLOWS.md](./WORKFLOWS.md) — Common workflow recipes and patterns
