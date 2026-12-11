---
title: 'Hello, world'
description: 'Why this blog exists, and what it runs on.'
pubDate: 'Dec 11 2026'
---

This is the first post on my new blog. I will use it to write down what I learn while building apps and tools, mostly with AI agents doing a good share of the typing.

## What to expect

- Notes from building mobile apps with Expo and React Native.
- Experiments with AI agents that pick up work from GitHub issues.
- Small lessons: what worked, what broke, and what I would do differently.

## How the blog is built

The site is a static [Astro](https://astro.build) project. Cloudflare serves it, and every pull request gets its own preview link before it goes live.

Part of the work is done by an automated loop on GitHub. It files improvement ideas as issues, but it only starts working on one after I add an `approved` label. It then opens a pull request, a second agent reviews it, and I decide what gets merged. The agents suggest and draft. I stay in charge of what ships.

More soon.
