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


5. debug agent problems

If any agent has run on a task but has not committed because it ran
into trouble, or if the commit is bad for some reason (regression,
violation of coding guidelines, unfixable merge conflicts), re-think
the issue that caused the trouble and dispatch new work.  If it is
likely just a temporary issue because the agent started with a stale
worktree for some reason, just re-issue the same task.  If a violation
of guidelines, evaluate the prompt that was used last time and make
sure the prompt is corrected.  If the task turned out to be too
difficult, analyze the situation and break down the task---if it
is a very complicated task, submit one or more analysis tasks to
the agents to analyze the task before dispatching implementation.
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

