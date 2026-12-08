---
title: "Quickstart"
description: "Install Handrail, run the sample notes app, and confirm that a tool is registered and the server guards it."
order: 2
section: "Get started"
---

This page installs Handrail, runs the sample app from the repository, and ends with a check that proves it works.

## Install

You need the .NET SDK. The repo pins `10.0.100` with `rollForward: latestFeature` in `global.json`; the libraries target net8.0 and net10.0, and CI builds with both 8.0.x and 10.0.x.

In your own app, the README gives this route:

```bash title="Add the package"
dotnet add package Handrail.AspNetCore --prerelease
```

`Handrail.AspNetCore` brings `Handrail` (the attribute, generator and analyzers) with it.

> [!NOTE]
> When this page was written, neither `Handrail` nor `Handrail.AspNetCore` was listed on nuget.org, and the repo has no release tag yet. The release workflow in `docs/releasing.md` publishes on a `v*` tag. Until a package exists, use a clone as below.

To use a clone from your own app, pack it and add the folder as a package source, or reference the projects the way the sample does:

```xml title="NotesApp.csproj (from the sample)"
<ItemGroup>
  <ProjectReference Include="..\..\src\Handrail.AspNetCore\Handrail.AspNetCore.csproj" />
  <ProjectReference Include="..\..\src\Handrail.Generators\Handrail.Generators.csproj" OutputItemType="Analyzer" ReferenceOutputAssembly="false" />
  <ProjectReference Include="..\..\src\Handrail.Analyzers\Handrail.Analyzers.csproj" OutputItemType="Analyzer" ReferenceOutputAssembly="false" />
</ItemGroup>
```

The last two lines load the generator and the analyzers. Without them nothing generates tools.

## Run the sample

```bash title="Clone and run"
git clone https://github.com/Egoushka/handrail.git
cd handrail
dotnet run --project samples/NotesApp -c Release
```

The app prints the address it listens on. Open it in a browser. You see a list of notes, a "Sign in as the demo user" button and a search form. The sample has one demo user and an in-memory note store ([`Program.cs`](../../samples/NotesApp/Program.cs)).

The sample exposes four tools from [`NotesTools.cs`](../../samples/NotesApp/NotesTools.cs): `search_notes` and `get_note` (read-only), and `add_note` and `delete_note` (writes with `Confirm.Page`). The search form also becomes a tool, `find_notes_form`, through the form tag helper.

> [!NOTE]
> The build and the run of the sample were not verified on the machine that wrote this page. The commands come from the repo's files.

## Check it worked

1. The runtime is served. With the app running, `GET /_webmcp/runtime.js` returns JavaScript with `Content-Type: text/javascript` and an `ETag`.
2. The page carries the tool data. In the page source, find `<script type="application/json" id="handrail-config">` and a `<script type="module" src="/_webmcp/runtime.js?v=...">` next to it.
3. The server guards the endpoint. A plain request to a write tool is refused:

   ```bash title="A direct call is refused"
   curl -i -X POST http://localhost:5000/_webmcp/invoke/delete_note
   ```

   Use the address the app printed instead of `localhost:5000`. You get an error response: `415` with `unsupported_media_type` because the call is not JSON. A JSON call without a valid antiforgery token gets `403` with `antiforgery`. See [Troubleshooting](troubleshooting.md).
4. In a browser with native WebMCP, the page registers the tools through `document.modelContext`. In a browser without WebMCP the runtime does nothing and throws nothing.

## Add Handrail to your app

Three steps, as in the README:

```csharp title="Program.cs"
builder.Services.AddWebMcp();
builder.Services.AddWebMcpTools<NotesTools>();
app.MapWebMcp();   // POST /_webmcp/invoke/{tool}, POST /_webmcp/confirm/{tool}, GET /_webmcp/runtime.js
```

```html title="_ViewImports.cshtml and the layout"
@addTagHelper *, Handrail.AspNetCore
<webmcp-tools />
```

Put `<webmcp-tools />` in the layout. It writes the data block and the runtime module. Then write a tool class: see [Writing tools](tools.md).
