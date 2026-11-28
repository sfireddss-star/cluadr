# Claude Manager

Windows desktop app (Electron) that manages several Claude Code accounts and runs the
[Caveman](https://github.com/JuliusBrussee/caveman) workflow with crash-safe checkpoints and automatic
resume after a usage limit resets.

## How it integrates (verified against Claude Code 2.1.332)

Nothing here is a private API. The app drives the official `claude` CLI only:

| Need | Mechanism |
|---|---|
| Separate accounts | One `CLAUDE_CONFIG_DIR` per account. Claude Code keeps the login in that folder. |
| Login | `claude auth login` in its own console window. This app never sees the credentials. |
| Optional token login | Token from `claude setup-token`, encrypted with Windows DPAPI (Electron `safeStorage`), passed only as `CLAUDE_CODE_OAUTH_TOKEN` to the child process. |
| Status | `claude auth status --json` |
| Caveman install | `claude plugin marketplace add JuliusBrussee/caveman`, `claude plugin install caveman@caveman` (asks you first) |
| Caveman init | `/caveman` in the terminal runs the plugin skill `/caveman:caveman` in a headless session; the `system/init` event must list the `caveman` plugin and skill, or the run is refused |
| Prompts | `claude -p --output-format stream-json --verbose --resume <session>` |
| Usage limit | `rate_limit_event` with `status: "rejected"` and `resetsAt` (epoch seconds). Fallback: limit text in an error result. |

Usage figures on the Accounts page are only what Claude Code itself reports in `rate_limit_event`.

## Install

Prerequisites: Windows 10/11 x64, [Claude Code](https://claude.com/product/claude-code) installed (`claude --version` works), Node.js 22+ only if you build from source.

Installer: run `build-installer.bat` (or push a `v*` tag / run the **Build Windows installer** workflow on GitHub). The setup `.exe` lands in `dist\`.

From source: `npm install`, then `npm start`.

## First run

1. **Accounts** > Add account > sign in in the console window that opens > Verify.
2. New project.
3. **Caveman Terminal**: type `/caveman`. If the plugin is missing, you are asked before it is installed.
4. Type the project prompt in the right panel > Execute.
5. Pause / Stop / Resume at any time. `/help` lists the commands.

## Usage limits and account switching

On a limit the app stops the run, saves a checkpoint and a continuation summary, waits for the reset time (plus a safety margin), verifies login and workspace state, then resumes the same Claude session with a prompt that lists completed tasks as "do not redo".

**The app never switches accounts by itself.** It waits on the same account. Switching is a manual button; the project then continues in a new session from the checkpoint. Do not use this app to evade usage limits on accounts you are not entitled to use that way.

## Project workspace (per project, under `%APPDATA%\Claude Manager\data\projects\<id>\`)

`project_state.json`, `conversation_context.md`, `execution_history.json`, `completed_tasks.json`, `pending_tasks.json`, `checkpoint/`, `logs/`, `generated_files/`.
Checkpoints are the source of truth: numbered files, atomic write (temp + fsync + rename), SHA-256 checked. A torn or tampered newest file is skipped and the previous valid one is used. The other files are projections.

## Settings

Permission mode (default `acceptEdits`), allowed tools (default `Read,Edit,Write,Glob,Grep`; add Bash patterns deliberately), auto-resume, safety margin, network retries, stall timeout, checkpoints kept, Caveman source.

## Tests

- `npm test`: 44 tests: atomic writes, torn/tampered checkpoints, SIGKILL of the whole app mid-run then recovery, usage limit then wait then resume, restart while waiting, pause/stop, auth and network failures, session-lost fallback, manual account switch, credential leak scan. Uses a scripted stand-in for `claude` that emits the real stream-json shapes.
- `npm run test:real`: real `claude` binary in an isolated profile (auth status, plugin list, real Caveman install). `CM_REAL_RUN=1` adds one small paid end-to-end run.
- `npm run test:gui`: loads the real renderer in Chromium (needs `playwright`).

## Known limits

- A real usage limit cannot be triggered on demand, so that path is tested with the scripted stand-in, not a live limit.
- Task tracking relies on Claude's `TodoWrite`/`TaskCreate` tool calls. Work Claude does without a task list is still checkpointed by file, but not by task.
- Resume-after-limit assumes the reset time Claude reports is accurate.
