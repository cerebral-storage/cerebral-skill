# Session Lifecycle

All data operations in Cerebral happen within sessions. A session is an isolated workspace where changes are staged before being atomically applied (committed) or discarded (rolled back).

## The Session Model

```
session start  →  stage changes (cp, rm)  →  commit   → new version created
                                           → rollback → changes discarded
```

- A session is scoped to a single repository.
- Multiple operations within one session are staged together and committed atomically.
- Sessions are not persistent — they expire after a configurable duration if left open.

## Starting a Session

Always capture the session ID into a variable:

```bash
SESSION_ID=$(cerebral session start cb://organization/repository)
```

The session ID is printed to stdout. All subsequent commands for this repository use `--session $SESSION_ID`.

## Committing

```bash
cerebral session commit --session $SESSION_ID -m "Add Q4 training data" cb://organization/repository
```

- The `-m` flag is required. Write a clear, descriptive commit message explaining what changed and why.
- On success, the commit ID is printed to stdout.
- You can attach metadata with `--metadata key1=value1,key2=value2`.

### Approval Flow (HTTP 202)

Some repositories require human approval for agent-initiated commits. When this is the case, instead of a commit ID the CLI prints:

```
Committing this change requires approval from a human.
Please visit: https://cerebral.storage/... in order to approve this change.
```

When you see this output:
1. Present the approval URL to the user.
2. Explain that a human must approve the changes before they take effect.
3. The session remains open until approved or rolled back by the reviewer.

## Rolling Back

```bash
cerebral session rollback --session $SESSION_ID cb://organization/repository
```

Use rollback when:
- You only performed read-only operations (ls, cp download) — there is nothing to commit.
- Something went wrong and you want to discard all staged changes.
- You're exploring data and don't intend to make modifications.

Rollback always succeeds if the session exists. It prints "Session rolled back successfully."

## Session Scope

- **One session per repository.** Do not start multiple concurrent sessions for the same repository.
- **Reuse the session** across related operations. For example, if you need to delete old files and upload new ones, do both within the same session and commit once.
- **Different repositories need different sessions.** Cross-repository work requires one session per repository.

## Multi-Step Operations with Error Recovery

When performing multiple operations in a session, handle errors gracefully:

```bash
SESSION_ID=$(cerebral session start cb://organization/repository)

# Perform operations...
if ! cerebral cp --session $SESSION_ID -r ./data/ cb://organization/repository/data/; then
    # Upload failed — rollback and report
    cerebral session rollback --session $SESSION_ID cb://organization/repository
    echo "Upload failed, session rolled back"
    exit 1
fi

cerebral session commit --session $SESSION_ID -m "Upload new data" cb://organization/repository
```

## Error Recovery Reference

| Error | Meaning | Action |
|---|---|---|
| "session not found" (404) | Session was committed, rolled back, or expired | Start a new session |
| Authentication error (401) | API key missing or invalid | Check `CEREBRAL_API_KEY` |
| Permission denied (403) | Key lacks access to this repository | Verify key permissions |
| Upload/download partial failure | Some files in a recursive operation failed | Check stderr for per-file errors, retry the session |
| Approval required (202) | Repository requires human review | Present the approval URL to the user |
