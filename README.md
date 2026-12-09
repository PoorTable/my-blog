# My Blog

A static blog built with [Astro](https://astro.build), including:

- **Markdown/MDX posts** in `src/content/blog/`
- **RSS** at `/rss.xml` and a **sitemap** at `/sitemap-index.xml`
- **Search** at `/search`, powered by [Pagefind](https://pagefind.app) (index built at build time, no server)
- **Analytics** (optional): Cloudflare Web Analytics, cookieless, so no consent banner
- **Comments** (optional): [Giscus](https://giscus.app), stored in GitHub Discussions

## Commands

| Command | What it does |
|---|---|
| `npm install` | Install dependencies |
| `npm run dev` | Dev server at http://localhost:4321 (search index not available here) |
| `npm run build` | Build to `dist/` and generate the search index |
| `npm run preview` | Serve the built site locally (search works) |

## First things to edit

1. `astro.config.mjs`: set `site` to your real URL (used for RSS, sitemap, canonical links).
2. `src/consts.ts`: site title and description.
3. `src/components/Header.astro`: your social links (it ships with Astro's).
4. `src/components/Footer.astro`: your name.
5. `src/pages/index.astro` and `src/pages/about.astro`: your own text.
6. `src/content/blog/`: delete the sample posts and add your own.

## Writing a post

Create `src/content/blog/my-post.md` (or `.mdx` to use components):

```md
---
title: 'My first post'
description: 'One-line summary for lists, SEO and social cards'
pubDate: '2026-12-08'
heroImage: '../../assets/my-image.jpg'   # optional
---

Hello world.
```

## Optional features

Copy `.env.example` to `.env` and fill in what you want. Anything left empty stays off.

- **Analytics**: Cloudflare dashboard → Web Analytics → Add a site → copy the token into `PUBLIC_CF_ANALYTICS_TOKEN`. It loads only in production builds.
- **Comments**: make the repo public, enable Discussions, install the giscus app, then copy the four IDs from https://giscus.app.

Add the same variables in your host's environment settings too.

## Deploy

Push this folder to a GitHub repo, then pick one host:

**Cloudflare (recommended)**: Workers & Pages → Create → Import a Git repository.
- Build command: `npm run build`
- Output directory: `dist`

**Vercel**: New Project → import the repo. It detects Astro. Change the build command to `npm run build` if needed.

**Netlify**: Add new site → import repo. Build `npm run build`, publish `dist`.

Every push to `main` redeploys, and pull requests get preview URLs.

## Custom domain

Buy one from Cloudflare Registrar or Porkbun, add it in your host's "Custom domains" settings, then update `site` in `astro.config.mjs`.
