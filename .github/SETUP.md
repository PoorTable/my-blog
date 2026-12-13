# Setting up the agent factory: step by step

Do these in order. Steps 1–5 are one-time. Replace `PoorTable/my-blog` if the repo moves.
Everything is safe to leave half-done: with `AGENT_LOOP_MODE` unset, no agent workflow runs.

## 0. Merge the pull request that adds the factory

The workflows, scripts, schemas and skills the agents use are read from `main`, so nothing works until this
PR is merged. Review it as you would any workflow change: it is the one thing the loop itself can never
merge (it touches `.github/`, which is always High risk).

## 1. Install the Claude GitHub App

1. Open https://github.com/apps/claude and click **Install** (or **Configure** if you have it).
2. Choose **Only select repositories** → `my-blog`. Grant it.

The issue and fix agents push branches and open PRs with this app's token. Without it they can't push.

## 2. Create the Claude token and save it as a secret

1. In a terminal on your computer, run:
   ```bash
   claude setup-token
   ```
   Sign in if asked. It prints a long-lived OAuth token. Copy it. Don't paste it into chat, an issue or a file.
2. Save it as a repo secret (the command asks for the value, paste it there):
   ```bash
   gh secret set CLAUDE_CODE_OAUTH_TOKEN -R PoorTable/my-blog
   ```
3. Optional, for Dependabot PRs to get reviewed: Dependabot has its own secret store. Settings →
   Secrets and variables → **Dependabot** → New repository secret → the same name and value.

## 3. Create the labels

```bash
.github/scripts/create-labels.sh PoorTable/my-blog
```

Creates `approved`, `agent`, `in-progress`, `needs-human`, `hold`, `fix-round-1…3`, `suggestion`,
`agent-audit` and `audit-summary`. Safe to re-run.

## 4. Protect `main`

Settings → **Rules** → **Rulesets** → New branch ruleset:

- Name: `main: CI must pass`. Enforcement: Active. Target: the default branch.
- Check **Require a pull request before merging** and **Require status checks to pass**; add the check
  `build` (it appears after CI has run once on a PR).
- Block force pushes and deletions.
- Leave yourself (repo admin) in the bypass list so you can merge your own PRs.

Why: the agents push to `claude/*` branches, never to `main`. The ruleset keeps it that way even if a
script has a bug.

## 5. Check the Actions settings

Settings → Actions → General:

- **Workflow permissions:** Read repository contents and packages permissions (each workflow asks for
  what it needs).
- **Fork pull request workflows:** Require approval for all outside collaborators.

## 6. Turn the factory on, in `comment` mode

```bash
gh variable set AGENT_LOOP_MODE --body comment -R PoorTable/my-blog
```

| Mode | What runs |
|---|---|
| `off` / unset | Nothing |
| `comment` | The issue agent, review and judge (the judge only writes its decision, it starts no fixes); daily suggestions; weekly audit |
| `fix` | Also fix rounds. The judge still never merges ("would merge") |
| `merge` | The judge merges clean, low-risk PRs. Needs step 9 |

## 7. First run: do a small task by hand

1. Create an issue with a small, concrete request, for example *"Add a one-line description to the About
   page"*.
2. Add the **`approved`** label. This is your approval: nothing starts without it.
3. Open the **Actions** tab. **Agent issue** starts. It takes about 5–15 minutes.
4. It opens a PR from `claude/issue-<n>` with the label `agent`. **CI** runs `build`, then a **Claude
   review** comment appears, then **Agent judge** posts its decision as a comment.
5. In `comment` mode you merge by hand. Read the diff, then merge as usual.

If it stops, the issue or PR gets `needs-human` and a comment that says why. See *Troubleshooting*.

## 8. Try the scheduled jobs once by hand

```bash
gh workflow run daily-suggestions.yml -R PoorTable/my-blog
gh workflow run weekly-audit.yml -R PoorTable/my-blog
```

- Daily suggestions files 0–2 issues labeled `suggestion`. To have the agent do one: add `approved`. To
  dismiss it: close it.
- The audit posts nothing in a week without loop activity (that is expected on day one).
- After this they run on their own: suggestions daily at 06:23 UTC, the audit Mondays at 05:41 UTC.

## 9. Move up when you trust it

1. Watch a handful of judge comments. When "would merge" and "waiting for you" match what you would have
   done, switch to `fix` (agents repair their own PRs, up to 3 rounds):
   ```bash
   gh variable set AGENT_LOOP_MODE --body fix -R PoorTable/my-blog
   ```
2. For `merge` you need a token the judge merges with. Merges made with the default token don't start
   workflows on `main` (a deploy, for example):
   - GitHub → Settings → Developer settings → Fine-grained tokens → **Generate new token**.
   - Resource owner: you. Repository access: **Only select repositories** → `my-blog`.
   - Permissions: **Contents: Read and write**, **Pull requests: Read and write**. Set a 90-day expiry.
   - Save it:
     ```bash
     gh secret set MERGE_TOKEN -R PoorTable/my-blog
     ```
   - Then:
     ```bash
     gh variable set AGENT_LOOP_MODE --body merge -R PoorTable/my-blog
     ```
   Put a reminder in your calendar for the token's expiry.

