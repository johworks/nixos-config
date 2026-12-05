# Task worktrees

Record the owner, scope, branch, absolute worktree path, and related tasks in shared Beads. Coordinate with the current owner before overlapping work and track dependencies separately. A different worktree still shares the clone's refs and configuration, and does not isolate VM slots, ports, or host services.

Serialize integration through `agent-integration.lock` in the Git common directory. Hold an exclusive advisory lock in the same process for the full sequence: update clean `main` from its remote by fast-forward, merge current `main` into the task branch, validate the resulting tree, then fast-forward `main` to the task branch. Resolve conflicts in the task worktree. If validation or conflict resolution needs extended work, release the lock and repeat integration against the new base. Separate clones need a designated integrator.

Remove only a clean, merged worktree you own, preserving any ignored artifacts you still need. Use non-forcing Git operations. For a pause, record the remaining work and retain the branch and worktree. A handoff explicitly transfers ownership.
