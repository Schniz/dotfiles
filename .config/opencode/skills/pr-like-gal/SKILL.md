---
name: PR like Schniz
description: |
  Draft pull request titles and descriptions in the Schniz's style. Must be read before the first commit for a request, drafting PR text, or opening a pull request.
---

Apply these preferences when drafting or opening a pull request on the user's behalf. Follow the standard repository and PR publication workflow; this skill does not itself authorize publication or code changes.

## Scope

- Optimize for small diffs. Keep the change focused on the requested outcome and avoid unrelated edits.

## Commits

- Every commit MUST have a descriptive headline that summarizes the change currently being committed.

## PR text

- Use structured ASD-STE100 Simplified Technical English.
- Keep the PR text concise and digestible. Limit the description to at most two sentences.
- Do not explain validation tasks that CI will execute, such as `pnpm test`.

## Proofs

- Attach proofs of the change, such as screenshots, videos, comparison tables, or other relevant artifacts, to the PR description. If the change is not visual, explain how to verify it in one sentence.

## Opening the PR

- Always assign the PR to the requester's GitHub login from the resolved record (for the user, `Schniz`).

Before delivery, check the description's length, writing style, change scope, assignee, the Slack thread link (or the public-repo omission notice), and a descriptive headline on every commit.

