# Data Operations Reference

Detailed reference for `cp`, `ls`, and `rm` commands. All require an active session (except `repository ls`).

## cp — Copy Objects

### Direction

The position of the `cb://` URI determines the direction:

- **Upload:** local path is `src`, `cb://` URI is `dst`
- **Download:** `cb://` URI is `src`, local path is `dst`

Exactly one argument must be a `cb://` URI. Using two `cb://` URIs or two local paths is an error.

### Single File

```bash
# Upload
cerebral cp --session $SESSION_ID ./report.csv cb://organization/repository/reports/report.csv

# Download
cerebral cp --session $SESSION_ID cb://organization/repository/reports/report.csv ./report.csv
```

### Download to stdout

Use `-` as the destination to write file contents to stdout. Useful for piping into other commands:

```bash
cerebral cp --session $SESSION_ID cb://organization/repository/config.json - | jq .
```

### Recursive Operations

Use `-r` for directories. The trailing path structure is preserved:

```bash
# Upload everything in ./data/ to the data/ prefix
cerebral cp --session $SESSION_ID -r ./data/ cb://organization/repository/data/

# Download everything under data/ prefix to ./local-data/
cerebral cp --session $SESSION_ID -r cb://organization/repository/data/ ./local-data/
```

- Uploads walk the local directory tree and upload every file.
- Downloads list all objects under the prefix and download each one.
- Missing local directories are created automatically on download.

### Verbose Mode

Add `-v` to see per-file progress on stderr:

```bash
cerebral cp --session $SESSION_ID -v -r ./data/ cb://organization/repository/data/
# stderr: upload: ./data/file1.csv -> data/file1.csv
# stderr: upload: ./data/file2.csv -> data/file2.csv
# stderr: Uploaded 2 files.
```

### Partial Failures

Recursive operations continue past individual file errors. The summary on stderr reports how many succeeded and failed:

```
Error uploading ./data/bad-file.csv: <error details>
3 of 4 files failed to upload
```

Exit code is `1` if any file failed.

### Concurrency

Recursive operations run up to `CEREBRAL_CLI_MAX_CONCURRENCY` parallel transfers (default: 16). Increase for many small files, decrease for very large files or rate-limited networks:

```bash
export CEREBRAL_CLI_MAX_CONCURRENCY=32
```

## ls — List Objects

```bash
cerebral ls --session $SESSION_ID cb://organization/repository[/prefix/]
```

### Output Format

Objects are listed with timestamp, size, and path:

```
2024-01-15T10:30:00Z       12345  data/file1.csv
2024-01-15T10:31:00Z       67890  data/file2.csv
                             PRE  data/subdir/
```

Lines with `PRE` are prefixes (directory-like groupings), not objects.

### Prefix Filtering

Append a path to the URI to filter by prefix:

```bash
cerebral ls --session $SESSION_ID cb://organization/repository/data/2024/
```

### Recursive Listing

By default, `ls` groups objects by `/` delimiter (like directories). Use `-r` for a flat listing of all objects:

```bash
cerebral ls --session $SESSION_ID -r cb://organization/repository
```

### Limiting Results

```bash
cerebral ls --session $SESSION_ID --max-results 50 cb://organization/repository
```

Results are paginated internally. The `--max-results` flag stops output after the specified count regardless of how many objects exist.

## rm — Delete Objects

All deletes are staged in the session and only take effect on commit.

### Single Object

```bash
cerebral rm --session $SESSION_ID cb://organization/repository/data/old-file.csv
```

A path is required — you cannot delete at the repository root without a path.

### Recursive Delete

Use `-r` to delete all objects under a prefix:

```bash
cerebral rm --session $SESSION_ID -r cb://organization/repository/data/old-version/
```

This lists all objects under the prefix and deletes them in batches of 1000. The summary on stderr reports total deleted objects:

```
Deleted 42 objects.
```

If no objects match the prefix, the command prints a message to stderr and exits successfully:

```
No objects found under cb://organization/repository/data/old-version/
```
