---
title: "Security model"
description: "What Handrail enforces on every tool call, and what it does not stop, so you know what else to harden."
order: 6
section: "Concepts"
---

A WebMCP tool runs in the user's tab with the user's cookies. Whoever can call the tool, an agent or a script injected into the page, acts as the user. Handrail narrows that; it does not remove it. The full text is in [`docs/security.md`](../../docs/security.md); this page is a summary.

## What is enforced

1. **Writes need confirmation.** With `Confirm.Page` the runtime shows a modal dialog with the tool name and the arguments as text. Only a trusted click (`event.isTrusted`) allows. Esc or Cancel declines.
2. **The server re-checks.** A write is refused without a one-time token, minted through `POST /_webmcp/confirm/{tool}` after Allow. The token is an HMAC over the tool, a SHA-256 of the canonical arguments, the user id and an expiry of 60 seconds, plus a nonce spent on first use. Replay, another tool, other arguments, another user or expiry all fail with 403.
3. **The same checks as the rest of the app.** JSON content type, `Sec-Fetch-Site` same-origin when sent, a valid antiforgery token, `[Authorize]`, a signed-in user for writes, schema validation and a rate limit of 30 calls per minute per user and tool. Errors are short codes, never stack traces.
4. **Origin exposure.** Tools register with no `exposedTo` unless you configure explicit HTTPS origins.
5. **Untrusted output.** `ReturnsUntrusted = true` sends `untrustedContentHint` and wraps the result in `<untrusted-content>`, with control characters removed.
6. **No inline script.** Descriptors live in a JSON data block that browsers do not execute, and the runtime is a same-origin module, so a strict CSP needs no `unsafe-inline`.

## What it does not stop

- **Script injection into your page (XSS).** A script on the page can read the antiforgery token and call `/confirm`, then `/invoke`. Keep XSS out with a strict CSP and output encoding; treat Handrail as a second wall.
- **A user who clicks Allow without reading.** The dialog shows exactly what will run.
- **Multi-instance deployments without a shared key.** Tokens and spent nonces live in process memory. Set `ConfirmationKey` to the same bytes on every instance and keep a user on one instance, or a valid token can be refused. It is never forged.
- **Browser behaviour.** The page cannot tell whether a browser honours `consequentialHint`. That is why `Confirm.Browser` is off by default.

Report a vulnerability privately through GitHub security advisories on the repository.
