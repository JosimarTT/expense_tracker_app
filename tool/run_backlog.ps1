# Runs backlog items unattended, each in a new headless Claude Code session.
#
#   powershell -ExecutionPolicy Bypass -File tool\run_backlog.ps1 -Tasks D9,D11
#
# Stops at the first failure and leaves the worktree as it is. Results to
# validate are in review\REVIEW.md, session logs in review\logs.

param(
    [Parameter(Mandatory = $true)][string[]]$Tasks,
    [string]$Model = 'opus',
    [int]$SessionMinutes = 60,
    # Checks the preconditions and lists the items without starting a session.
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

$handoff = Join-Path $root '.claude\CURRENT_TASK.md'
$review = Join-Path $root 'review\REVIEW.md'
$logs = Join-Path $root 'review\logs'
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Stop-Run($message) {
    Write-Host "STOPPED: $message" -ForegroundColor Red
    exit 1
}

function Find-Claude {
    $command = Get-Command claude -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    $bundled = Get-ChildItem "$env:USERPROFILE\.vscode\extensions\anthropic.claude-code-*\resources\native-binary\claude.exe" -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime | Select-Object -Last 1
    if ($bundled) { return $bundled.FullName }
    Stop-Run 'Claude Code CLI not found.'
}

# Runs a program with a time limit. Returns its exit code, or $null on timeout,
# after killing the process tree it started.
function Invoke-Limited($file, $arguments, $minutes, $log, $stdin) {
    $options = @{
        FilePath               = $file
        ArgumentList           = $arguments
        NoNewWindow            = $true
        PassThru               = $true
        RedirectStandardOutput = $log
        RedirectStandardError  = "$log.err"
    }
    if ($stdin) { $options.RedirectStandardInput = $stdin }
    $process = Start-Process @options
    $null = $process.Handle # Without this, ExitCode stays empty.
    if (-not $process.WaitForExit($minutes * 60000)) {
        taskkill /PID $process.Id /T /F | Out-Null
        return $null
    }
    return $process.ExitCode
}

function Test-Clean { -not (git status --porcelain) }

# The item's "- ID ..." line and its indented continuation lines.
function Get-ItemLines($id) {
    $found = $false
    foreach ($line in [IO.File]::ReadAllLines($handoff)) {
        if ($line -match "^- $id\b") { $found = $true; $line }
        elseif ($found -and $line -match '^\s+\S') { $line }
        else { $found = $false }
    }
}

function Remove-Item-FromBacklog($id) {
    $item = @(Get-ItemLines $id)
    $kept = @([IO.File]::ReadAllLines($handoff) | Where-Object { $item -notcontains $_ })
    [IO.File]::WriteAllLines($handoff, [string[]]$kept, $utf8)
}

function Stop-Task($id, $reason) {
    [IO.File]::AppendAllText($review, "`n## $id - STOPPED`n`n$reason`nLogs: review/logs/. The worktree was left as it was.`n", $utf8)
    Stop-Run "${id}: $reason"
}

$Tasks = @($Tasks -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })

if (-not (Test-Path $handoff)) { Stop-Run '.claude\CURRENT_TASK.md is missing.' }
foreach ($id in $Tasks) {
    if (-not (Get-ItemLines $id)) { Stop-Run "$id is not in the backlog." }
}
$claude = Find-Claude
if (-not $DryRun -and -not (Test-Clean)) { Stop-Run 'Commit or stash your changes first.' }

if ($DryRun) {
    Write-Host "CLI: $claude"
    Write-Host "Worktree clean: $(Test-Clean)"
    foreach ($id in $Tasks) { Write-Host ''; Get-ItemLines $id | Write-Host }
    exit 0
}

New-Item -ItemType Directory -Force $logs | Out-Null
if (-not (Test-Path $review)) {
    [IO.File]::WriteAllText($review, "# Backlog runs: what to validate`n", $utf8)
}

# The sessions call adb by name.
$sdk = $env:ANDROID_HOME
if (-not $sdk) { $sdk = Join-Path $env:LOCALAPPDATA 'Android\sdk' }
$env:PATH = "$sdk\platform-tools;$env:PATH"

powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'start_emulator.ps1')
if ($LASTEXITCODE -ne 0) { Write-Host 'No emulator: screenshots will be missing.' -ForegroundColor Yellow }

$template = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'backlog_prompt.md'))

foreach ($id in $Tasks) {
    Write-Host "$(Get-Date -Format HH:mm) $id started"
    $before = git rev-parse HEAD
    $item = @(Get-ItemLines $id) -join "`n"
    $prompt = Join-Path $logs "$id.prompt.md"
    [IO.File]::WriteAllText($prompt, $template.Replace('{{ID}}', $id).Replace('{{ITEM}}', $item), $utf8)

    $arguments = @(
        '-p', '--model', $Model, '--name', "backlog-$id",
        '--permission-mode', 'acceptEdits', '--permission-prompts', 'none',
        '--settings', 'tool/backlog_settings.json', '--strict-mcp-config'
    )
    $code = Invoke-Limited $claude $arguments $SessionMinutes (Join-Path $logs "$id.session.log") $prompt
    if ($null -eq $code) { Stop-Task $id "The session passed $SessionMinutes minutes." }
    if ($code -ne 0) { Stop-Task $id "The session failed with exit code $code (error or usage limit)." }
    if ((git rev-parse HEAD) -eq $before) { Stop-Task $id 'The session made no commit.' }
    if (-not (Test-Clean)) { Stop-Task $id 'The session left uncommitted files.' }
    if (-not (Select-String -Path $review -Pattern "^## $id\b" -Quiet)) { Stop-Task $id 'The session wrote no review entry.' }

    # Checked again here, so a session's own report is not the only evidence.
    $code = Invoke-Limited 'cmd.exe' '/c flutter analyze' 5 (Join-Path $logs "$id.analyze.log")
    if ($code -ne 0) { Stop-Task $id 'flutter analyze failed or timed out.' }
    $code = Invoke-Limited 'cmd.exe' '/c flutter test --timeout 30s' 5 (Join-Path $logs "$id.test.log")
    if ($code -ne 0) { Stop-Task $id 'flutter test failed or timed out.' }

    Remove-Item-FromBacklog $id
    Write-Host "$(Get-Date -Format HH:mm) $id committed and checked" -ForegroundColor Green
}

Write-Host "Done. Validate with review\REVIEW.md"
