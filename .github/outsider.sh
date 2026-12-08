#!/usr/bin/env bash
# Clean-install check: installs the latest published Handrail the way a stranger would, builds a tiny app against it and runs it.
# Needs curl and the .NET SDK on PATH. Nothing from a repo checkout is used. GH_TOKEN, when set, only lifts the API rate limit.
set -euo pipefail

repo="Egoushka/handrail"
packages=("Handrail.AspNetCore")
main_package="Handrail.AspNetCore"

fail() { echo "OUTSIDER-FAIL: $*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || fail "'$1' is not on PATH; a stranger needs it to use Handrail"; }

need curl
need dotnet
export DOTNET_NOLOGO=1 DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1

work="$(mktemp -d)"
server_pid=""
cleanup() {
  if [ -n "$server_pid" ]; then kill "$server_pid" 2>/dev/null || true; fi
  rm -rf "$work"
}
trap cleanup EXIT

auth=()
if [ -n "${GH_TOKEN:-}" ]; then auth=(-H "Authorization: Bearer ${GH_TOKEN}"); fi

# The newest release of any kind: /releases/latest skips prereleases, which a stranger can still install.
release_json="$work/release.json"
status="$(curl -sSL ${auth[@]+"${auth[@]}"} -H "Accept: application/vnd.github+json" -o "$release_json" -w '%{http_code}' \
  "https://api.github.com/repos/${repo}/releases?per_page=1")" || fail "cannot reach the GitHub releases API"
[ "$status" = "200" ] || fail "the GitHub releases API answered ${status} for ${repo}"
tag="$(grep -m1 '"tag_name"' "$release_json" | sed -E 's/.*"tag_name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/' || true)"
[ -n "$tag" ] || fail "no published release for ${repo}; nothing to install"
version="${tag#v}"
echo "latest release: ${tag}"

framework="net$(dotnet --version | cut -d. -f1).0"
app="$work/app"
mkdir -p "$app"

# 1. packages from nuget.org at the release's version; 2. else the .nupkg files attached to the release
write_nuget_config() {
  {
    echo '<configuration><packageSources><clear />'
    if [ -d "$work/feed" ]; then echo "<add key=\"release\" value=\"$work/feed\" />"; fi
    echo '<add key="nuget.org" value="https://api.nuget.org/v3/index.json" />'
    echo '</packageSources></configuration>'
  } >"$app/nuget.config"
}

fetch_release_assets() {
  mkdir -p "$work/feed"
  local url count=0
  while IFS= read -r url; do
    curl -fsSL -o "$work/feed/$(basename "$url")" "$url" || fail "cannot download ${url}"
    count=$((count + 1))
  done < <(grep -o '"browser_download_url"[[:space:]]*:[[:space:]]*"[^"]*\.nupkg"' "$release_json" | sed -E 's/.*"(https:[^"]*)"/\1/')
  [ "$count" -gt 0 ] || fail "${main_package} ${version} is not on nuget.org and release ${tag} has no .nupkg asset"
}

add_packages() {
  local id
  for id in "${packages[@]}"; do
    (cd "$app" && dotnet add package "$id" --version "$version") >"$work/add.log" 2>&1 || return 1
  done
}

cat >"$app/app.csproj" <<CS
<Project Sdk="Microsoft.NET.Sdk.Web">
  <PropertyGroup>
    <TargetFramework>${framework}</TargetFramework>
    <Nullable>enable</Nullable>
    <ImplicitUsings>enable</ImplicitUsings>
  </PropertyGroup>
</Project>
CS
cat >"$app/Program.cs" <<'CS'
using System.ComponentModel;
using Handrail;
using Handrail.AspNetCore;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddWebMcp();
builder.Services.AddWebMcpTools<HelloTools>();

var app = builder.Build();
app.MapWebMcp();
app.MapGet("/", () => "Hello from a Handrail app");
app.Run();

public class HelloTools
{
    /// <summary>Greet someone by name.</summary>
    [WebMcpTool("say_hello", ReadOnly = true)]
    public string SayHello([Description("Who to greet")] string name) => $"Hello, {name}";
}
CS

write_nuget_config
if add_packages; then
  echo "installed ${main_package} ${version} from nuget.org"
else
  echo "${main_package} ${version} not on nuget.org; using the release assets"
  fetch_release_assets
  write_nuget_config
  add_packages || { cat "$work/add.log" >&2; fail "cannot install ${main_package} ${version}"; }
fi

(cd "$app" && dotnet build -c Release) >"$work/build.log" 2>&1 || { cat "$work/build.log" >&2; fail "the example app does not build against ${version}"; }
(cd "$app" && dotnet list package) | grep -F "${main_package}" || fail "${main_package} is not in the restored project"

# first run: start the app on a free port and fetch the browser runtime it serves
dotnet "$app/bin/Release/${framework}/app.dll" --urls "http://127.0.0.1:0" >"$work/run.log" 2>&1 &
server_pid=$!
url=""
while [ -z "$url" ]; do
  kill -0 "$server_pid" 2>/dev/null || { cat "$work/run.log" >&2; fail "the app exited before it listened"; }
  url="$(grep -o 'http://127\.0\.0\.1:[0-9]*' "$work/run.log" | head -n1 || true)"
  [ -n "$url" ] || sleep 1
done
curl -fsS "${url}/_webmcp/runtime.js" -o "$work/runtime.js" || fail "the app did not serve /_webmcp/runtime.js"
[ -s "$work/runtime.js" ] || fail "/_webmcp/runtime.js is empty"
curl -fsS "${url}/" | grep -q "Hello from a Handrail app" || fail "the app did not answer /"

echo "OUTSIDER-OK: ${main_package} ${version}"
