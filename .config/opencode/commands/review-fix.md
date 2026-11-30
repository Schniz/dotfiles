---
description: Review, fix findings, and commit each iteration
---

Use the review-like-gal skill to review $ARGUMENTS.
If no target is supplied, review the current branch against its base.

Repeat up to 5 iterations:
1. Review the full accumulated diff, including earlier fixes.
2. Fix actionable findings within the original scope.
3. Run relevant checks.
4. Commit only this iteration's fixes in one commit.
   Follow the pr-like-gal skill before committing.
5. Review again.

Stop when no actionable findings remain. Do not invent findings,
expand scope, or make optional taste changes to keep the loop going.
If blocked or the iteration limit is reached, report what remains.

Preserve unrelated user changes. Do not amend earlier commits,
push, or publish GitHub comments.
