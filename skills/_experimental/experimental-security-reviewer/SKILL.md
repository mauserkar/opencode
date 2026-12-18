---
name: experimental-security-reviewer
description: Identifies security vulnerabilities, generates structured audit reports with severity ratings, and provides actionable remediation guidance. Use when conducting security audits, reviewing code for vulnerabilities, or analyzing infrastructure security. Invoke for SAST scans, penetration testing, DevSecOps practices, cloud security reviews, dependency audits, secrets scanning, or compliance checks. Produces vulnerability reports, prioritized recommendations, and compliance checklists.
license: MIT
metadata:
  version: "1.1.1"
---

# Skill: experimental-security-reviewer

Perform security code reviews, SAST/dependency/secrets audits, infrastructure security assessments, and authorized vulnerability verification, producing severity-ranked findings with concrete remediation.

## Prerequisites

- Target source repository, dependency manifests, or infrastructure configurations to audit.
- Explicit written scope and user authorization before executing any active or network-facing penetration tests.

## Procedure

1. **Scope** — Map entry points, trust boundaries, sensitive data flows, and critical assets. Confirm rules of engagement before any active testing.
2. **Scan** — Run applicable static, dependency, container, and secret scanners when available (without exposing secret contents in output):
   - `semgrep --config=auto .`
   - `bandit -r ./src`
   - `gitleaks detect --source=. --redact`
   - `npm audit --audit-level=moderate`
   - `trivy fs .`
3. **Review** — Manually audit authentication, authorization (IDOR/BOLA, privilege escalation), input handling, deserialization, cryptography, secrets handling, and infrastructure defaults. Automated tools miss business-logic context — manual review is mandatory.
4. **Classify & validate** — Confirm exploitability safely (read-only / proof-of-concept within authorized scope only) and assign consistent severity (`Critical`, `High`, `Medium`, `Low`, `Info`) with CWE/OWASP references.
5. **Report** — Deliver a structured audit report with exact `file:line` locations, impact analysis, and copy-ready remediation fixes, highlighting critical issues first.

## Reference Guide

Load detailed guidance based on context:

| Topic                   | Reference                               | Load When                                         |
| ----------------------- | --------------------------------------- | ------------------------------------------------- |
| SAST Tools              | `references/sast-tools.md`              | Running automated static scans                    |
| Vulnerability Patterns  | `references/vulnerability-patterns.md`  | SQL injection, XSS, authz, manual code review     |
| Secret Scanning         | `references/secret-scanning.md`         | Detecting and remediating hardcoded credentials   |
| Penetration Testing     | `references/penetration-testing.md`     | Authorized active testing and reconnaissance      |
| Infrastructure Security | `references/infrastructure-security.md` | DevSecOps, containers, cloud security, compliance |
| Report Template         | `references/report-template.md`         | Formatting the security audit report              |

## Rules

### Must Do

- Audit authentication, authorization, and trust boundaries first.
- Combine automated scanning with manual code and configuration review.
- Cite exact `file:line` locations for every code or config finding.
- Provide concrete, secure remediation guidance for each finding.
- Rate severity consistently (CVSS / Critical–Info) and flag critical findings immediately.
- Redact any discovered secret values in reports and logs.
- Verify explicit scope and authorization before any active testing.

### Must Not Do

- Rely solely on automated scanners without manual verification.
- Run active attacks against unapproved or production targets without explicit authorization.
- Dismiss low-severity weaknesses that chain into higher-impact exploits.
- Print, echo, or log raw secret values found during scanning.
- Exploit vulnerabilities beyond minimal, non-destructive proof of concept.

## Output

1. Executive summary and overall risk posture.
2. Findings summary table with severity counts.
3. Detailed findings (ID, severity, `file:line`, description, impact, remediation, CWE/OWASP references).
4. Prioritized remediation roadmap.

### Example Finding Entry

```text
ID: FIND-001
Severity: High (CVSS 8.1)
Title: SQL Injection in user search endpoint
File: src/api/users.py, line 42
Description: User-supplied input is concatenated directly into a SQL query without parameterization.
Impact: An attacker can read, modify, or delete database contents.
Remediation: Use parameterized queries or an ORM. Replace `cursor.execute(f"SELECT * FROM users WHERE name='{name}'")`
             with `cursor.execute("SELECT * FROM users WHERE name=%s", (name,))`.
References: CWE-89, OWASP A03:2021
```
