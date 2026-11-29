# Decisions

## 2026-11-30 — `<repeat>` pose and ownership

CDML §11.3 says `<repeat>` expands to a union of transformed copies. The evaluator now does that.

- Pose is `p' = R(axis, angle) p + translation`. Rotation is about the origin, then translation is applied. That matches a hole at the origin placed on a bolt circle.
- `count` is rounded to an integer and must lie in `[1, 64]`.
- The index variable is `i`. A document variable with the same name is restored after the expansion.
- Copies and intermediate unions live in `scratch_solids`. The final solid is stored under the repeat `id`. The `ref` solid is not mutated and is not freed when the repeat is freed.
- The C ABI is unchanged.
