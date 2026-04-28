# Common Workflows

Recipes for typical Tilde sandbox operations.

## Discover Accessible Repositories

No sandbox needed.

```bash
# All repositories you can access
tilde repository ls

# Just one organization
tilde repository ls my-team
```

## Run a Quick Command

Stream output and wait for it to finish.

```bash
tilde exec my-team/my-repo --image alpine -- ls -la /sandbox
```

## Run a Python Script

Use an image that has Python preinstalled, or install dependencies inline.

```bash
# Script lives in the repository at /sandbox/analyze.py
tilde exec my-team/my-repo --image python:3.12 -- \
  python /sandbox/analyze.py

# Install extra packages first
tilde exec my-team/my-repo --image python:3.12 -- \
  bash -c 'pip install pandas && python /sandbox/analyze.py'
```

Writes to `/sandbox` commit automatically on clean exit.

## Interactive Debugging

Get a shell inside the sandbox to explore the repository and try commands:

```bash
tilde shell my-team/my-repo --image python:3.12
# Inside the sandbox:
#   ls /sandbox
#   cat /sandbox/config.yaml
#   python -c "import pandas; ..."
# Exit 0 commits; Ctrl-C or exit !=0 rolls back.
```

## Long-Running Detached Job

Start a job, let it run, check on it later.

```bash
# Kick off the job
SANDBOX_ID=$(tilde sandbox run -r my-team/my-repo \
  --image python:3.12 --timeout 3600 -d -- \
  python /sandbox/train.py)

echo "Started: $SANDBOX_ID"

# Later — check status
tilde sandbox info -r my-team/my-repo $SANDBOX_ID

# Or tail logs until it finishes
tilde sandbox logs -r my-team/my-repo -f $SANDBOX_ID
```

## Produce Output and Commit It

Any writes under `/sandbox` commit atomically on clean exit. Direct your script's output into `/sandbox`:

```bash
tilde exec my-team/my-repo --image python:3.12 -- \
  bash -c 'python /sandbox/build.py --out /sandbox/artifacts/build.tar.gz'
```

If the command fails, nothing is committed and the repository is unchanged.

## Read-Only Exploration

A sandbox that only reads — no writes under `/sandbox` — commits an empty session on clean exit. To avoid cluttering the timeline, just read and exit; no writes means no visible change.

```bash
tilde exec my-team/my-repo --image alpine -- \
  sh -c 'ls /sandbox && wc -l /sandbox/data/*.csv'
```

## Pipeline: Transform Data In-Place

Run a transformation that reads from `/sandbox`, writes back to `/sandbox`, and commits atomically.

```bash
tilde exec my-team/my-repo --image python:3.12 --timeout 30m -- \
  bash -c '
    pip install pandas &&
    python /sandbox/transform.py \
      --input /sandbox/raw/ \
      --output /sandbox/processed/
  '
```

On clean exit the new `processed/` files commit alongside any `raw/` changes as a single snapshot.

## Cross-Repository Copy

Sandboxes mount one repository each. To copy between repositories, do two runs and shuttle the data through the local filesystem, or have the sandbox pull from an HTTP source.

```bash
# 1. Export: read from source-repo and dump to stdout, capture locally
mkdir -p /tmp/xfer
tilde exec my-team/source-repo --image alpine -- \
  tar -czf - -C /sandbox data/ > /tmp/xfer/data.tar.gz

# 2. Import: pipe the archive into a sandbox on dest-repo
tilde exec my-team/dest-repo --image alpine -- \
  sh -c 'mkdir -p /sandbox/imported && cat > /tmp/in.tar.gz && \
         tar -xzf /tmp/in.tar.gz -C /sandbox/imported' \
  < /tmp/xfer/data.tar.gz

rm -rf /tmp/xfer
```

(Note: stdin forwarding into a sandbox requires a CLI version that supports it — otherwise use a scratch local directory and a separate upload step.)

## Run Tests in CI

```bash
tilde exec my-team/my-repo --image python:3.12 --timeout 15m -- \
  bash -c 'pip install -e /sandbox && pytest /sandbox/tests/'
```

Exit code of `tilde exec` mirrors the sandbox's exit code, so CI systems see the test result directly.

## Batch: Fan Out Many Detached Jobs

Launch several detached sandboxes, then poll each.

```bash
IDS=()
for shard in 0 1 2 3; do
  ID=$(tilde sandbox run -r my-team/my-repo \
    --image python:3.12 --timeout 3600 -d \
    -e SHARD=$shard -- \
    python /sandbox/process_shard.py)
  IDS+=("$ID")
done

# Wait on all of them
for ID in "${IDS[@]}"; do
  tilde sandbox logs -r my-team/my-repo -f "$ID"
done
```

## Handling Approval-Required Repositories

When a repository requires human approval for agent commits, a clean sandbox exit leaves the commit *pending* until a reviewer approves it in the Tilde web UI. If the CLI prints an approval URL or pending-commit ID:

1. Surface it to the user verbatim.
2. Do not re-run the same job — that creates a second pending commit.
3. The changes are not visible in the repository until approved.
