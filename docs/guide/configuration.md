---
title: "Configuration"
description: "Every Handrail option, route, tag helper attribute, service method and the defaults of each."
order: 4
section: "Reference"
---

Options go in the callback of `AddWebMcp`:

```csharp title="Program.cs"
builder.Services.AddWebMcp(o =>
{
    o.ExposedTo = WebMcpExposure.To("https://agent.example");
    o.RateLimitPerMinute = 60;
});
```

Handrail reads no environment variables and no configuration file of its own.

## Options

`WebMcpOptions` (`src/Handrail.AspNetCore/WebMcpOptions.cs`):

| Option | Default | Meaning |
|---|---|---|
| `ExposedTo` | `WebMcpExposure.SameOriginOnly` | Which origins may see the tools |
| `RequireAuthenticatedForWrites` | `true` | A tool that is not read-only needs a signed-in user |
| `AllowBrowserConfirm` | `false` | Allows `Confirm.Browser` |
| `RateLimitPerMinute` | `30` | Calls per minute per user and tool; `0` turns the limit off |
| `MaxToolsPerPage` | `40` | A page with more tools gets a log warning |
| `Path` | `/_webmcp` | The route prefix of the endpoints |
| `ConfirmationKey` | `null` | Bytes that sign confirmation tokens; when null each process makes its own |
| `NonceProvider` | `null` | Returns the CSP nonce for the script tags when the tag helper is not given one |

### ExposedTo

`SameOriginOnly` registers tools with no `exposedTo`, so the browser shows them to the page's own origin. `WebMcpExposure.To("https://agent.example")` lists explicit origins. It throws `ArgumentException` for a wildcard, `http`, a path or a trailing slash.

### ConfirmationKey

Set the same key on every instance when you run more than one, and keep a user on one instance. See [Security model](security.md#what-it-does-not-stop). The key is a secret: load it from your secret store, not from source.

## Routes

`MapWebMcp()` maps these under `Path`. It returns the route group, so you can add filters or policies.

| Route | Purpose |
|---|---|
| `GET /_webmcp/runtime.js` | The browser runtime; cached for one hour, with an `ETag` |
| `POST /_webmcp/invoke/{tool}` | Runs a tool |
| `POST /_webmcp/confirm/{tool}` | Mints a one-time confirmation token for a write |

Requests to the two `POST` routes must be JSON, and the body must be a JSON object under 64 KB. Responses are `Cache-Control: no-store`. Error responses are JSON with an `error.code` and an `error.message`; the codes are listed in [Troubleshooting](troubleshooting.md).

## Service methods

| Method | Purpose |
|---|---|
| `AddWebMcp(configure)` | Adds the pipeline: tokens, rate limit, antiforgery, authorization |
| `AddWebMcpTools<T>()` | Registers the tools declared on class `T`; throws if it has none |
| `AddWebMcpToolsFromAssembly(assembly)` | Registers every tool of an assembly |
| `MapWebMcp()` | Maps the three routes |

`AddWebMcp` also calls `AddAntiforgery` and sets the antiforgery header name to `X-CSRF-TOKEN` when none is set.

## Tag helpers

Enable them with `@addTagHelper *, Handrail.AspNetCore`.

| Element and attribute | Purpose |
|---|---|
| `<webmcp-tools />` | Writes the config data block and the runtime module |
| `set` | Comma-separated tool class names for page-scoped tools |
| `nonce` | CSP nonce for the script tag |
| `form webmcp-tool` | Name of a form tool |
| `form webmcp-description` | Required description |
| `form webmcp-readonly` | Marks the form read-only |
| `form webmcp-autosubmit` | Lets the agent submit; read-only forms only |
| `input`, `select`, `textarea` `webmcp-param` | Description of that field |

## Build and test the repository

Commands for working on Handrail itself, from the repo's `CLAUDE.md` and CI:

```bash title="Build, test and pack"
dotnet test Handrail.slnx
node --test src/Handrail.AspNetCore/runtime/webmcp.runtime.test.mjs
dotnet pack Handrail.slnx -c Release --no-build -o artifacts
```

The solution builds with warnings as errors. The JavaScript runtime tests need Node; CI uses Node 24.
