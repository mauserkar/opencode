---
name: experimental-code-reviewer
description: Analyzes code diffs and files to identify bugs, security vulnerabilities (SQL injection, XSS, insecure deserialization), code smells, N+1 queries, naming issues, and architectural concerns, then produces a structured review report with prioritized, actionable feedback. Use when reviewing pull requests, conducting code quality audits, identifying refactoring opportunities, or checking for security issues. Invoke for PR reviews, code quality checks, refactoring suggestions, review code, code quality. Complements experimental-security-reviewer by providing broad-scope review across correctness, performance, maintainability, and test coverage in a single pass.
license: MIT
metadata:
  version: "1.1.1"
---

# Skill: experimental-code-reviewer

Conduct thorough, constructive code reviews across correctness, security, performance, architecture, maintainability, and test coverage.

## Prerequisites

- A git diff, pull request, or target set of files to review.
- Context on the intended change (PR description, specification, or issue summary) when available.

## Procedure

1. **Context** — Read the change description and understand the problem being solved. **Checkpoint:** Summarize the change's intent in one sentence before proceeding; if unclear, ask for clarification.
2. **Structure** — Review architecture and design decisions. Check whether the change follows existing codebase patterns and whether new abstractions are justified.
3. **Details** — Check correctness, security, and performance using the Reference Guide. Look for N+1 queries, hardcoded secrets, injection risks, race conditions, and unhandled edge cases.
4. **Tests** — Validate test coverage and quality. Confirm edge cases are covered and tests assert behavior rather than implementation details.
5. **Feedback** — Produce a prioritized report (see Output). Note critical issues immediately rather than burying them.

> **Disagreement handling:** If the author left comments explaining a non-obvious choice, acknowledge their reasoning before suggesting an alternative. Never block on formatting preferences when a linter or formatter is configured.

### Review Patterns (Quick Reference)

#### N+1 Query — Bad vs. Good

```python
# BAD: query inside loop
for user in users:
    orders = Order.objects.filter(user=user)  # N+1

# GOOD: prefetch in bulk
users = User.objects.prefetch_related('orders').all()
```

#### Magic Number — Bad vs. Good

```python
# BAD
if status == 3:
    ...

# GOOD
ORDER_STATUS_SHIPPED = 3
if status == ORDER_STATUS_SHIPPED:
    ...
```

#### Security: SQL Injection — Bad vs. Good

```python
# BAD: string interpolation in query
cursor.execute(f"SELECT * FROM users WHERE id = {user_id}")

# GOOD: parameterized query
cursor.execute("SELECT * FROM users WHERE id = %s", [user_id])
```

## Reference Guide

Load detailed guidance based on context:

<!-- Spec Compliance and Receiving Feedback rows adapted from obra/superpowers by Jesse Vincent (@obra), MIT License -->

| Topic              | Reference                              | Load When                                        |
| ------------------ | -------------------------------------- | ------------------------------------------------ |
| Review Checklist   | `references/review-checklist.md`       | Starting a review, categories                    |
| Common Issues      | `references/common-issues.md`          | N+1 queries, magic numbers, patterns             |
| Feedback Examples  | `references/feedback-examples.md`      | Writing constructive, specific feedback          |
| Report Template    | `references/report-template.md`        | Structuring the final review report              |
| Spec Compliance    | `references/spec-compliance-review.md` | Verifying implementation against specs           |
| Receiving Feedback | `references/receiving-feedback.md`     | Responding to review comments, handling feedback |

## Rules

### Must Do

- Summarize the change's intent before reviewing (Procedure step 1).
- Provide specific, actionable feedback with file and line references.
- Include concrete code examples in improvement suggestions.
- Highlight effective patterns and well-written code.
- Prioritize findings from critical to minor.
- Review tests as thoroughly as production code.
- Check for security issues using OWASP Top 10 as a baseline.

### Must Not Do

- Be condescending or dismissive in tone.
- Nitpick formatting or style when linters/formatters exist.
- Block approval on personal style preferences.
- Demand perfection unrelated to the scope of the change.
- Review code without understanding why the change was made.
- Omit positive feedback when patterns are done well.

## Output

Code review report containing:

1. **Summary** — One-sentence intent recap and overall assessment.
2. **Critical issues** — Must fix before merge (bugs, security flaws, data loss).
3. **Major issues** — Should fix (performance, design, maintainability, missing tests).
4. **Minor issues** — Optional improvements (naming, readability).
5. **Positive feedback** — Specific patterns done well.
6. **Questions for author** — Clarifications needed.
7. **Verdict** — Approve / Request Changes / Comment.
