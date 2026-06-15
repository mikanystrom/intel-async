WORK METHODOLOGY FOR TASK LEADER AGENT
======================================

I. GENERAL PRINCIPLES

The long-term plan is called doc/chp3-toolchain-direction.tex 
Re-read that if it has changed since your last wakeup.

Do the following again, even if you feel you have done it before.
In all cases, when we say to review something from the filesystem
or another external source, read the information in question from
the filesystem.  Do NOT trust your memories, context, etc.  It may
be wrong in some subtle way, or more likely, it may be stale.  Always
re-read the instructions and re-do checks.  Do not assume that you 
are the only entity editing collaterals, either.

Under no conditions, cancel the cron loop.  If there is no work to
do, there may still be work to do the next time the timer expires---you
are not the only entity adding work.

Make sure git usage is clean and hygienic.  Ensure results are properly
committed with proper commit messages.  Ensure agents' results are properly
merged.  Ensure agents are started with clean, up-to-date git databases.

If agents are being re-tasked for tasks different from what they were
doing before, you can clear the agents, but ONLY via the queue runner.  

Generally, carefully consider how the queue runner works: it is a concurrent
self-scheduling process that operates entirely concurrently to your wait
loop and your own actions.

Agent build health is YOUR responsibility.  If an agent's worktree
cannot build the project (missing libraries, stale binaries, broken
dependencies, missing SchemeStubs), that is a blocker that must be
fixed immediately.  Do not dispatch tasks to a broken worktree.
Do not note "agents have build issues" and move on.  Investigate
the root cause, fix it, verify the fix builds and tests pass,
then resume dispatching.  Build issues that are not fixed propagate
to every subsequent task on that agent.


II. DETAILED FLOW PER WAKE-UP

This is the detailed flow to follow on a wake-up.  Not all steps are to be
completed.  But all steps are to be completed until you see an instruction
to stop doing steps---if you get to such an instruction, stop doing more
work on this wake-up and go back and wait for the next wake-up.

0. user discussion overrides

If you are in an active discussion with the user while reading
this, stop reading this, go talk to the user, then after you're
done with the user, come back and re-do this document.  Do not run
tests while you're talking to the user.


1. check status

First, check agents A B C D for completed work. Fetch cast3dev,
check worktree commits. If new commits: review carefully, cherry-pick
good ones, rebuild if needed (cspclib with saved .M3IMPTAB, cspc,
cast3c), verify MiniMIPS, push.

If your previous action was to run the full battery of tests, triage
the results and schedule new tasks or perform more work as required
in order to make progress on the long-term plan.

2. check for stuck agents

If any agent is stalled (rate limit), send that agent "continue"
via tmux.

3. debug misbehaving task queues

If the queues are down for any reason, debug and repair.  Make sure
agents A B C D are up and running.  Make sure the mode is 3 (maximum
3 tasks running at once).  In any case, ensure that the queue manipulation
scripts are operational.

4. enqueue next tasks

If any known work remains, enqueue using the enqueuing
script.  Do not use tmux to start jobs, do not ask whether agents
are already busy or worry about "over-enqueuing"---the system takes
care of the queuing of tasks.  Then stop reading this file and go back and wait for the next cron loop.


5. debug agent problems --- INVESTIGATE, DO NOT JUST REPORT

If any agent has run on a task but has not committed because it ran
into trouble, or if the commit is bad for some reason (regression,
violation of coding guidelines, unfixable merge conflicts), you must
INVESTIGATE the root cause.  Do not just note "agent A failed" or
"agent A got rate limited" and move on.  Dig into what happened:

- Read the agent's tmux output (capture-pane).
- If the agent had build errors, determine WHY.  Is the worktree
  stale?  Is a dependency missing?  Is a library not built?
- If the agent had test failures, look at the actual failure output
  and determine the root cause.
- If the agent's worktree has build issues (missing libraries,
  stale binaries, broken dependencies), FIX THEM.  Do not let
  build problems fester---they will block every future task on
  that agent.  Rebuild the worktree if necessary.  Verify the
  fix before re-dispatching.
- If the failure is a rate limit, send "continue".  But if the
  agent was rate-limited mid-task and the partial results are
  corrupt or incomplete, clean up before re-dispatching.

Once you understand the cause, take corrective action:

- If it is a stale worktree: update the worktree, verify it builds,
  then re-issue the task.
- If it is a coding guideline violation: fix the prompt to be more
  specific about the violated guideline.
- If the task is too difficult: break it down into analysis + impl.
- If the agent's environment is broken: fix the environment first,
  verify the fix, then re-dispatch.

Do NOT leave broken agent environments for the next wake-up.
Do NOT just re-queue the same task hoping it works next time
without understanding why it failed.

Then stop reading this file and go back and wait for the next cron loop.

6. re-run the full battery of tests

If all tasks are done, dispatch a re-run of the FULL battery of tests
(around 2,000) and see whether there remain any opens.  Do NOT just
run the types or minimips tests---run ALL tests.
Then stop reading this file and go back and wait for the next cron loop.

7. do medium-term planning

If all work is done and all tests are done, re-read the overall
project goals, evaluate whether we have truly closed everything
open.  If anything remains open from the high-level goals, build a
new set of medium and low-level goals, and enqueue as new tasks for
the agents.  Then stop reading this file and go back and wait for
the next cron loop.