Even in `merge` mode PRs that touch `.github/`, `.claude/`, `package*.json`, `astro.config.*`, `CLAUDE.md`,
`AGENTS.md`, or more than 300 changed lines outside posts always wait for you.

## 10. Host the blog on Cloudflare

The blog is a static site. Cloudflare is free, has no bandwidth limit and gives every PR its own preview URL, which makes approving agent PRs much easier. `wrangler.jsonc` in the repo tells Cloudflare to publish `dist/`.

1. Sign in at <https://dash.cloudflare.com>, open **Workers & Pages**, then **Create**, and import the repository `PoorTable/my-blog` (authorize GitHub for that one repo only).
2. Project name `my-blog` (it must match `name` in `wrangler.jsonc`), build command `npm run build`, deploy command `npx wrangler deploy`. Leave the preview command and **Enable Preview builds** as they are. The Node version comes from `.node-version`.
3. Deploy. The first build takes a minute or two and gives you `https://my-blog.<your-subdomain>.workers.dev`.
4. Set the real address so the RSS feed, sitemap and canonical URLs are right: in the project, **Settings**, **Variables and secrets**, add the build variable `SITE_URL` = that address, then redeploy.
5. Every PR now gets a preview link. Open it before you merge an agent PR.

Later, with your own domain: **Settings**, **Domains & Routes**, add the domain, then change `SITE_URL` to `https://yourdomain.com`. Ad networks such as AdSense generally want your own domain.

Cloudflare pulls the code itself, so no Cloudflare token goes into GitHub and the agent workflows never touch your hosting account.

## 11. Daily mobile digest

`daily-digest.yml` opens a pull request each morning with an article about what is new in iOS, Android and React Native, the mobile community, and productivity and AI tools for mobile engineers. You merge the ones you like.

1. Let Actions open pull requests: repo **Settings**, **Actions**, **General**, **Workflow permissions**, tick **Allow GitHub Actions to create and approve pull requests**, Save.
2. Create the `digest` label (safe to rerun):
   ```bash
   .github/scripts/create-labels.sh PoorTable/my-blog
   ```
3. Try it:
   ```bash
   gh workflow run daily-digest.yml -R PoorTable/my-blog
   ```
   After a few minutes a PR "content: daily digest ..." appears. Open its Cloudflare preview, read it, check the sources, then merge or close.
4. To pause it: `gh variable set DIGEST_ENABLED --body false -R PoorTable/my-blog`.

There is a second one for AI news, `daily-ai-digest.yml` (05:37 UTC). It needs no extra setup. Try it with `gh workflow run daily-ai-digest.yml -R PoorTable/my-blog`; pause it with the variable `AI_DIGEST_ENABLED=false`.

## Everyday use

| You want to | Do this |
|---|---|
| Have the agent do a task | Open an issue, add `approved` |
| Do one of the daily ideas or an audit finding | Add `approved` to that issue |
| Dismiss an idea | Close the issue |
| Ask for changes on an agent PR | Submit **Request changes** on the PR (starts a fix run) |
| Ask Claude something, ad hoc | Comment `@claude …` on an issue or PR |
| Keep the agent away from one PR | Add `hold` (remove it to let the judge look again) |
| Retry a declined issue | Remove `needs-human` and `approved`, then add `approved` again |
| Stop everything | `gh variable set AGENT_LOOP_MODE --body off -R PoorTable/my-blog` |

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| Nothing happens after adding `approved` | `AGENT_LOOP_MODE` is unset/`off`; or the label was added by someone other than you; or this PR isn't merged yet |
| The agent run fails at "Fix with Claude" with an auth error | `CLAUDE_CODE_OAUTH_TOKEN` missing or expired (redo step 2); or the Claude App isn't installed on this repo (step 1) |
| Agent branch is pushed but CI doesn't start | The push wasn't made with the Claude App token; check the App's installation |
| Judge says "no review comment yet" and never moves on | The `review` job failed; open the CI run. It also fails on a fork PR or a draft |
| Judge says "waiting" forever | CI is still running, or the review is for an older commit; push or re-run the judge: `gh workflow run agent-judge.yml -f pr=<n> -f force=true` |
| PR labeled `needs-human` | Read the comment: the loop hit a cap, a High-risk path, or couldn't finish. Fix it yourself, or remove `needs-human` to let the judge look again |
| `Lint automation` fails on this PR | The linters (actionlint, zizmor, shellcheck) found something in the new files; it is not a required check, but fix the findings |
| "daily Claude budget used" | The cap is 20 automated runs per 24 h; raise it with `gh variable set AGENT_DAILY_CLAUDE_RUNS --body 40` |

Transcripts of every Claude run (secrets redacted) are in the run's **Artifacts** for 14 days: open them
when you want to see what the agent did and why.
