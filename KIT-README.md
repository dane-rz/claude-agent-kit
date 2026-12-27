# Personal Claude Code agent kit

A set of 10 subagents and 16 slash-command skills for one person working on one project. It
supports a document-first workflow (requirements, design, plan, build, verify, review) without
tying you to a language, framework or hosting tool. Every skill checks its agent's report against
the files, diff or test output before it reports back to you.

## Workflow

```
/prd -> /review -> /doc-status <PRD> Approved
  -> /rfc -> /review -> /revise -> /doc-status <RFC> Approved
  -> /plan
  -> /execute (one phase per run; /pause at any time, /execute resumes)
  -> /verify [--fix]
  -> /review or /review-panel   (read-only; code findings go to /amend, doc findings to /revise)
  -> /finalize                   (local gate and PR description; push and PR only on request)
  -> /amend per PR review round, then /finalize again
  -> /doc-status <RFC> Implemented after the PR merges
```

Side paths:

- `/adr` records a decision and `/debt` records a shortcut. Either can feed `/rfc` once approved.
- `/revise` works through review feedback on any document (a `/review` report, pasted text or
  PR comments).
- `/quick` makes a small change with tests and no documents or work folder.
- `/commit` groups uncommitted changes into Conventional Commits for your approval.

## Skills

| Command | What it does | Agent used |
|---------|--------------|------------|
| `/prd <feature, problem or notes path>` | Size check, interview in the conversation, then writes a PRD | prd-writer |
| `/rfc <PRD/ADR/debt path or ID, or problem statement>` | Design with at least two options and a decision | rfc-writer (RFC mode) |
| `/adr <decision>` | Short record of one settled decision | rfc-writer (ADR mode) |
| `/debt <shortcut, optional paths>` | Debt note with cost of leaving it, fix outline and priority score | rfc-writer (debt mode) |
| `/revise <doc path or ID> [feedback \| report path \| PR]` | Proposes fix, answer, park or reject per item; applies only approved items | prd-writer or rfc-writer (Revise mode) |
| `/doc-status <path or ID> <Draft\|Approved\|Implemented\|Superseded> [by <newer>]` | Validates and records a status change; sets supersede links in pairs | none (done directly) |
| `/review [doc path or ID \| branch \| commit range \| path]` | Doc review against the rulebook, or code review of a diff the coordinator saves first (working diff if empty); ends by offering `/revise` for doc findings, or `/amend` (RFC work) or `/quick` (standalone) for code findings, and, when the target is in an open PR, posting the findings as inline or consolidated PR comments after you approve the text | doc-reviewer or code-reviewer |
| `/plan <RFC path or ID>` | Phased plan with a Plan versus code table, for an approved RFC | planner |
| `/execute <RFC-ID> [--phase N] [--commit]` | Runs the next phase, or resumes from the state file | executor (phase mode) |
| `/pause <RFC-ID>` | Writes resume notes and lists uncommitted files | none (done directly) |
| `/verify <RFC-ID> [--fix] [--save]` | Pass, fail or unverified per acceptance criterion; `--fix` sends each failure to the fixer, then re-checks | verifier, fixer |
| `/amend <RFC-ID> <PR number or link \| pasted feedback>` | Numbered amendment on the same branch, with tests and draft replies | executor (amendment mode) |
| `/finalize <RFC-ID>` | CI-equivalent build, lint and full tests; state completeness; drafts the PR description | verifier (gate mode) |
| `/quick <change> [--commit] [--log]` | Small change (about five files, no new abstraction or migration) with tests | executor (quick mode) |
| `/review-panel [PR link \| PR number \| branch]` | Lens-isolated panel (overengineering, correctness, conventions, logic) sized to the diff, then integration and skeptic passes; also re-reviews, up to three rounds | general-purpose or project expert agents, one per lens |
| `/commit [paths or note]` | Groups changes into logical commits with Conventional Commits messages, shows them for approval, then commits; pushes only on request, after a dry run | none (done directly) |

Use `/review` for small diffs and documents, and `/review-panel` for large or risky changes and
re-reviews.

## Agents

