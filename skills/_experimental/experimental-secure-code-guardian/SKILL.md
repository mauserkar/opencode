---
name: experimental-secure-code-guardian
description: Use when implementing authentication/authorization, securing user input, or preventing OWASP Top 10 vulnerabilities — including custom security implementations such as hashing passwords with bcrypt/argon2, sanitizing SQL queries with parameterized statements, configuring CORS/CSP headers, validating input with Zod, and setting up JWT tokens. Invoke for authentication, authorization, input validation, encryption, OWASP Top 10 prevention, secure session management, and security hardening.
license: MIT
metadata:
  version: "1.1.0"
---

# Skill: experimental-secure-code-guardian

Implement defense-in-depth application security controls: password hashing, authentication/authorization, schema-driven input validation, parameterized queries, XSS/CSRF mitigations, and HTTP security headers.

## Prerequisites

- Target application runtime/framework, trust boundaries, and data sensitivity classification.
- Environment/secrets-manager mechanism available for injecting runtime secrets (`JWT_SECRET`, database credentials, encryption keys).

## Procedure

1. **Threat model** — Identify trust boundaries, untrusted inputs, authentication/authorization flows, and OWASP Top 10 risks.
2. **Design** — Select vetted cryptographic primitives, validation schemas, session/token strategy, and access-control checks.
3. **Implement** — Write defense-in-depth security controls (see Code Examples and Reference Guide).
4. **Validate** — Verify controls against explicit security checkpoints:
   - **Authentication:** Confirm brute-force rate limiting, generic failure responses (no user enumeration), token/session expiration, and `httpOnly`/`Secure`/`SameSite` cookies.
   - **Authorization:** Test both horizontal (cross-user/tenant) and vertical (role/privilege) escalation paths.
   - **Input handling:** Confirm SQL/command/template injection and XSS payloads are rejected or safely encoded.
   - **Headers & CORS:** Verify `Content-Security-Policy`, `Strict-Transport-Security`, `X-Content-Type-Options`, and explicit CORS origin allowlists.
5. **Document** — Record required environment variables, header policies, and security test cases.

### Code Examples

#### Password Hashing (`bcrypt`)

```typescript
import bcrypt from "bcrypt";

const SALT_ROUNDS = 12;

export async function hashPassword(plaintext: string): Promise<string> {
  return bcrypt.hash(plaintext, SALT_ROUNDS);
}

export async function verifyPassword(
  plaintext: string,
  hash: string,
): Promise<boolean> {
  return bcrypt.compare(plaintext, hash);
}
```

#### Parameterized SQL Query (Node.js / `pg`)

```typescript
import { Pool } from "pg";
const pool = new Pool();

export async function getUserByEmail(email: string) {
  const { rows } = await pool.query(
    "SELECT id, email, role, password_hash FROM users WHERE email = $1",
    [email],
  );
  return rows[0] ?? null;
}
```

#### Input Validation with Zod

```typescript
import { z } from "zod";

const LoginSchema = z.object({
  email: z.string().email().max(254),
  password: z.string().min(8).max(128),
});

export function validateLoginInput(raw: unknown) {
  const result = LoginSchema.safeParse(raw);
  if (!result.success) {
    throw new Error("Invalid credentials format");
  }
  return result.data;
}
```

#### JWT Verification with Explicit Algorithm Allowlist

```typescript
import jwt from "jsonwebtoken";

const JWT_SECRET = process.env.JWT_SECRET!;

export function verifyToken(token: string): jwt.JwtPayload {
  const payload = jwt.verify(token, JWT_SECRET, {
    algorithms: ["HS256"],
    issuer: "your-app",
    audience: "your-app",
  });
  if (typeof payload === "string") throw new Error("Invalid token payload");
  return payload;
}
```

#### Hardened Login Endpoint

```typescript
import express from "express";
import rateLimit from "express-rate-limit";
import helmet from "helmet";
import jwt from "jsonwebtoken";

const app = express();
app.use(helmet());
app.use(express.json({ limit: "10kb" }));

const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 10,
  standardHeaders: true,
  legacyHeaders: false,
});

app.post("/api/login", authLimiter, async (req, res) => {
  const { email, password } = validateLoginInput(req.body);
  const user = await getUserByEmail(email);

  if (!user || !(await verifyPassword(password, user.password_hash))) {
    return res.status(401).json({ error: "Invalid credentials" });
  }

  const token = jwt.sign(
    { sub: user.id, role: user.role },
    process.env.JWT_SECRET!,
    {
      algorithm: "HS256",
      expiresIn: "15m",
      issuer: "your-app",
      audience: "your-app",
    },
  );

  res.cookie("token", token, {
    httpOnly: true,
    secure: true,
    sameSite: "strict",
  });
  return res.json({ message: "Authenticated" });
});
```

## Reference Guide

Load detailed guidance based on context:

| Topic            | Reference                        | Load When                             |
| ---------------- | -------------------------------- | ------------------------------------- |
| OWASP            | `references/owasp-prevention.md` | OWASP Top 10 patterns                 |
| Authentication   | `references/authentication.md`   | Password hashing, JWT, sessions       |
| Input Validation | `references/input-validation.md` | Zod, SQL/command injection prevention |
| XSS/CSRF         | `references/xss-csrf.md`         | XSS output encoding, CSRF protection  |
| Headers          | `references/security-headers.md` | Helmet, CSP, HSTS, rate limiting      |

## Rules

### Must Do

- Hash passwords with adaptive algorithms (`argon2id` or `bcrypt`).
- Use parameterized queries or safe ORM bindings for all database access.
- Validate all untrusted inputs at trust boundaries against strict schemas.
- Enforce rate limiting and account/IP throttling on authentication endpoints.
- Set HTTP security headers (`CSP`, `HSTS`, `X-Frame-Options`, `X-Content-Type-Options`).
- Load secrets exclusively from environment variables or secret managers.
- Emit structured security audit logs without sensitive payloads.

### Must Not Do

- Store passwords in plaintext, reversible encryption, or fast hashes (`MD5`, `SHA-1`, unsalted `SHA-256`).
- Concatenate or interpolate untrusted input into SQL, shell, JQL, or template expressions.
- Leak stack traces, tokens, PII, or user-existence hints in responses or logs.
- Use broken or deprecated cryptographic primitives (`DES`, `RC4`, `ECB` mode, `Math.random()` for tokens).
- Hardcode secrets, tokens, or API keys in source or configuration files.

## Output

1. Hardened implementation code.
2. Summary of threat mitigations and security invariants enforced.
3. Required runtime configuration (environment variables, headers, CORS allowlists).
4. Security test cases covering abuse and bypass scenarios.
