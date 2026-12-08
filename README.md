<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/banner-dark.svg">
  <img alt="handrail: Turns C# methods into WebMCP tools for ASP.NET Core, with the JSON Schema and the server-side safety checks generated from one attribute." src=".github/readme/banner-light.svg" width="100%">
</picture>

<p>
  <a href="https://github.com/Egoushka/handrail/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/Egoushka/handrail/actions/workflows/ci.yml/badge.svg"></a>
  <a href="LICENSE"><img alt="Licence: MIT" src="https://img.shields.io/badge/licence-MIT-5f5a51"></a>
</p>

Turns C# methods into WebMCP tools for ASP.NET Core, with the JSON Schema and the server-side safety checks generated from one attribute.

**Status: Parked.** It works; I am not changing it now and may come back. This is preview `0.1.0-preview.1`, not yet
on NuGet, and the repository has no release tag.

WebMCP is a draft web standard (a Community Group report) that lets a page offer tools to an AI agent in the browser
through `document.modelContext`; browser support is early preview. With Handrail, one attribute on a C# method is the
source of truth for the browser tool, its JSON Schema and the server checks that guard it, so an agent can act on a
page as the signed-in user without a second description of the method that can drift.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/demo-dark.svg">
  <img alt="Terminal recording: the sample app: the tools it registers, one generated schema, a direct call refused" src=".github/readme/demo-light.svg">
</picture>

<sub>A real run against <a href="samples/NotesApp">samples/NotesApp</a>, built and started as in the Quickstart: the four
tools the page registers, the schema generated for <code>delete_note</code>, and a direct call to its endpoint with no
antiforgery token, which the server refuses.</sub>

## Quickstart

You need the .NET 10 SDK, git and curl. The packages are not on NuGet yet, so this builds the sample notes app from a
clone, starts it and asks it twice; it needs no account.

```sh
git clone --depth 1 https://github.com/Egoushka/handrail && cd handrail
dotnet build samples/NotesApp -c Release -o out
ASPNETCORE_URLS=http://localhost:5080 out/NotesApp &
for i in $(seq 60); do curl -sf -o /dev/null localhost:5080/ && break; sleep 1; done
curl -sf localhost:5080/ | grep -o '"name":"[a-z_]*"'
curl -s -w ' [%{http_code}]\n' -H 'Content-Type: application/json' -d '{"id":"3f2504e0-4f89-11d3-9a0c-0305e82c3301"}' localhost:5080/_webmcp/invoke/delete_note
kill %1
```

The first call lists the tools the page registers, read from the data block the `<webmcp-tools>` tag helper writes into
the page. The second is a hand-made call to a write tool: it gets `403` with `antiforgery`. Run the app without the
`&` and open its address in a Chromium build with WebMCP to see the page register the tools.

### Use it in your own app

This needs the repo cloned beside your project, because there is no package to add yet. Reference the three projects
the way [samples/NotesApp/NotesApp.csproj](samples/NotesApp/NotesApp.csproj) does (the last two load the generator and
the analyzers). [examples/hello/Program.cs](examples/hello/Program.cs) is the smallest app that uses it: one read-only
tool, to copy into an empty `Microsoft.NET.Sdk.Web` project. Then:

```csharp
public class NotesTools(INoteStore notes)
{
    /// <summary>Search the user's notes by text. Use before get_note.</summary>
    [WebMcpTool("search_notes", ReadOnly = true, ReturnsUntrusted = true)]
    public IReadOnlyList<NoteSummary> Search(
        [Description("Words to look for")] string query,
        [Range(1, 20)] int limit = 5) =>
        notes.All()
            .Where(n => n.Title.Contains(query, StringComparison.OrdinalIgnoreCase) || n.Body.Contains(query, StringComparison.OrdinalIgnoreCase))
            .Take(limit)
            .Select(n => new NoteSummary(n.Id, n.Title))
            .ToList();

    /// <summary>Permanently delete a note.</summary>
    [WebMcpTool("delete_note", Consequential = true, Confirm = Confirm.Page)]
    public bool Delete(Guid id) => notes.Delete(id);
}
```

