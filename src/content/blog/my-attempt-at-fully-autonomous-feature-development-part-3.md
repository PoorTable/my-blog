---
title: 'My Attempt at Fully Autonomous Feature Development — Part 3'
description: 'The tab bar functioned correctly. Likewise, the subsequent screens did. By the fifteenth pull request, I began to feel a sense of confidence about this project.'
pubDate: 'Jun 21 2026'
series: 'My attempt at fully autonomous feature development'
seriesPart: 3
tags: ['ai-agents', 'react-native']
heroImage: '../../assets/blog/autonomous-part-3.jpg'
---

The tab bar functioned correctly. Likewise, the subsequent screens did. By the fifteenth pull request, I began to feel a sense of confidence about this project.

However, it subsequently encountered unexpected and innovative failures.

Last time we ended on a positive note — the tab bar successfully rendered, the screenshot was submitted to the PR [kind of], and everything was looking smooth. The system continued to operate afterwards.

Autonomous systems often fail subtly, avoiding detection by every safeguard in place.

So, what was done this time around?

**First change**: Styling Drift. Initially, I configured NativeWind, but the builder continued to invoke `StyleSheet.create` in various locations. Tests passed, and screenshots appeared acceptable, yet it was technically wrong. How did I fix it? That was a rookie mistake, to be honest: just a missing strict directive in AGENTS.md mandated that the builder utilize NativeWind, and reviewers were instructed to block any PR containing alternative references.   
 The directive itself is somewhat hilarious to read — “this rule is mandatory and overrides all other agent instructions” — This one is a common line in the instructions files, yet, easy to forget.

![AGENTS.md strict rule: NativeWind for all styling](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-3/agents-md-nativewind-rule.png)

**Next**, there was an issue with screenshots. The reviewer diligently captured a simulated screenshot for each PR, but it consistently displayed the home tab instead of the actual screen the PR affected. The change here was pretty straight, to be honest, just adding mapping of the routes, and the agent started doing correct screenshots, though, a visual review will be a subject for a closer look in one of the next parts, as, I don’t think one small screenshot it enough to verify that thing is working as expected, so, we will leave here for a while. 😝

![Reviewer instructions for mapping changed files to an Expo Router route before taking the screenshot](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-3/reviewer-route-mapping.png)

And **Finally,** I added something that I was missing the most — the factory logs. Maybe it’s only me, but I feel the need to know how and why the system did what it did. That’s one of the reasons I’m doing it all after all.

With that in mind, I added this small section to the skill:

![Skill section describing the journal protocol, an append-only audit trail of every decision](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-3/journal-protocol-skill.png)

Now, the factory writes all logs and commits them for me to review, and also, it has one unexpected advantage — the command can be interrupted at any point in time, and be restored without missing the context as it can read its own logs.

**Conclusion**

Was this iteration a success? I’m not sure yet.

Did the system open quite a few PRs? Yes. Do they work as per the description? Yeah, if you follow it directly.

What I’m trying to say is — when working with such systems, we should keep in mind one major thing — this is a machine, which needs direct and thorough instructions, otherwise it’ll leave some things undone, “undercooked” or even worse — blank. This part was more of a quality-of-life improvement, rather than getting closer to finishing. But this means that by next time we can get closer to finishing with a comfort, and, by the next part, I’ll make a repo with this system public, so you can try it out by yourself. See You there!

---

*Originally published on [Medium](https://medium.com/@poortable/my-attempt-at-fully-autonomous-feature-development-part-3-c47427c3e164).*
