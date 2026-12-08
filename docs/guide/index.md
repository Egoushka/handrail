---
title: "Handrail"
description: "Turn C# methods into WebMCP tools for ASP.NET Core, with the JSON Schema and the server-side safety checks generated from one attribute."
order: 1
section: "Get started"
---

Handrail is a library for ASP.NET Core apps. You put one attribute, `[WebMcpTool]`, on a C# method. At build time a source generator reads the method and emits a JSON Schema and a typed invoker. At run time a small browser script registers the method as a tool with the page, so an AI agent in the browser can call it, and the server checks every call before the method runs.

WebMCP is a draft web standard that lets a page offer tools to an agent through `document.modelContext`. The draft is a Community Group report and browser support is early preview, so expect changes. Handrail's browser runtime is one small file that follows the draft.

## Who it is for

- You build an ASP.NET Core app (Razor Pages, MVC or minimal APIs hosting pages) and want agents to act on a page as the signed-in user.
- You want the write path guarded by default: a tool that changes state needs an explicit confirmation, or the build fails.

## How it works

```text
C# method with [WebMcpTool]
  -> source generator (build time)
  -> JSON Schema and typed invoker
  -> browser tool via document.modelContext
  -> agent calls the tool
  -> server checks: antiforgery, auth, confirmation token, rate limit
  -> your method
```

Every call goes through `POST /_webmcp/invoke/{tool}`. Before your method runs, the server checks the content type, `Sec-Fetch-Site`, the antiforgery token, `[Authorize]`, a per-user rate limit, the input against the schema and, for writes, a one-time confirmation token. [Security model](security.md) lists each check.

## What it is not

- It is not a defence against script injection (XSS) into your page. A script on the page can still reach the endpoints. See [Security model](security.md).
- It is not a general MCP server. It serves the browser, not a stdio or HTTP MCP client. The README lists an MCP bridge as not built yet.
- It does not support Blazor components yet, nor minimal-API registration (`WithWebMcpTool`), a testing package or a `[PaidTool]` attribute. All are listed as not built in the [README](../../README.md).

## Packages

| Package | Contents |
|---|---|
| `Handrail` | `[WebMcpTool]`, the descriptor model, confirmation tokens, the source generator and the analyzers |
| `Handrail.AspNetCore` | endpoints, the `<webmcp-tools>` and form tag helpers, the JavaScript runtime |

Both target net8.0 and net10.0. The current version is `0.1.0-preview.1` (`Directory.Build.props`). The repo's status is "Parked": it works, and it is not under active change.

## Where to go next

- [Quickstart](quickstart.md): run the sample app and call a tool.
- [Writing tools](tools.md): the attribute, confirmation modes and form tools.
- [Configuration](configuration.md): every option, route and tag helper attribute.
- [Diagnostics](diagnostics.md): the `WM` IDs.
- [Troubleshooting](troubleshooting.md): the errors you can hit.

## Report a problem

Open an issue at [github.com/Egoushka/handrail/issues/new/choose](https://github.com/Egoushka/handrail/issues/new/choose). Include the Handrail version, the target framework and SDK version (`dotnet --version`), your OS, the browser and its version, what you did, and the output: the build diagnostic, the server log line, or the `error.code` in the JSON response. Report a security problem privately through GitHub security advisories on the repository, not in a public issue.
