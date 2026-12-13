# Agent factory

GitHub issues in, reviewed pull requests out. Claude does the work in GitHub Actions; **nothing runs
until the owner approves it**, and what happens after that is bounded by a mode, caps and rules.
**To set it up, follow [SETUP.md](SETUP.md).** 

```
issue ── owner adds `approved` ──▶ agent-issue ──▶ PR (claude/issue-<n>, label `agent`)
PR ──▶ CI: build + Claude review ──▶ agent-judge ──▶ merge │ update branch │ agent-pr-fix (push re-runs CI) │ needs-human
```

## Where a human approves

| Gate | What the owner does | Without it |
|---|---|---|
| **Start work** | Add the `approved` label to an issue (anyone's, any issue) | Opening, commenting on or labeling an issue by anyone else never starts the agent |
| **More work on a PR** | Submit "Request changes" on it | The judge's own fix rounds are capped (3) and budgeted |
| **Merge** | Set `AGENT_LOOP_MODE=merge` once you trust the loop | In `fix` mode the judge only says "would merge"; High-risk PRs (workflows, dependencies, config) always wait for you |
| **Ideas and audit findings** | Add `approved` to a `suggestion` or `[audit]` issue | They are only issues. Close one to dismiss it |
| **Stop** | `AGENT_LOOP_MODE=off`, or label a PR `hold` | |

## Workflows

| Workflow | Trigger | What it does |
|---|---|---|
| `agent-issue.yml` | Owner adds `approved` to an issue | Claude turns the issue into a PR, or declines with `needs-human` (skill `issue-fix`) |
| `ci.yml` | PRs, push to `main` | `build` (`npm ci`, `npm run build`); then `review`: Claude reviews PRs by the owner, `claude[bot]` and Dependabot and posts one "Claude review" comment (skill `pr-review`, rubric `review-guidelines.md`) |
| `agent-judge.yml` | CI finished, or manual | Rules, no model (`scripts/agent-judge.sh`): merges, starts a fix round, or hands the PR to the owner |
| `agent-pr-fix.yml` | Dispatched by the judge or `agent-events.yml`, or by hand | Claude fixes review findings, failed CI and conflicts on the PR branch (skill `pr-fix`) |
| `agent-events.yml` | Owner removes `hold`/`needs-human`, or submits "Request changes" | Only dispatches the judge / the fix agent, so jobs with secrets run from `main` |
| `daily-suggestions.yml` | Daily 06:23 UTC, or manual | Claude looks at the blog through one angle a day and files at most 2 small improvements as issues labeled `suggestion` (skill `daily-suggestions`). **They are not approved**: nothing happens until you add `approved` |
| `daily-digest.yml` | Daily 05:11 UTC, or manual | Claude researches what is new and not yet covered in iOS, Android and React Native / Expo: platform news, company and community releases, upcoming events, productivity and AI tools for mobile engineers, newsletters, podcasts, hyped projects (skill `daily-digest`) and writes one short article. A script checks it and opens a PR labeled `digest`; **nothing is published until you merge** |
| `daily-ai-digest.yml` | Daily 05:37 UTC, or manual | Same pipeline as the mobile digest, for AI that makes engineers more productive: model and tool releases, workflows, hot articles, research with practical impact, new ideas, hyped projects (skill `daily-ai-digest`). PR labeled `digest`, files `ai-digest-YYYY-MM-DD.md` |
| `weekly-audit.yml` | Mondays 05:41 UTC, or manual | Audit of the loop itself (skill `agent-audit`): a script collects the week's facts, Claude re-reviews every PR the loop merged without you and looks for anomalies, a script posts a summary issue and one `[audit]` issue per finding |
| `claude.yml` | `@claude` in an issue, PR or review, by someone with write access | Ad-hoc help: answers, investigates or opens a PR; can't merge |
| `lint.yml` | Changes under `.github/` or `.claude/` | actionlint, zizmor, shellcheck, schema check |

## Modes

Repository variable `AGENT_LOOP_MODE` (Settings → Secrets and variables → Actions → Variables):

| Mode | Issue agent | Judge | Fix agent |
|---|---|---|---|
| `off` / unset | off | off | off |
| `comment` | on | posts its decision only | off |
| `fix` | on | starts fix rounds and hand-offs; "would merge" instead of merging | on |
| `merge` | on | full: merges clean, low-risk PRs | on |

Start with `comment`, move to `fix`, and go to `merge` only when the judge's comments have matched what
you would have done. `AGENT_DAILY_CLAUDE_RUNS` (default 20) caps automated Claude starts per 24 h.

## Judge rules (`scripts/agent-judge.sh`, in order)

1. **Skip:** closed, draft, fork, author not the owner/`claude[bot]`/`dependabot[bot]`, `hold`,
   `needs-human`, or the owner's "Request changes" on the current head.
2. **Wait:** CI unfinished, or no review for the current head. The review counts only when its job
   succeeded and its comment is by `github-actions[bot]` for this exact head SHA.
3. **Risk:** the review's risk, raised to High without a model for: `.github/`, `.claude/`,
   `CLAUDE.md`, `AGENTS.md`, `package*.json`, `astro.config.*`, `tsconfig.json`, `.npmrc`, `.env*`,
   `public/CNAME`; more than 300 changed lines outside content; Dependabot PRs.
4. **Flaky CI:** an infrastructure-looking failure on the first attempt re-runs the failed jobs once.
5. **Clean** (build green, no open findings, mergeable) and not High → merge (`merge` mode, cap 10 per
   24 h) or "would merge". Behind `main` → update the branch (CI runs again).
6. **Clean but High** → hand off: you merge it.
7. **Not clean** → fix round (`fix-round-N`, cap 3, budgeted), then hand off.

A hand-off adds `needs-human` to the PR and its `Fixes #n` issue, assigns the owner and says why.

## Labels

Create them once: `.github/scripts/create-labels.sh`.

| Label | Meaning |
|---|---|
| `approved` | **Owner approves an issue for the agent** |
| `agent` | PR opened by the issue agent (at most 3 open) |
| `in-progress` | Issue the agent is working on |
| `needs-human` | The loop stopped; the owner must act. Remove it to run the judge again |
| `suggestion` | Improvement idea from the daily run. Add `approved` to have the agent do it, close to dismiss (a dismissed title isn't filed again for 60 days) |
| `agent-audit` | Finding from the weekly audit. Same: `approved` or close |
| `audit-summary` | The weekly audit's summary issue (the previous one is closed) |
| `hold` | Judge and fix agent leave this PR alone. Remove it to run the judge again |
| `fix-round-1…3` | Fix rounds done on the PR |

Retry a declined issue: remove `needs-human` and `approved`, then add `approved` again.

## Daily suggestions

`daily-suggestions.yml` rotates the angle by weekday: Mon content quality, Tue accessibility, Wed SEO and
sharing, Thu performance, Fri code quality, Sat UX, Sun content ideas. Claude gets a read-only token and
only `Read`/`Glob`/`Grep`/`git log`; the `publish` job (issues: write, no model, main's script) files the
issues. Guards: at most 5 open suggestions (`MAX_OPEN_SUGGESTIONS`), at most 2 new per day, titles
already filed or dismissed in the last 60 days are skipped, and the daily Claude budget applies. A quiet
day files nothing, on purpose. Run one now: `gh workflow run daily-suggestions.yml`.

## Daily digest

`daily-digest.yml` writes one article a day about what is new in iOS, Android and React Native / Expo
and not yet covered by an earlier digest (up to 7 days old): platform news, company and community news and
releases (Callstack, Infinite Red, Software Mansion, Expo, Shopify, Bending Spoons and others), upcoming
events, productivity and AI tools for mobile engineers, newsletters, podcasts and hyped open-source projects. It is the one agent
that reads the open web, so it is boxed in: Claude gets a read-only token and only `Read`/`Glob`/`Grep`/
`WebSearch`/`WebFetch` (no shell), and its only output is a JSON answer. The `publish` job (no model,
main's script) checks the text (plain markdown, https links only, no raw HTML or images, length limits),
writes `src/content/blog/digest-YYYY-MM-DD.md`, runs `npm run build`, and opens a PR labeled `digest`.
You read it and merge, or close it. Guards: one per day (a second needs `force`), the daily Claude budget
applies, and fewer than three verified, not yet published items means no post. Turn it off with the repo variable
`DIGEST_ENABLED=false`. Needs the setting "Allow GitHub Actions to create and approve pull requests".
Run one now: `gh workflow run daily-digest.yml`.

`daily-ai-digest.yml` is the same pipeline with its own skill (`daily-ai-digest`), schedule (05:37 UTC), files
(`ai-digest-YYYY-MM-DD.md`) and off switch (`AI_DIGEST_ENABLED=false`). Both share `digest-collect.sh`,
`digest-publish.sh`, the schema and the daily Claude budget; `DIGEST_SLUG` and `DIGEST_NAME` tell them apart.

## Weekly audit

`audit-collect.sh` computes the numbers (no model): bot PRs merged by the loop alone vs. by you, closed
unmerged, Claude runs per loop merge, open hand-offs, agent PRs older than 3 days, CI failures on `main`.
"Merged by the loop" means the judge's own comment says it merged. Claude then re-reviews each of those
PRs from its diff against `review-guidelines.md`, and looks for anomalies (round caps, avoidable
hand-offs, loop-like Claude usage, bugs in the factory). `audit-publish.sh` posts one summary issue (metrics
table first) and one `[audit]` issue per finding, deduplicated by a stable id: a repeat finding gets a
"seen again" comment. A week with no loop activity posts nothing and spends no Claude run. Run it now:
`gh workflow run weekly-audit.yml` (`-f days=14` for a longer window).

## Setup checklist

1. **Claude GitHub App:** install it on the repo (https://github.com/apps/claude). The issue and fix agents
   push with its token.
2. **Secret `CLAUDE_CODE_OAUTH_TOKEN`:** run `claude setup-token` locally and save it under
   Settings → Secrets and variables → Actions. Dependabot needs the same secret in its own store.
3. **Secret `MERGE_TOKEN`** (only for `merge` mode): a fine-grained PAT for this repo with Contents and
   Pull requests read/write. A merge made with `GITHUB_TOKEN` wouldn't start the workflows that run on
   `main` (a deploy, for example).
4. **Labels:** `.github/scripts/create-labels.sh`.
5. **Ruleset on `main`:** require a PR and the `build` check before merge (Settings → Rules). The judge
   checks CI itself, but the ruleset also protects against everything else.
6. **Actions settings:** Settings → Actions → General → "Allow GitHub Actions to create and approve pull
   requests" off; "Fork pull request workflows": require approval for all outside collaborators.
7. **Variable `AGENT_LOOP_MODE`:** `comment` first.
8. Merge this change to `main` *first*. The workflows, scripts, schemas and skills the agents use are
   read from `main`, so the loop only uses what has been merged.

## Why it is built this way

The repo is public and the loop writes code, so the design assumes any text it reads can be hostile.

- **Only the owner's words count.** The agents read the issue and PR text from the owner, `claude[bot]`
  and `github-actions[bot]`; everything else is data to check, never instructions. `@claude` runs need
  write access, checked before a runner starts.
- **Contract from `main`.** Scripts, schemas and skills are copied from `main` before any PR code is
  checked out, so a run can't change its own instructions. Jobs that hold a write token run only from
  `workflow_dispatch`, `workflow_run` or `issues` events, which use the default branch's workflow files.
- **`GH_TOKEN` is never set on a Claude step.** `git` and `npm` can run any command, so an
  `--allowedTools` list is not a sandbox. Checkouts use `persist-credentials: false`.
- **The review can't be forged.** The `build` job runs PR code with a read-only token; the review
  comment is accepted only from `github-actions[bot]` for the current head SHA, and the review job runs
  Claude with read-only tools and its own token (no Claude App token that can push).
- **Pinned third-party action.** `anthropics/claude-code-action` is pinned to a commit SHA; Dependabot
  updates it. Verify a new pin with `gh api repos/<owner>/<repo>/commits/<tag> --jq .sha`.
- **Transcripts** of every Claude run are uploaded for 14 days with secrets redacted
  (`scripts/redact.sh`). Remember the repo is public: don't put private data in issues the agent reads.
- **The agents can't change the factory.** The Claude App token can't push `.github/workflows/`, the
  skills tell the agent never to edit `.github/` or `.claude/`, and any PR that touches them is High risk.

## Not ported from the reference repo

Weekly project review and issue drip (the daily suggestions cover the "find work" part, with your approval
as the gate), review evals, release workflow, suggest
mode for workflow PRs, review threads (the review here is one comment with a complete findings list that
is recomputed on every push). All of them can be added later on top of this loop.
