---
title: "Troubleshooting"
description: "Fix the build errors, startup exceptions, HTTP error codes and browser warnings Handrail produces, and report a problem."
order: 7
section: "Reference"
---

Error responses from the endpoints are JSON: `{"error": {"code": "...", "message": "..."}}`. The headings below use the code or the message you see. The server also logs one line per call: `webmcp tool=... action=... user=... outcome=... ms=...`. The user is a hash.

## Build error WM0001: a write tool is rejected

The tool is not `ReadOnly`, so it is a write. A write must set `Consequential = true` and an explicit `Confirm`, and `Confirm.None` also needs `AllowUnconfirmedWrite = true`.

Fix: mark it read-only if it only reads, otherwise write `[WebMcpTool("name", Consequential = true, Confirm = Confirm.Page)]`. Suppressing the diagnostic does not help: the registry throws the same rule at startup (next entry).

## Startup exception: "WM0001: write tool '...' must set Consequential = true"

`MapWebMcp()` builds the registry at startup, so a bad tool fails when the app starts, not on the first call. The three messages are `must set Consequential = true`, `uses Confirm.None without AllowUnconfirmedWrite = true` and `uses Confirm.Browser, which is off`.

Fix: set `Consequential`, set `AllowUnconfirmedWrite`, or for `Confirm.Browser` set `AllowBrowserConfirm = true` in `AddWebMcp`.

## Startup exception: "declares no [WebMcpTool] methods, or the Handrail source generator did not run"

`AddWebMcpTools<T>()` found no generated tools on `T`. Either the class has no `[WebMcpTool]` method, or the generator did not run for its assembly.

Fix: check the method is public, not generic and has the attribute. If you reference the projects instead of the package, add the generator and analyzer references with `OutputItemType="Analyzer"` as the sample does (see [Quickstart](quickstart.md#install)).

## Build errors WM0002, WM0003, WM0004, WM0007

These come from the generator: a bad tool name, a duplicate name, a parameter type with no JSON Schema (`object`, `TimeSpan`, recursive types), or a private or generic method. A duplicate name also throws at startup as "WM0003: tool name '...' is registered twice."

Fix: see [Diagnostics](diagnostics.md) and change the name, type or visibility.

## Exception from a view: WM0006 or WM0011 on a form

The form tag helper throws when the page first renders: `WM0006: form tool '...' needs webmcp-description` or `WM0011: form tool '...' asks for webmcp-autosubmit but is not webmcp-readonly`. A bad `webmcp-tool` name throws `WM0002`.

Fix: add `webmcp-description`, add `webmcp-readonly="true"`, or remove `webmcp-autosubmit`.

## ArgumentException from WebMcpExposure.To

The message is `'...' is not an explicit https origin (no wildcard, http, path or trailing slash).`

Fix: pass origins like `https://agent.example`, with no path, no trailing slash and no `*`.

## 415 unsupported_media_type

The request was not JSON ("Send application/json."). Only the browser runtime and clients that send `Content-Type: application/json` can call the endpoints.

## 403 forbidden_origin

The request carried a `Sec-Fetch-Site` header that was not `same-origin`: the call came from another site. The endpoint is for the page's own origin.

## 403 antiforgery

Antiforgery validation failed. The runtime sends the token from the page's data block in the header named by the antiforgery options (`X-CSRF-TOKEN` unless you set one). A hand-made request has no valid token, and neither does a page cached from before the user's session changed.

Fix: render the page with `<webmcp-tools />` for the current user, and do not cache it across users.

## 401 unauthenticated and 403 forbidden

"Not allowed." The user failed `[Authorize]`, or the tool is a write and nobody is signed in. A write needs a signed-in user while `RequireAuthenticatedForWrites` is `true`.

Fix: sign in with your authentication scheme. Turn the option off only if anonymous writes are intended.

## 403 confirmation_required and confirmation_invalid

"This action needs the user's confirmation." A `Confirm.Page` write reached `/invoke` without a token (`confirmation_required`) or with one the server refuses (`confirmation_invalid`). A token is valid for 60 seconds, once, for one tool, one set of arguments and one user.

Fix: let the dialog mint the token, then call with the same arguments. Behind several instances, set the same `ConfirmationKey` on all of them and keep a user on one instance.

## 429 rate_limited

"Too many calls; try again later." More than `RateLimitPerMinute` (30) calls to one tool by one user in a minute. Anonymous callers are counted by IP address.

Fix: wait, or raise the option. `0` turns the limit off.

## 400 bad_request and invalid_input

`bad_request` means the body is not a JSON object under 64 KB, or you asked `/confirm` for a tool that needs no token. `invalid_input` carries the schema message: the arguments do not match the generated schema, or they have extra members.

Fix: send `{"arguments": {...}}` that matches the tool's `inputSchema`.

## 404 unknown_tool

No tool has that name. Names are case-sensitive and set by the attribute, or by the snake_case method name when the attribute has none.

## 500 tool_failed

"The tool failed." Your method threw. The response hides the detail; the exception is in the server log as `webmcp tool ... failed`.

## The tools do not appear in the browser

The runtime does nothing in a browser without WebMCP and throws nothing. Check in this order:

1. `<webmcp-tools />` is in the layout, and `@addTagHelper *, Handrail.AspNetCore` is enabled.
2. The browser supports the WebMCP draft (`document.modelContext`). Support is early preview.
3. The console. `[handrail] using navigator.modelContext; the WebMCP draft defines document.modelContext.` means an early-preview build is in use; tools still register. `[handrail] could not register <tool>: ...` names the tool the browser refused. `[handrail] bad config: ...` means the data block could not be parsed.
4. A page-scoped tool (`Scope = WebMcpScope.Page`) shows only where `<webmcp-tools set="ClassName" />` names its class.

## The user declined this action

The runtime raises this error to the agent when the user presses Esc or Cancel in the confirmation dialog. It is the expected result of a refusal, not a fault.

## Log warning: page registers N tools

`webmcp page registers {Count} tools; more than {Max} makes agents choose worse (WM-030)`. Reduce the tools on that page with `Scope = Page` and `set`, or raise `MaxToolsPerPage`.

## Report a problem

Open an issue at [github.com/Egoushka/handrail/issues/new/choose](https://github.com/Egoushka/handrail/issues/new/choose). Include:

- the Handrail version and target framework, and `dotnet --version`
- your OS, and the browser and its version
- the command you ran or the page you opened
- the output: the build diagnostic, the server log line, or the `error` JSON
- a minimal tool class that reproduces it

Report security problems privately through GitHub security advisories, not as an issue.