| Agent | Role | Edits files? |
|-------|------|--------------|
| prd-writer | Interviews and writes a PRD; Revise mode applies approved dispositions | docs only |
| rfc-writer | Modes: RFC, ADR, debt note, Revise | docs only |
| doc-reviewer | Reviews a document against the rulebook; numbered findings, handed to `/revise`. Read, Glob and Grep only | no |
| researcher | Answers code or outside questions with file references or links | no |
| planner | Checks the RFC against the code, writes phases, tasks and pattern files | plan file only |
| executor | Modes: phases (one per run, keeps state.md), amendments, quick | yes |
| fixer | One small fix per failed criterion, at most two files; escalates anything larger | yes, never commits |
| verifier | Modes: verify (pass or fail with evidence), re-check (one criterion after a fix), gate (finalize checks) | no source edits; reports under `.claude/work/` when asked |
| code-reviewer | Correctness first, then conventions; reads the diff file it is given; numbered findings by severity, handed to the executor. Read, Glob and Grep only | no |
| test-writer | Unit and integration tests in the repository's existing style | tests only |

You can also call any agent directly, for example "use the test-writer agent to cover
src/dates.ts".

## Documents

| Type | Folder | ID | Lifecycle |
|------|--------|----|-----------|
| PRD (what and why) | `docs/prd/` | PRD-NNNN | Draft → Approved → Implemented |
| RFC (how) | `docs/rfc/` | RFC-NNNN | Draft → Approved → Implemented |
| ADR (one decision) | `docs/adr/` | ADR-NNNN | Draft → Approved |
| Debt note (a shortcut to pay off) | `docs/debt/` | DEBT-NNNN | Draft → Approved → Implemented |

- One number sequence covers all four folders, so IDs never collide. File names are
  `NNNN-short-slug.md`.
- Frontmatter: `id`, `title`, `status`, `created`, `updated`, and `links` with `source`,
  `related`, `supersedes` and `superseded_by`.
- Any document can become Superseded; Superseded is final. Approved back to Draft, or skipping a
  step, needs your confirmation.
- Debt notes carry a priority score of impact × (6 − effort), each rated 1 to 5, so 1 to 25; higher means pay it off sooner.
- `.claude/docs-kit/doc-standards.md` is the shared rulebook: numbering, frontmatter, statuses,
  shared writing rules and a checklist per type. Writers and `doc-reviewer` both follow it.

## Work files

`.claude/work/<RFC-ID>/` holds:

- `plan.md`: phases, tasks, pattern files, commands, acceptance criteria coverage, and the
  Plan versus code table;
- `state.md`: phases, amendments, departures from the plan, review rounds, open issues and
  resume notes;
- `replies-amendment-N.md`: draft replies for each amendment;
- `pr-description.md`: drafted by `/finalize`;
- `verification.md`: optional, with `/verify --save`.

`/review` saves the diff and changed-file list it hands the code-reviewer under
`.claude/work/review/`. `/quick --log` adds a line to `.claude/work/quick-log.md`. Consider adding `.claude/work/` to the
project's `.gitignore`.

## Safety defaults

- Nothing is pushed, posted or opened as a PR without your explicit request. This includes
  `/amend`, `/pause` and `/finalize`.
- Commits happen only when allowed: `--commit`, "Commits allowed: yes" in the state file, or you
  say so.
- `/verify` changes nothing without `--fix`. The fixer never commits. Failed criteria are fixed
  through `/verify --fix` or the executor (a follow-up phase or `/amend`), never `/quick`, so the
  fix is recorded in `state.md`.
- Never `git stash`; never `git add -A` (explicit paths only).
- Review findings and PR replies are drafts until you approve them. Reviewers never edit or
  post; an editing agent applies only the findings you pick, and only the coordinator posts PR
  comments, after you approve the exact text.
- The executor stops after each phase for review.

## Install

Run these from the export folder.

For all projects (user level):

```sh
mkdir -p ~/.claude
cp -R .claude/agents .claude/skills .claude/docs-kit ~/.claude/
```

For one project only:

```sh
mkdir -p /path/to/project/.claude
cp -R .claude/agents .claude/skills .claude/docs-kit /path/to/project/.claude/
```

Project files take precedence over user-level files with the same name, and agents look for the
rulebook in the project first. Start a new session after copying, then run `/agents` to confirm
the agents are listed.

`.claude/CLAUDE.md`, `.claude/settings.json` and `.claude/statusline-command.sh` in the export are
personal preferences, separate from the kit. Copy them to `~/.claude/` only if you want them. The
status line needs `jq`.
