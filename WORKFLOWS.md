# Common Workflows

Recipes for typical Cerebral operations. Each workflow shows the complete sequence of commands including session setup and cleanup.

## Explore a Repository

Browse what data exists. This is read-only, so rollback the session afterward.

```bash
# List all repositories you can access
cerebral repository ls

# Start a session to explore one repository
SESSION_ID=$(cerebral session start cb://organization/repository)

# List top-level contents
cerebral ls --session $SESSION_ID cb://organization/repository

# Drill into a prefix
cerebral ls --session $SESSION_ID cb://organization/repository/data/

# Flat listing of everything
cerebral ls --session $SESSION_ID -r cb://organization/repository

# Done exploring — rollback since nothing was modified
cerebral session rollback --session $SESSION_ID cb://organization/repository
```

## Download Data for Analysis

Download files to the local filesystem for processing.

```bash
SESSION_ID=$(cerebral session start cb://organization/repository)

# Download a single file
cerebral cp --session $SESSION_ID cb://organization/repository/data/dataset.csv ./dataset.csv

# Or download an entire directory
cerebral cp --session $SESSION_ID -r cb://organization/repository/data/ ./local-data/

# Rollback — downloads don't modify the repository
cerebral session rollback --session $SESSION_ID cb://organization/repository
```

## Upload a New Data Version

Upload local files as a new version of the data.

```bash
SESSION_ID=$(cerebral session start cb://organization/repository)

# Upload a single file
cerebral cp --session $SESSION_ID ./results.csv cb://organization/repository/results/results.csv

# Or upload a directory recursively
cerebral cp --session $SESSION_ID -r ./output/ cb://organization/repository/output/

# Commit with a descriptive message
cerebral session commit --session $SESSION_ID -m "Add Q4 2024 analysis results" cb://organization/repository
```

## Replace Data (Delete Old + Upload New)

Replace an existing dataset with a new version in a single atomic commit.

```bash
SESSION_ID=$(cerebral session start cb://organization/repository)

# Delete the old data
cerebral rm --session $SESSION_ID -r cb://organization/repository/data/v2/

# Upload the replacement
cerebral cp --session $SESSION_ID -r ./new-data/ cb://organization/repository/data/v2/

# Commit — both delete and upload are applied atomically
cerebral session commit --session $SESSION_ID -m "Replace v2 dataset with corrected version" cb://organization/repository
```

## Clean Up Stale Data

Remove objects that are no longer needed.

```bash
SESSION_ID=$(cerebral session start cb://organization/repository)

# Check what will be deleted
cerebral ls --session $SESSION_ID cb://organization/repository/temp/

# Delete it
cerebral rm --session $SESSION_ID -r cb://organization/repository/temp/

cerebral session commit --session $SESSION_ID -m "Remove temporary processing artifacts" cb://organization/repository
```

## List All Repositories

This is the only operation that does not require a session.

```bash
# All accessible repositories
cerebral repository ls

# Repositories in a specific organization
cerebral repository ls my-organization
```

## Data Pipeline / ETL

Download data, process it locally, upload the results.

```bash
# Download source data
SRC_SESSION=$(cerebral session start cb://organization/source-repository)
cerebral cp --session $SRC_SESSION -r cb://organization/source-repository/raw/ ./raw-data/
cerebral session rollback --session $SRC_SESSION cb://organization/source-repository

# Process locally (your pipeline here)
python transform.py --input ./raw-data/ --output ./processed/

# Upload results to a different repository
DST_SESSION=$(cerebral session start cb://organization/dest-repository)
cerebral cp --session $DST_SESSION -r ./processed/ cb://organization/dest-repository/processed/
cerebral session commit --session $DST_SESSION -m "ETL: transform raw data from source-repository" cb://organization/dest-repository
```

## Cross-Repository Transfer

Copy data from one repository to another. Requires two sessions (one per repository).

```bash
# Download from source
SRC_SESSION=$(cerebral session start cb://organization/source-repository)
cerebral cp --session $SRC_SESSION -r cb://organization/source-repository/data/ ./transfer/
cerebral session rollback --session $SRC_SESSION cb://organization/source-repository

# Upload to destination
DST_SESSION=$(cerebral session start cb://organization/dest-repository)
cerebral cp --session $DST_SESSION -r ./transfer/ cb://organization/dest-repository/data/
cerebral session commit --session $DST_SESSION -m "Copy data from source-repository" cb://organization/dest-repository

# Clean up local transfer directory
rm -rf ./transfer/
```
