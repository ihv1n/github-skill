<#
  Install the `github` skill for every agent on this machine.
  Idempotent. No git, no gh, no admin rights.

    powershell -ExecutionPolicy Bypass -File install.ps1            # install
    powershell -ExecutionPolicy Bypass -File install.ps1 -WhatIf    # dry run
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param()

$source = Join-Path $PSScriptRoot "SKILL.md"
if (-not (Test-Path $source)) { throw "SKILL.md not found next to this script." }

# Only directories whose parent already exists get a copy: never invent an agent install.
$targets = @(
  @{ Label = "Claude Code (all projects)"; Dir = Join-Path $env:USERPROFILE ".claude\skills\github";          Parent = Join-Path $env:USERPROFILE ".claude\skills" },
  @{ Label = "OpenCode (all projects)";    Dir = Join-Path $env:USERPROFILE ".config\opencode\skills\github"; Parent = Join-Path $env:USERPROFILE ".config\opencode\skills" }
)

# When this folder sits inside a project (.opencode/skills/github), install there too.
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..\..") -ErrorAction SilentlyContinue
if ($repoRoot -and (Test-Path (Join-Path $repoRoot.Path ".opencode\skills"))) {
  $targets += @{ Label = "This project"; Dir = Join-Path $repoRoot.Path ".opencode\skills\github"; Parent = Join-Path $repoRoot.Path ".opencode\skills" }
}

foreach ($t in $targets) {
  if (-not (Test-Path $t.Parent)) { Write-Host ("skip  {0} - not installed here" -f $t.Label) -ForegroundColor DarkGray; continue }
  if ((Resolve-Path $t.Dir -ErrorAction SilentlyContinue).Path -eq (Resolve-Path $PSScriptRoot).Path) {
    Write-Host ("ok    {0} - source" -f $t.Label) -ForegroundColor DarkGray; continue
  }
  if ($PSCmdlet.ShouldProcess($t.Dir, "copy SKILL.md")) {
    New-Item -ItemType Directory -Force -Path $t.Dir | Out-Null
    Copy-Item $source (Join-Path $t.Dir "SKILL.md") -Force
    Write-Host ("ok    {0} -> {1}" -f $t.Label, $t.Dir) -ForegroundColor Green
  }
}

# Empty PAT check: the server starts, then every write 401s. Cheaper to catch here.
$token = $env:GITHUB_PERSONAL_ACCESS_TOKEN
$settings = Join-Path $env:USERPROFILE ".claude\settings.json"
if (-not $token -and (Test-Path $settings)) {
  try {
    $cfg = Get-Content $settings -Raw | ConvertFrom-Json
    if ($cfg.mcpServers.github.env.GITHUB_PERSONAL_ACCESS_TOKEN) { $token = $cfg.mcpServers.github.env.GITHUB_PERSONAL_ACCESS_TOKEN }
  } catch { }
}
if (-not $token) {
  Write-Host "`nWARNING: GITHUB_PERSONAL_ACCESS_TOKEN is empty." -ForegroundColor Yellow
  Write-Host "  Reads may work; every write will fail with 401." -ForegroundColor Yellow
  Write-Host "  Set a PAT with 'repo' scope in the MCP server's env block, then restart the agent." -ForegroundColor Yellow
}

# Agents that discover instructions from a file, not a skill dir (Codex, Cursor): paste into AGENTS.md / CLAUDE.md.
Write-Host @"

Add to AGENTS.md (or CLAUDE.md) if your agent ignores skill directories:

  ## GitHub
  Use the `github` MCP server for all repo reads/writes; git and gh may not exist.
  Read .opencode/skills/github/SKILL.md before any write. Never commit to the
  default branch - create_branch first. Merge only after the user says so.

MCP server block, for any agent that does not have it yet:

  "github": { "command": "npx", "args": ["-y", "@modelcontextprotocol/server-github"],
              "env": { "GITHUB_PERSONAL_ACCESS_TOKEN": "<pat with repo scope>" } }

Verify: ask the agent "open a PR on <owner>/<repo>". 401 = bad token.
"@ -ForegroundColor Cyan
