---
title: "Writing tools"
description: "Mark C# methods as WebMCP tools, choose a confirmation mode, scope tools to pages, and turn an HTML form into a tool."
order: 3
section: "Guides"
---

A tool is a public method with `[WebMcpTool]`. The source generator reads it when you build. Nothing about tool methods is looked up by reflection at run time.

## Mark a method

```csharp title="NotesTools.cs"
public class NotesTools(INoteStore notes)
{
    /// <summary>Search the user's notes by text. Use before get_note.</summary>
    [WebMcpTool("search_notes", ReadOnly = true, ReturnsUntrusted = true)]
    public IReadOnlyList<NoteSummary> Search(
        [Description("Words to look for")] string query,
        [Range(1, 20)] int limit = 5) => notes.Search(query, limit);

    /// <summary>Permanently delete a note.</summary>
    [WebMcpTool("delete_note", Consequential = true, Confirm = Confirm.Page)]
    public bool Delete(Guid id) => notes.Delete(id);
}
```

The generator builds the JSON Schema from the method signature, `[Description]`, `[Range]`, `[StringLength]`, `[Required]` and the XML summary. The server validates every call against the same schema and refuses extra members.

The tool class is registered as a scoped service, so it can take dependencies through its constructor. `AddWebMcpTools<T>()` registers the tools declared on one class. `AddWebMcpToolsFromAssembly(assembly)` registers every tool in an assembly; there you register the tool classes in the container yourself.

## Attribute properties

| Property | Meaning |
|---|---|
| `name` (constructor) | 1-128 characters of `A-Za-z0-9_.-`; defaults to the snake_case method name |
| `Title` | A display title |
| `Description` | Overrides the XML summary as the text agents read |
| `ReadOnly` | The tool never changes state; sends `readOnlyHint`. A method without it is a write |
| `Consequential` | Side effects that are hard to undo; sends `consequentialHint` |
| `ReturnsUntrusted` | Returns user-generated data; sends `untrustedContentHint` and wraps the output |
| `Confirm` | `Page` (default), `Browser` or `None` |
| `AllowUnconfirmedWrite` | Permits `Confirm.None` on a write |
| `Scope` | `App` (default) or `Page` |

## Choose how a write is confirmed

A tool that is not `ReadOnly` is a write. A write must set `Consequential = true`. The build fails otherwise (WM0001, see [Diagnostics](diagnostics.md)).

| `Confirm` | What happens | Needs |
|---|---|---|
| `Page` | A modal dialog shows the tool and its arguments; only a trusted click allows; the server demands a one-time token | nothing (the default) |
| `Browser` | The browser's own prompt is relied on | `AllowBrowserConfirm = true` in the options |
| `None` | No confirmation | `AllowUnconfirmedWrite = true`; raises warning WM0010 |

Prefer `Confirm.Page`. `Browser` is off by default because the page cannot tell whether a browser honours `consequentialHint`.

## Limit a tool to some pages

`Scope = WebMcpScope.Page` registers a tool only on pages that name its class:

```html title="A page that opts in"
<webmcp-tools set="NotesTools" />
```

`set` is a comma-separated list of tool class names, simple or full. Tools with the default `App` scope appear on every page that renders `<webmcp-tools />`. Keep the count low: a page with more than `MaxToolsPerPage` (40) tools logs a warning.

## Require sign-in or a policy

Put `[Authorize]` on the method or the class. The server evaluates it with your real policy provider. Independently, a write needs a signed-in user unless you set `RequireAuthenticatedForWrites = false`.

## Turn a form into a tool

The form tag helper makes an ordinary form a tool with no C# method:

```html title="A read-only search form"
<form method="get" action="/search" webmcp-tool="find_notes_form"
      webmcp-description="Search the notes shown on this page by a word"
      webmcp-readonly="true" webmcp-autosubmit="true">
  <input name="q" webmcp-param="Word to look for in titles and bodies" />
  <button>Search</button>
</form>
```

- `webmcp-tool` is the name (same rule as above) and `webmcp-description` is required.
- `webmcp-param` on an `input`, `select` or `textarea` gives that field its description.
- `webmcp-autosubmit` lets the agent submit the form itself. It is allowed only with `webmcp-readonly`; a form that changes state is always submitted by the person (WM0011).

The sample app uses this form in [`Index.cshtml`](../../samples/NotesApp/Pages/Index.cshtml).
