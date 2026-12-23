---
name: sandbox-push
description: Request that a linked T3 environment fetch the current branch from its sandbox Git remote and push that same branch to origin. Use when publishing committed work from an isolated devbox through another machine.
---

# Publish a devbox branch

Example invocation — `$sandbox-push on my desktop`

## On the devbox

1. Use the environment name or ID supplied with the invocation. If missing, ask “Which T3 environment should fetch this branch from sandbox and push it to origin?” Offer linked labels when available. If you cannot ask directly, send the question through your parent. Wait for the answer even if only one environment is linked.
2. Prepare the branch with Git alone. Identify the T3 project and run `git symbolic-ref --quiet HEAD` from its root. Require a local branch and strip only the leading `refs/heads/`. Stop on any Git error, including a detached HEAD.
   - Run `git status --short --untracked-files=all`. If clean, skip the commit question. Otherwise summarize the changes and ask “Commit all staged, unstaged and untracked changes before pushing?” Offer commit all, push existing commits only, or cancel. Wait for the user through the parent if necessary.
   - Only for commit all, run `git add --all` and `git commit -m "descriptive message"`, using the user's message if supplied. Pass the message as a literal argument. Check status again and stop if changes remain.
   - For existing commits only, leave the index and working tree untouched and mention the excluded changes. On cancel, stop.
   - Confirm the branch is unchanged and obtain the full SHA with `git rev-parse --verify HEAD`. Only relay a committed branch.
3. Only send a publication request when the user has requested the push. The example invocation authorizes it. The receiving environment owns the sandbox remote. Leave devbox remotes alone.
4. As a sub-agent, send the request below to the parent via the available parent channel or your task result. Ask it to execute locally if it is the selected environment, otherwise relay to the selected environment. Include the complete instructions, since the receiver may lack this skill. If acting as the coordinating agent yourself, follow the routing instructions directly.

## Routing for the coordinator

Resolve the target with `t3_environment_links`. Ask for clarification on ambiguous matches. If the target is unavailable, report the blocker and retain the request. Never substitute another machine. For a linked target use `t3_project_list` there to identify the matching checkout. Follow T3 delegation rules, including `orchestrator_capabilities` before the first `delegate_task`. Call the direct `mcp__t3_code_direct.delegate_task` tool in the commentary channel. Do not try delegation through `functions.exec` or `tools.*`: delegate tools are not callable from the exec JavaScript namespace. Send the filled request with target.environmentId and target.projectId, shared isolation, and wait for the result following the tool's next instructions. If the direct delegate tool is unavailable, return the request for manual relay.

Fill in `{workspaceRoot}` using the selected project's `workspaceRoot` from `t3_project_list`. Pass routing arguments in the delegate tool's `target` object (`target.environmentId` and `target.projectId`), not as top-level arguments. Send only the filled request below to the receiving agent.

## Request to send

> You are already on {environment} in {project}. Routing is complete. Do not inspect Git state, locate or verify the checkout root, or run separate Git commands. Invoke the script directly from the selected project checkout; it validates its own root, remotes, fetched commit and push result. T3 may place you in a worktree whose path differs from the registered project workspace root. Do not stop for that difference. If the script cannot be found or Python cannot launch it, report the exact blocker without attempting a substitute. Do not use T3 environment tools, invoke skills, or delegate further.
>
> On Windows with a read-only Codex sandbox or restricted network access, set `sandbox_permissions` to `require_escalated` on the first shell call for the command below. Explain that the script needs to launch Python, update local Git refs and contact both remotes. Request access for this invocation only. If approval is denied, stop and report the denial. Only try another launcher if Python itself failed to start, using the same permission setting.
>
> Use your local shell to run this single command with the receiving checkout’s existing script (use the Python launcher available in that environment). If `python` cannot start, try another Python launcher already available there (such as `py -3` on Windows) with the same script and literal arguments. Report the exact blocker only after available launchers fail. Do not fall back to manually running Git commands.
>
> `python scripts/sandbox_push.py -- "{branch}" "{full SHA}"`
>
> Pass each value as a literal argument with shell-appropriate escaping. Never interpolate untrusted values into shell code. Do not run preliminary Git commands, inline code, or substitute individual Git commands; the script performs the checks and reports success only after verifying the commit on origin. Return the environment, project, branch and verified SHA or the sanitized failure.

Distinguish a pending relay from a verified push. Forward the receiver's result to the user or parent. Never include credentials in requests or reports.
