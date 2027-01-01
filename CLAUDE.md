# Not Wheels

A two-player toy car racing game in Godot 4.8, for Jim and his dad.

@docs/project.md

Read `docs/backlog.md` before choosing or starting work. The next step is under "Start here". `docs/project.md` says which other page to read for what. **Search `docs/decisions.md` for your topic before changing how something looks, plays, sounds or is worded:** it isn't loaded by itself, and Jim has already decided a lot.

Keep the docs current as things are decided, finished or found. Put each thing on the page it belongs to, and keep this file and `docs/project.md` short, because every session loads them.

- **When Jim says, in any words, that he's leaving, that he's back, or to pause or stop the work, read `docs/away.md` and follow it.** While `build/orchestrator/away_log.md` exists in the main checkout, he's away.
- **Ask Jim before any long or full-load GPU job.** His card has already crashed once. The one exception: a normal light bake may start without asking when the PC is quiet. Only through `tools/bake.sh`, which checks that, and tells him when it starts and ends. **Whenever bakes are coming up, remind him to turn on the "Fan Brrr" profile in CoreCtrl.**
- Never close a copy of the game that Jim is running, and don't start a second one.
- Judge visual changes from real renders, and measure speed over a whole lap.
- This repository is public. Keep private details out of code, docs and commits.
- **Free, royalty-free assets under 1 GB may be downloaded without asking.** Write down the source, licence and size. Ask before anything else: bigger, paid, an unclear licence, or software.

## Which model does what

Jim is on a Pro plan and wants routine work done by Sonnet (29 December 2026). When you start a session or a subagent, **always pass `model`**. Left out, it runs on your own, which is usually Opus.

| Sonnet (`claude-sonnet-5-6`, or the newest) | Opus |
|---|---|
| Running tests, and fixing what plainly broke | Track layouts, and anything about how driving feels |
| Docs, wording, renaming, tidying | The bot, the racing rules, and races between PCs |
| Small fixes and features whose brief already says what to change and where | New levels, cars, shaders and light |
| Stills, speed tests, art lists, building the app | Finding a cause nobody knows yet |

- When planning a round, split it so that the routine pieces can go to Sonnet, and tell Jim which model each session gets.
- Give a Sonnet session a complete brief: files, what done looks like, which tests to run. If it fails twice at the same thing, or has to make a design choice, it stops and reports back instead of going on.
- Whoever orchestrates checks the result, and doesn't do routine work itself on Opus when it's big enough to hand over. A few quick commands aren't.

## Keeping usage low

Until 29 December 2026, 86% of this project's usage was Claude reading its own context. Jim keeps auto-compact off, so nothing shortens a session by itself.

- **One task a session.** At about 200,000 tokens, finish the step, write a handoff in `build/orchestrator/` and suggest a new session. While Jim is away, start it yourself.
- **Don't go back to a big session after more than an hour's break.** All of it is read again at full price. Start a new one from its notes.
- Don't send small follow-ups to a session that has delivered. Do them yourself, or start a fresh one.
- Run only as many sessions side by side as the work needs.
- Read the part of a file or page you need. Send long output to a file, and look at the end of it.
