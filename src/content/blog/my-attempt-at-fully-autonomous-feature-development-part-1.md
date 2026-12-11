---
title: 'My attempt at fully autonomous feature development - Part 1'
description: 'Every engineer at some point in their life gets ideas that they want to build an application or a service with their own idea, right?'
pubDate: 'Jun 03 2026'
---

![](https://cdn-images-1.medium.com/max/1024/1*cYveNUM4se6JBJJYljsTNg.jpeg)

Every engineer at some point in their life gets ideas that they want to build an application or a service with their own idea, right? Well, at least that’s what recently happened to me. 😄

But I realised that having time to research and build it is barely possible. At least if you want to have something close to a sleeping schedule. That’s why I want to share my experience building a system (yeah, more likely a pattern, but still) that helps me save time and try my ideas at the same time.

This series is me documenting how it works, what I got wrong, and where I think it’s going. I hope You will enjoy the journey with me!

**What is it, and How does it work?**

Of course, it’s not something new I have created, no-no-no, that’s pretty much an existing approach, called Dark Factory. The idea behind it is pretty interesting — no user input, a fully autonomous system does all by itself. As a tech enthusiast, I got really interested in it. And therefore I want to build such a system myself, as it sounds like it will give a tool for all engineers to go with their ideas from their own graveyard.

For the start I decided to start with the tool, which will invoke 4(3) agents:

![](https://cdn-images-1.medium.com/max/1024/1*ScymPYp-PPn9tOy8gMqCqg.png)

- Orchestrator — the first one to start. It reads the ticket, pulls the Figma designs [if needed], creates the branch, and briefs other agents. It doesn't write a single line of code. He is basically doing the job of You, briefing the team on what should be done.

- Oracle — the most important of them-it is defined before other agents start building. It reads the spec or a task, looks at the designs, and writes a concrete checklist of things that must be true for the feature to exist.

- Builder — the one whose results You’ll see the most, of course. It’s writing the code. Not much to say 🙈

- Reviewer — the second most important, no one wants their PRs to look like straight out of hell, right? The only note — it must run in its own context, of course

Enough of the dry theory, let’s see some work in practice.

To start the thing, we need to have a task, so we made a small one:

![](https://cdn-images-1.medium.com/max/1024/1*Oj2jB0uEWDO1M6jV14CZ0A.png)

*Demo task description*

After invocation of the tool, Orchestrator starts by creating the state file to hand off the task to its “team” of agents:

![](https://cdn-images-1.medium.com/max/1024/1*hwV0dFN5_DZIF_qrqXA8CQ.png)

*Orchestrator handoff*

But to be honest, for me, the most interesting were the notes of the Oracle, because I find him the most important agent in the chain, his prompt and work shall be a theme of another post. And now, here is its output:

![](https://cdn-images-1.medium.com/max/1024/1*_zTWx-oWnjlHR3YlxkmXDA.png)

*Oracle gates*

The next one is builder, and its output is the opened PR with a brief description and, to be fair, a working screen that has everything I expected it to have 😃

![](https://cdn-images-1.medium.com/max/1024/1*R5GH8FAK6Di8ojaiLW0YrA.png)

How the output in the app looks:

![](https://cdn-images-1.medium.com/max/1024/1*RhW3TfXQ_XzSAjOCN9St7g.png)

**Conclusion**

Was the task too easy and, in this particular case looks like overcomplicating things for the sake of AI? Of course it was. But it’s only the beginning of the journey.

The point was to see the chain run end to end: ticket in, PR out, no one watching. And it did.

The interesting problems start when the task gets harder — ambiguous specs, multiple screens, decisions the agents have to make without handholding. That’s what I’m testing next, and honestly, the part I’m most curious about is the Oracle, and it’s prompt optimisation, how will we able to make it turn vague description into meaningful gates and plan? Can’t wait to try it.

See you in Part 2.

---

*Originally published on [Medium](https://medium.com/@poortable/my-attempt-at-fully-autonomous-feature-development-part-1-7e92f7d4c5c5).*
