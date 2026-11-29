# PAPER-only autonomous feed for OPS-GLASS.
# Refresh demo_state -> live.json, mirror store, commit+push ONLY api/live.json to branch `live`.
# Never starts bot, never reads .env, never REAL_ORDERS, never publish-app, never Phase 9.
$ErrorActionPreference = "Continue"
$Repo = "E:\artémis\ops-glass"
$Python = "python"
$Refresh = Join-Path $Repo "refresh_live_from_demo_state.py"
$LiveJson = Join-Path $Repo "api\live.json"
$StoreMirror = "C:\Users\kalis\AppData\Local\Cursor\AgentStores\cursor_agent_stores\bc-01a20ce2-c7a1-7be1-ade0-5ded27ac35c0\files\artifacts\ops-glass"
$LogDir = Join-Path $Repo "logs"
$LogFile = Join-Path $LogDir "autonomous_feed.log"
$StatusFile = Join-Path $LogDir "last_feed_status.json"
$Branch = "live"
$Remote = "origin"
$LockFile = Join-Path $LogDir "autonomous_feed.lock"

function Invoke-Git([string[]]$GitArgs) {
  $out = & git @GitArgs 2>&1
  $code = $LASTEXITCODE
  return @{ Code = $code; Out = ($out | Out-String).Trim() }
}

function Write-Log([string]$msg) {
  $ts = Get-Date -Format "yyyy-MM-ddTHH:mm:ssK"
  $line = "$ts $msg"
  Add-Content -Path $LogFile -Value $line -Encoding UTF8
  Write-Host $line
}

function Read-Metrics {
  if (-not (Test-Path $LiveJson)) { return $null }
  return Get-Content -Raw -Encoding UTF8 $LiveJson | ConvertFrom-Json
}

New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

# Single-instance lock (skip if previous tick still running)
if (Test-Path $LockFile) {
  $age = (Get-Date) - (Get-Item $LockFile).LastWriteTime
  if ($age.TotalSeconds -lt 90) {
    Write-Log "SKIP lock held ($([int]$age.TotalSeconds)s)"
    exit 0
  }
  Remove-Item $LockFile -Force -ErrorAction SilentlyContinue
}
New-Item -ItemType File -Path $LockFile -Force | Out-Null

$pushOk = $false
$pushDetail = "not attempted"
$commitSha = $null

try {
  Set-Location $Repo
  $env:GIT_TERMINAL_PROMPT = "0"

  & $Python $Refresh
  if ($LASTEXITCODE -ne 0) { throw "refresh exit $LASTEXITCODE" }

  # Mirror statics to Project store (live.json already written by refresh script)
  New-Item -ItemType Directory -Force -Path (Join-Path $StoreMirror "api") | Out-Null
  Copy-Item (Join-Path $Repo "index.html") (Join-Path $StoreMirror "index.html") -Force
  Copy-Item (Join-Path $Repo "README.md") (Join-Path $StoreMirror "README.md") -Force

  $null = Invoke-Git @("fetch", $Remote, $Branch)
  $current = (Invoke-Git @("rev-parse", "--abbrev-ref", "HEAD")).Out
  if ($current -ne $Branch) {
    $co = Invoke-Git @("checkout", "-B", $Branch, "$Remote/$Branch")
    if ($co.Code -ne 0) { $null = Invoke-Git @("checkout", "-B", $Branch) }
  }

  $null = Invoke-Git @("add", "--", "api/live.json")
  $staged = (Invoke-Git @("diff", "--cached", "--name-only")).Out
  if (-not $staged) {
    Write-Log "NOOP no live.json change"
    $m = Read-Metrics
    @{
      ok = $true
      noop = $true
      push = $false
      branch = $Branch
      remote = $Remote
      spent = $m.spent
      sol = $m.sol
      n_pos = $m.n_pos
      n_closed = $m.n_closed
      pnl = $m.pnl
      mtime = $m.mtime
      at = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK")
    } | ConvertTo-Json | Set-Content -Path $StatusFile -Encoding UTF8
    exit 0
  }

  $m = Read-Metrics
  $msg = "PAPER live feed: spent=$($m.spent_n) SOL=$($m.sol_n) pos=$($m.n_pos) closed=$($m.n_closed) pnl=$($m.pnl) mtime=$($m.mtime)"
  $cm = Invoke-Git @(
    "-c", "user.name=ops-glass-feed",
    "-c", "user.email=kaliscla5@users.noreply.github.com",
    "commit", "-m", $msg
  )
  if ($cm.Code -ne 0) { throw "git commit failed: $($cm.Out)" }

  # Rebase onto remote before push to survive concurrent ticks / one-off script commits
  $null = Invoke-Git @("fetch", $Remote, $Branch)
  $rb = Invoke-Git @("rebase", "$Remote/$Branch")
  if ($rb.Code -ne 0) {
    $null = Invoke-Git @("rebase", "--abort")
    throw "git rebase failed: $($rb.Out)"
  }
  $commitSha = (Invoke-Git @("rev-parse", "--short", "HEAD")).Out

  $push = Invoke-Git @("push", "-u", $Remote, $Branch)
  if ($push.Code -ne 0) {
    $pushDetail = $push.Out
    throw "git push failed: $pushDetail"
  }
  $pushOk = $true
  $pushDetail = "pushed $commitSha to $Remote/$Branch"
  Write-Log "OK $pushDetail | $msg"

  @{
    ok = $true
    noop = $false
    push = $true
    branch = $Branch
    remote = $Remote
    sha = $commitSha
    spent = $m.spent
    sol = $m.sol
    n_pos = $m.n_pos
    n_closed = $m.n_closed
    pnl = $m.pnl
    mtime = $m.mtime
    detail = $pushDetail
    at = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK")
  } | ConvertTo-Json | Set-Content -Path $StatusFile -Encoding UTF8
}
catch {
  Write-Log "ERR $_"
  $m = Read-Metrics
  @{
    ok = $false
    push = $pushOk
    branch = $Branch
    remote = $Remote
    sha = $commitSha
    spent = $(if ($m) { $m.spent } else { $null })
    sol = $(if ($m) { $m.sol } else { $null })
    n_pos = $(if ($m) { $m.n_pos } else { $null })
    n_closed = $(if ($m) { $m.n_closed } else { $null })
    pnl = $(if ($m) { $m.pnl } else { $null })
    mtime = $(if ($m) { $m.mtime } else { $null })
    detail = "$_"
    at = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK")
  } | ConvertTo-Json | Set-Content -Path $StatusFile -Encoding UTF8
  exit 1
}
finally {
  Remove-Item $LockFile -Force -ErrorAction SilentlyContinue
}
