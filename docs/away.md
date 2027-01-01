# While Jim is away

Jim wants work to go on by itself while he sleeps or is out, until he says he's back (1 January 2027). He says so in his own words, and **nothing here depends on exact wording**:

| He says something like | It means |
|---|---|
| "I'm going afk", "off to bed", "back in a few hours" | [He's leaving](#when-he-leaves) |
| "I'm back", "morning", "I'm home" | [He's back](#when-hes-back) |
| "pause", "stop", "hold up", "wait" | [Pause everything](#when-he-says-pause) |

**He's away until he says he's back.** Answering a question, giving feedback or asking for something in between doesn't end it: act on it, note it in the log, and carry on (Jim, 1 January 2027).

If it's plainly about one thing ("stop that test"), it means only that. If you can't tell, do the more careful thing and ask.

## When he leaves

One session, the orchestrator, runs the work. If another session is already orchestrating, don't become a second one: give Jim a link to it and ask him to say it there. Otherwise it's you.

Answer before he goes, in one short message:

1. **Whether light bakes are likely,** for which levels, and roughly when. A bake can crash the graphics card and take the PC with it, so remind him to save his open work and to turn on the "Fan Brrr" profile in CoreCtrl. If none are likely, say that.
2. **Any question that would hold up the work,** all at once, each with a suggestion.
3. What you'll work on, in order.

Then, without waiting for an answer:

- Start `build/orchestrator/away_log.md`: when he left, his words, which bakes he was warned about, what's planned, and the orchestrator's session id. **While that file exists, he's away.** Claude looks after it. Jim never has to.
- Set the restart described under "Keeping it going".

## While he's away

- **Don't wait for him.** If something needs him, write it in the log with your suggestion, and go on with the next thing that doesn't.
- **Looks and small choices:** go with your best guess, save stills, and log it. Anything he has to see stays on its branch until he approves it. Merge only what passes its tests and needs no approval.
- **Bakes:** only for levels he was warned about before he left. Commit everything first, in every session. If another bake turns out to be needed, log it and leave it.
- **Downloads** as in `CLAUDE.md`.
- **Still never without him:** pushing, touching Dad's PC or the laptop, deleting anything we didn't make in this stretch, and anything else marked as needing his yes.
- After each piece, add to the log: what was done, its branch and commits, the tests, and what wasn't checked.
- Work from `docs/backlog.md` and the newest handoff. Don't invent work. If nothing is left that can be done without him, write the breakdown and stop.

## Keeping it going

There's no limit on the number of handovers.

**Not tried yet.** Jim wants the handover and the scheduled restart tested with the seventh round. Until both have worked once, tell him so when he leaves. The first time a session tried to create the restart, on 1 January 2027, auto mode's check refused it. Don't work around that: say that no restart is set.

- **At about 200,000 tokens** the orchestrator finishes its step, writes a handoff in `build/orchestrator/` and starts the next one with `start_session` (Opus, "fresh", `use_worktree` false). Jim's leaving is his request for that. **Never while subagents are running:** their results go to the old session. Near the limit, start no new ones, wait for those that are running, and write their results in the log first. The new one puts its own id in the log, and the old one does nothing more.
- **Detach every new orchestrator as soon as it has started** (Jim, 1 January 2027), whether he's away or not: the old one calls `detach_session` with its id. Then it stands at the top level, isn't archived with the old one, and doesn't keep waking it. Sessions that build something stay nested, because their orchestrator has to hear when they finish.
- **If the app refuses to start a session,** as it can on a turn that Jim didn't begin, hand over with a one-time scheduled task a few minutes ahead instead.
- **Subagents or sessions:** small, clearly described pieces can go to subagents, with `model` set. Use sessions for what Jim will want to steer, such as new levels and cars, because he can talk to those himself. If the app refuses one, use a subagent and leave the result on its branch.
- **Usage limits:** always keep one scheduled task, `notwheels-away`, set for five minutes after the next reset that `get_usage` shows. Its prompt says to read this page and the log. If the log is gone, it does nothing. If the orchestrator is still working, it only sets itself for the next reset. Otherwise it takes over from the newest handoff. Jim's PC doesn't go to sleep by itself (checked on 1 January 2027), but the Claude app has to stay open.
- **If two orchestrators in a row get nothing done,** stop and write down why. Going round in circles uses up his week.

## When he's back

He may say it in any session. If that isn't the orchestrator, read the log, and tell the orchestrator he's back.

- Start nothing new. Sessions that are working may finish their step.
- Remove the scheduled task.
- Give him the breakdown, for the whole time he was gone:
  1. **What was done,** and what was tested or not.
  2. **What needs him:** decisions, stills to look at, things to approve, each with a suggestion.
  3. **What's next.**
- Move the log to `build/orchestrator/notes/away_<date>.md`. Go on when he says so.

## When he says pause

This works whether he's away or not, in any session. Tell every working session to stop its own background jobs, commit, and reply only "Paused". Let a bake that's already running finish. Remove the scheduled task, and note the pause in the log. Then tell him what was stopped and where. Start again only when he says so, in any words.
