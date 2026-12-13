---
title: 'My attempt at fully autonomous feature development — Part 2'
description: 'The task ran, the PR opened, the linter passed — and the app launched to a blank screen with an Expo logo. Fully autonomous, completely wrong.'
pubDate: 'Jun 08 2026'
series: 'My attempt at fully autonomous feature development'
seriesPart: 2
tags: ['ai-agents', 'react-native']
heroImage: '../../assets/blog/autonomous-part-2.jpg'
---

The task ran, the PR opened, the linter passed — and the app launched to a blank screen with an Expo logo. Fully autonomous, completely wrong. “Perfect” continuation after last part. Here is how I fixed it.

Last time it was all sunshine and rainbows. Is it still the case? Well… Not exactly, but it’s definitely better than I thought it would be, so let’s dive deeper into it to evaluate and judge.

Since last time, I “have created” mockups using Claude Design, and, with the help of the same Claude, created basic skeleton tasks decomposition, but since it’s not the point, let’s leave it outside of the picture, except for the design for the navigation bar, since this is what I was trying to “implement” this time.

![Tab Bar design](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-2/tab-bar-design.png)

*Tab Bar*

Looks pretty straightforward, right? Just a native iOS Liquid Glass Tab Bar, isn’t it?   
I thought the same and just ran the tool, and of course, PR was opened in almost no time. I ran it myself to see how it did the job, and I saw this:

![The app in the iOS simulator showing the default Welcome to Expo screen, with no tab bar](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-2/default-expo-welcome-screen.png)

Where is the Tab Bar? How did it pass? I was confused and unhappy with the result, so, naturally, I buried the idea of making this factory and went to play some games, a pretty natural thing to do on Friday Evening, isn’t it?

But I couldn’t let the idea slip: I sure know that this is possible, what am I missing? I looked at the logs and saw it — no visual validation. System did exactly what it was supposed to, it built the tab bar component, and that’s it, no validation that it works other than basic linter and TS checks.

That was a lightbulb moment from the cartoons. I need to adjust the prompt. First, the Oracle got a new gate:

![Prompt excerpt defining the VISUAL_MATCH gate](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-2/visual-match-gate-prompt.png)

And the next change is for the reviewer, the prompt change is bigger, so I’ll put only a small part of it, so you’ll get an idea:

![Reviewer prompt excerpt: capture a simulator screenshot and commit it to the branch](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-2/reviewer-screenshot-prompt.png)

I saved it, pushed it, and re-ran the factory, and oh boy, the result did change:

![The app now showing a Closet screen with a plain tab bar at the bottom](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-2/closet-screen-plain-tab-bar.png)

Now it’s on the screen, and doesn’t look at all like something I asked for, but, after investigating the Oracle logs and thinking twice. There are two bottlenecks — task text is also important. In such a system , the task should be written as a prompt, and after modifying the task to take such a shape:

![Task rewritten as a prompt: Implement Native pill Tab Bar, with overview, design reference and acceptance criteria](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-2/task-rewritten-as-prompt.png)

I ran a factory once again, and this time, the handoff (factory-state) took a shape I really did like:

![Factory-state handoff with acceptance criteria, design reference and implementation notes](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-2/factory-state-handoff.png)

And the PR was there

![Pull request summary: native pill tab bar using NativeTabs](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-2/pull-request-summary.png)

With a nice, small screenshot of changes preview:

![Simulator screenshot of the You screen with a pill-shaped tab bar](../../assets/blog/my-attempt-at-fully-autonomous-feature-development-part-2/you-screen-pill-tab-bar.png)

**Conclusion**

Would I manually build it faster? Yeah, for sure. Much faster? Yeah, and cheaper too, especially for the environment. But this is a learning curve, everything comes at a cost. The cost was time itself. I’m thrilled to continue trying and learning this. Stay tuned for Part 3 — We’re only accelerating!

---

*Originally published on [Medium](https://medium.com/@poortable/my-attempt-at-fully-autonomous-feature-development-part-2-760fb80bb5f3).*