```csharp
builder.Services.AddWebMcp();
builder.Services.AddWebMcpTools<NotesTools>();
app.MapWebMcp();            // POST /_webmcp/invoke/{tool}, POST /_webmcp/confirm/{tool}, GET /_webmcp/runtime.js
```

```html
@addTagHelper *, Handrail.AspNetCore
<webmcp-tools />            <!-- in the layout: data block + the runtime module -->
```

## What it does

- A source generator reads the method signature, `[Description]`, `[Range]`, `[StringLength]`, `[Required]` and the XML
  summary, and emits the JSON Schema and a typed invoker at build time. There is no reflection over tool methods at
  runtime, and the server validates every call against the same schema.
- A write needs `Consequential = true` and an explicit `Confirm`, or the build fails (WM0001).
- `Confirm.Page` shows a modal dialog that only a trusted click can allow, and the server refuses the call without a
  one-time token minted after that click. A script that calls the endpoint directly gets 403.
- Antiforgery, `[Authorize]` policies, a signed-in user for writes, a per-user rate limit, JSON-only requests and
  `Sec-Fetch-Site` checks sit in front of every call.
- One small browser runtime file registers the tools through `document.modelContext` and does nothing, without
  throwing, in a browser that has no WebMCP.
- Targets net8.0 and net10.0.

```mermaid
flowchart LR
  A[C# method with WebMcpTool] --> B[Source generator]
  B --> C[JSON Schema and typed invoker]
  C --> D[Browser tool via document.modelContext]
  D --> E[Agent calls the tool]
  E --> F[Server checks: antiforgery, auth, confirmation token, rate limit]
  F --> A
```

## What it does not do

- It is not a defence against script injection (XSS) into your page: a script on the page can still reach the
  endpoints. [docs/security.md](docs/security.md) lists the limits.
- It is not a general MCP server: it serves the browser, not a stdio or HTTP MCP client.
- Not built yet: Blazor components, an MCP bridge (`[McpExpose]`), a paid-tool bridge (`[PaidTool]` via
  x402-mcp-dotnet), minimal-API `WithWebMcpTool`, a testing package.
- No NuGet package and no release tag yet.

## Packages

| Package | Contents |
|---|---|
| `Handrail` | `[WebMcpTool]`, descriptor model, confirmation tokens, source generator, analyzers |
| `Handrail.AspNetCore` | endpoints, `<webmcp-tools>` and form tag helpers, JavaScript runtime |

## Paying per call

An agent can pay for a WebMCP tool with x402 and no human in the loop: the page calls its paid endpoint, gets a 402,
the agent host signs a capped payment, and the tool returns. The measured flow (Chromium with native WebMCP, local
chain and test token, 25 runs per scenario) is in
[x402-webmcp-lab](https://github.com/Egoushka/lab/tree/main/x402-webmcp-lab): a median of 261.9 ms from tool call to
result on 200 ms blocks, 25 of 25 runs succeeded (`results.json` there). That lab is plain JavaScript; a `[PaidTool]`
attribute that does the same from a C# method is planned.

## Docs

- [docs/guide](docs/guide/index.md): the guide, from [quickstart](docs/guide/quickstart.md) and
  [tools](docs/guide/tools.md) to [configuration](docs/guide/configuration.md) and
  [troubleshooting](docs/guide/troubleshooting.md)
- [docs/security.md](docs/security.md): the security model and its limits
- [docs/analyzers.md](docs/analyzers.md): diagnostics and their mapping to Levelset checks
- [docs/releasing.md](docs/releasing.md): how a tag becomes a NuGet release
- [CHANGELOG.md](CHANGELOG.md)
- [UPGRADING.md](UPGRADING.md): how to read what a release changes

## Help and feedback

Open an [issue](https://github.com/Egoushka/handrail/issues/new/choose) for a bug or a question, or start a
[discussion](https://github.com/Egoushka/handrail/discussions). Handrail has no `doctor` command (it is a library): put the `Handrail` lines of `dotnet list package` in a bug report. Security reports go through the repository's
[security policy](https://github.com/Egoushka/handrail/security/policy).

Licence: [MIT](LICENSE).
