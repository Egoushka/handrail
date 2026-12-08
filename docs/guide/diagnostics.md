---
title: "Diagnostics"
description: "The WM diagnostic IDs Handrail raises at build time, at startup and at first render, with what each means."
order: 5
section: "Reference"
---

The IDs mirror the checks of a companion site checker, Levelset, so a finding on a live page and a build error name the same problem. The mapping is in [`docs/analyzers.md`](../../docs/analyzers.md).

## Diagnostics

| ID | Severity | Raised by |
|---|---|---|
| WM0001 | error | analyzer, and the registry at startup |
| WM0002 | error | generator; form tag helper at first render |
| WM0003 | error | generator; registry at startup |
| WM0004 | error | generator |
| WM0005 | warning | analyzer |
| WM0006 | warning | generator; form tag helper throws |
| WM0007 | error | generator |
| WM0010 | warning | analyzer |
| WM0011 | error | form tag helper at first render |
| WM0020 | warning | analyzer |
| WM0030 | warning | analyzer |

## What each one means

- **WM0001**: a write lacks `Consequential = true`, or has no explicit `Confirm`, or uses `Confirm.None` without `AllowUnconfirmedWrite`.
- **WM0002**: the tool name is not 1-128 characters of `A-Za-z0-9_.-`.
- **WM0003**: two tools share a name.
- **WM0004**: a parameter type has no JSON Schema mapping, such as `object`, `TimeSpan`, non-string dictionary keys or recursive types.
- **WM0005**: `ReadOnly = true` on a tool that is also `Consequential`, or whose name reads like a write.
- **WM0006**: the tool has no description (no XML summary and no `Description`). A form tool without `webmcp-description` throws.
- **WM0007**: the method is private, generic, or in a generic type.
- **WM0010**: `Confirm.None` with `AllowUnconfirmedWrite = true`. An agent or an injected prompt can run the write as the user.
- **WM0011**: `webmcp-autosubmit` on a form that is not `webmcp-readonly`.
- **WM0020**: the return type looks user-generated (Comment, Review, Message, Email, Feedback, Reply) and `ReturnsUntrusted = true` is missing.
- **WM0030**: a parameter, or a property of a parameter record, is named like a secret: password, token, apiKey, secret, credential.

## Runtime checks

- More than `MaxToolsPerPage` tools on a page logs a warning.
- `WebMcpExposure.To(...)` throws on `*`, `http`, wildcards and paths.

## Suppress a diagnostic

Use the normal way: `#pragma warning disable WM0010`, or an `.editorconfig` severity. A suppressed WM0001 still fails at startup, because the registry applies the same rule.
