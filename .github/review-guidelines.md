# Review guidelines

The checklist and the risk rubric for the agent loop's PR review (`pr-review` skill). Edit this file to
change what the review looks for; the workflows don't need to change. The review reads the version on
`main`.

## What to check

1. **Does it do what the issue/PR says**, and nothing else. Scope creep (unrelated rewrites, drive-by
   refactors, reformatting) is a should-fix.
2. **The site still builds and works.** Check broken imports, bad front matter against
   `src/content.config.ts`, invalid MDX, broken internal links, wrong asset paths, missing `alt` text.
3. **Content.** No invented facts, links or dates. Prose changes are limited to what was asked. Spelling
   and grammar slips in new text are `consider`, not blockers.
4. **Astro/TypeScript.** Components follow the existing ones; no client JS where static HTML would do;
   no `any` where a type is easy; no unused props or dead code.
5. **Accessibility & SEO.** Headings in order, `alt` on images, links with meaning, titles and
   descriptions set, canonical/RSS/sitemap not broken.
6. **Security & privacy.** No secrets, tokens or personal data in the diff. No new third-party scripts or
   trackers. New external links to untrusted sites use `rel="noopener"`.
7. **Dependencies and config.** Any new or upgraded package, changed `astro.config.mjs`, `package.json`
   or lockfile needs a reason in the PR and is at least Medium.

## Severity

- **blocker**: the build fails, content is wrong or invented, a secret or tracker is added, the change
  does the opposite of what was asked.
- **should-fix**: a real defect or scope creep that a reviewer would not accept as is.
- **consider**: a non-blocking suggestion. Put it in the summary only, not in `findings`.

## Risk

- **Low**: content or copy edits, small style fixes, a new post, a small component change.
- **Medium**: layout or component changes across pages, routing, RSS/sitemap/search changes, anything
  with a visible effect on every page.
- **High**: dependencies, build or deploy config, `.github/`, `.claude/`, analytics, comments or any
  third-party embed, anything touching secrets or the agent loop itself. (The judge also raises these to
  High by path, whatever the review says.)
