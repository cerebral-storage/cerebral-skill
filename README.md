# Cerebral CLI Skill for Claude Code

A [Claude Code skill](https://docs.anthropic.com/en/docs/claude-code) that enables Claude to manage data in [Cerebral Storage](https://cerebral.storage) repositories using the `cerebral` CLI.

## What It Does

This skill teaches Claude how to:

- List repositories and browse their contents
- Upload and download files (single or recursive)
- Delete objects and manage data versions
- Use Cerebral's session-based workflow (start → stage → commit/rollback)
- Handle approval flows for repositories that require human review

## Prerequisites

1. **Claude Code** installed and running
2. **Cerebral CLI** (`cerebral`) installed and on your PATH ([releases](https://github.com/cerebral-storage/cerebral-cli/releases))
3. **API key** set via `export CEREBRAL_API_KEY=cak-your-key-here`

## Installation

### Quick Install

```bash
git clone https://github.com/cerebral-storage/cerebral-skill.git
cd cerebral-skill
./install.sh
```

### Project-Level Install

To install for a specific project only:

```bash
./install.sh --project
```

### Manual Install

Copy the skill files to your Claude Code skills directory:

```bash
mkdir -p ~/.claude/skills/cerebral
cp SKILL.md SESSIONS.md DATA-OPS.md WORKFLOWS.md ~/.claude/skills/cerebral/
```

## Usage

Once installed, Claude will automatically use the skill when you ask about Cerebral data operations. Examples:

- "List all my Cerebral repositories"
- "Download the training data from cb://my-org/datasets/training/"
- "Upload the files in ./output/ to cb://my-org/results/v2/"
- "What's in cb://my-org/models/latest/?"

## File Descriptions

| File | Purpose |
|---|---|
| `SKILL.md` | Main skill definition — command reference, session rules, prerequisites |
| `SESSIONS.md` | Session lifecycle — start, commit, rollback, approval flow, error recovery |
| `DATA-OPS.md` | File operations — cp, ls, rm with all flags and edge cases |
| `WORKFLOWS.md` | Workflow recipes — explore, upload, download, replace, ETL, cross-repo |
| `install.sh` | Installation script |

## License

Apache License 2.0
