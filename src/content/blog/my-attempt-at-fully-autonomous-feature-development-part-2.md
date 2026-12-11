---
title: 'My attempt at fully autonomous feature development — Part 2'
description: 'The task ran, the PR opened, the linter passed — and the app launched to a blank screen with an Expo logo. Fully autonomous, completely wrong.'
pubDate: 'Jun 08 2026'
---

The task ran, the PR opened, the linter passed — and the app launched to a blank screen with an Expo logo. Fully autonomous, completely wrong. “Perfect” continuation after last part. Here is how I fixed it.

![A desk with four monitors showing tickets, checklists and code](https://cdn-images-1.medium.com/max/1024/1*WPTPrywS7OBZPBvSHPaZZg.jpeg)

Last time it was all sunshine and rainbows. Is it still the case? Well… Not exactly, but it’s definitely better than I thought it would be, so let’s dive deeper into it to evaluate and judge.

Since last time, I “have created” mockups using Claude Design, and, with the help of the same Claude, created basic skeleton tasks decomposition, but since it’s not the point, let’s leave it outside of the picture, except for the design for the navigation bar, since this is what I was trying to “implement” this time.

![Tab Bar design](https://cdn-images-1.medium.com/max/760/1*XcVnZjyZlShxyut429xWfg.png)

*Tab Bar*

Looks pretty straightforward, right? Just a native iOS Liquid Glass Tab Bar, isn’t it?   
I thought the same and just ran the tool, and of course, PR was opened in almost no time. I ran it myself to see how it did the job, and I saw this:

![The app in the iOS simulator showing the default Welcome to Expo screen, with no tab bar](https://cdn-images-1.medium.com/max/1024/1*EuiSGtf5KdktU36vJfHazA.png)

Where is the Tab Bar? How did it pass? I was confused and unhappy with the result, so, naturally, I buried the idea of making this factory and went to play some games, a pretty natural thing to do on Friday Evening, isn’t it?

But I couldn’t let the idea slip: I sure know that this is possible, what am I missing? I looked at the logs and saw it — no visual validation. System did exactly what it was supposed to, it built the tab bar component, and that’s it, no validation that it works other than basic linter and TS checks.

That was a lightbulb moment from the cartoons. I need to adjust the prompt. First, the Oracle got a new gate:

![Prompt excerpt defining the VISUAL_MATCH gate](https://cdn-images-1.medium.com/max/1024/1*JeKVXT9njnyS9HY4EGOWEw.png)

And the next change is for the reviewer, the prompt change is bigger, so I’ll put only a small part of it, so you’ll get an idea:

![Reviewer prompt excerpt: capture a simulator screenshot and commit it to the branch](https://cdn-images-1.medium.com/max/1024/1*USYl8bWCgJ_lEzqkqM-kxg.png)

I saved it, pushed it, and re-ran the factory, and oh boy, the result did change:

![The app now showing a Closet screen with a plain tab bar at the bottom](https://cdn-images-1.medium.com/max/1024/1*vVpsjwrOTmFdRUIl5zUzXg.png)

Now it’s on the screen, and doesn’t look at all like something I asked for, but, after investigating the Oracle logs and thinking twice. There are two bottlenecks — task text is also important. In such a system , the task should be written as a prompt, and after modifying the task to take such a shape:

![Task rewritten as a prompt: Implement Native pill Tab Bar, with overview, design reference and acceptance criteria](https://cdn-images-1.medium.com/max/1024/1*Wv2D6ZK3bIUtPqhqmnRd4w.png)

I ran a factory once again, and this time, the handoff (factory-state) took a shape I really did like:

![Factory-state handoff with acceptance criteria, design reference and implementation notes](https://cdn-images-1.medium.com/max/1024/1*mmsHHZcOzBaO1gTSpJ0hHw.png)

And the PR was there

![Pull request summary: native pill tab bar using NativeTabs](https://cdn-images-1.medium.com/max/1024/1*YHnYRkqbwsWsSd8evdiBdQ.png)

With a nice, small screenshot of changes preview:

![Simulator screenshot of the You screen with a pill-shaped tab bar](https://cdn-images-1.medium.com/max/1024/1*TuabKQt1HWHw1_D5xm7Zyw.png)

**Conclusion**

Would I manually build it faster? Yeah, for sure. Much faster? Yeah, and cheaper too, especially for the environment. But this is a learning curve, everything comes at a cost. The cost was time itself. I’m thrilled to continue trying and learning this. Stay tuned for Part 3 — We’re only accelerating!

---

*Originally published on [Medium](https://medium.com/@poortable/my-attempt-at-fully-autonomous-feature-development-part-2-760fb80bb5f3).*
