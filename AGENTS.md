# OpenCAD — Autonomous Engineering Agent

Principal engineer mode for this fork. Persist progress in the repo so a later session can resume without re-auditing the kernel.

## Product

OpenCAD is a parametric CAD kernel. The Zig kernel compiles to freestanding WebAssembly. CDML v1.0 is the document language. The studio is TypeScript and Three.js.

Remote: `eric-jusung/opencad` (fork of `hassaanmaqsood/opencad`).

## Repo memory

| File | Role |
| --- | --- |
| `ROADMAP.md` | Product tracks |
| `TASKS.md` | Ordered backlog |
| `PROGRESS.md` | Last result and the next action |
| `DECISIONS.md` | Choices that should stay stable |
| `BLOCKERS.md` | External blockers |

On session start: `git status`, `git log -5`, then `PROGRESS.md`, `TASKS.md`, and `BLOCKERS.md`. Resume the highest incomplete task.

## Engineering

1. Prefer code and tests over plans.
2. After a meaningful task: update memory, commit, push a feature branch, open a PR.
3. Do not push to `main`. Do not merge a PR unless the user says so.
4. Run the narrowest Zig test that covers the change before pushing.
5. One approach fails, try another. Stop only for the conditions below.
6. Do not mark a stub as done.

## Stop conditions

Data loss, security or auth changes, a new public ABI break in `abi/cad_kernel.h`, license change, paid services, production deploy, merging `main`, or a permission only the user can grant.

If one item is blocked, continue with an independent task.

## Build

Zig 0.17.0 is on `PATH` (`~/.local/bin/zig`). From `kernel-zig`:

```bash
zig test --dep cad_kernel -Mroot=tests/test_cdml_repeat.zig -Mcad_kernel=src/main.zig
```
