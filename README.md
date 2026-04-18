# Tilde CLI Skill for Claude Code

A [Claude Code skill](https://docs.anthropic.com/en/docs/claude-code) that teaches Claude to run sandboxed commands on [Tilde](https://tilde.run) using the `tilde` CLI.

## What It Does

This skill teaches Claude how to:

- List accessible Tilde repositories
- Run one-shot commands in sandboxes with `tilde exec`
- Open interactive shells for debugging with `tilde shell`
- Start detached jobs and monitor them with `tilde sandbox run -d`, `sandbox info`, and `sandbox logs`
- Understand Tilde's transactional commit model (writes under `/sandbox` commit atomically on clean exit)
- Handle approval flows for repositories that require human review of agent commits

## Prerequisites

1. **Claude Code** installed and running
2. **Tilde CLI** (`tilde`) installed and on your PATH (`curl -fsSL https://tilde.run/install | sh`)
3. **Agent API key** set via `export TILDE_API_KEY=tak-your-key-here`

## Installation

### Quick Install

```bash
git clone https://github.com/tilderun/tilde-skill.git
cd tilde-skill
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
mkdir -p ~/.claude/skills/tilde
cp SKILL.md SANDBOXES.md COMMANDS.md WORKFLOWS.md ~/.claude/skills/tilde/
```

## Usage

Once installed, Claude automatically uses the skill when you ask about running commands on Tilde. Examples:

- "List all my Tilde repositories"
- "Run `pytest` in a python-3.12 sandbox on my-team/my-repo"
- "Open a shell in my-team/my-repo so I can debug"
- "Start a long training job in my-team/my-repo and follow its logs"

## File Descriptions

| File | Purpose |
|---|---|
| `SKILL.md` | Main skill definition — command overview, operating rules, prerequisites |
| `SANDBOXES.md` | Sandbox lifecycle — commit semantics, detached jobs, timeouts, approval flow |
| `COMMANDS.md` | Full command reference — exec, shell, sandbox run/info/logs, repository ls |
| `WORKFLOWS.md` | Recipes — quick commands, detached jobs, debugging, pipelines, cross-repo |
| `install.sh` | Installation script |

## License

Apache License 2.0
