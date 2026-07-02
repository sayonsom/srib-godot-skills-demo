<#
.SYNOPSIS
  One-step setup for the SRIB Godot skills demo on Windows.

.DESCRIPTION
  Run this once, right after cloning the repo on Windows (PowerShell 5.1+ or
  PowerShell 7). It:
    1. installs the tooling (Python check + openpyxl for .xlsx backlogs),
    2. makes sure a Godot 4.6.x binary is available (auto-downloads the official
       Windows build if you don't have one),
    3. finds the six SRIB skills bundled in the repo (or in %USERPROFILE%\.claude\
       skills) and installs any that are missing into your personal skills dir so
       Claude Code can use them,
    4. proves the demo project compiles + runs (headless import + smoke test) and
       that the srib-identify parser reads the bundled backlog,
    5. prints exactly what to run next.

  Safe to re-run (idempotent). Nothing here is destructive.

.EXAMPLE
  # If scripts are blocked, allow this one for the current process:
  powershell -ExecutionPolicy Bypass -File .\ONE_STEP_WINDOWS.ps1

.NOTES
  Overrides (set as environment variables before running):
    $env:GODOT           = "C:\path\to\godot.exe"   use an existing binary
    $env:GODOT_VERSION   = "4.6.2"                   which Godot to fetch if none found
    $env:GODOT_URL       = "https://...zip"          exact download URL
    $env:SKIP_GODOT_DOWNLOAD = "1"                    never auto-download
    $env:SKIP_SKILL_INSTALL  = "1"                    don't copy bundled skills to your profile
#>

$ErrorActionPreference = 'Continue'
$RepoRoot = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
Set-Location $RepoRoot

$GodotVersion = if ($env:GODOT_VERSION) { $env:GODOT_VERSION } else { "4.6.2" }
$Failed  = $false
$GodotBin = $null

function Step($m) { Write-Host "`n==> $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "  [ok] $m"   -ForegroundColor Green }
function Warn($m) { Write-Host "  [!]  $m"   -ForegroundColor Yellow }
function Err($m)  { Write-Host "  [x]  $m"   -ForegroundColor Red }
function Have($c) { return [bool](Get-Command $c -ErrorAction SilentlyContinue) }

$SkillNames = @('srib-identify','srib-triage','srib-view','srib-model','srib-design','srib-integration')

# ---------- 0. platform ----------------------------------------------------
Step "Checking platform"
Ok "Windows / PowerShell $($PSVersionTable.PSVersion)"

# ---------- 1. Python + openpyxl (for .xlsx backlogs; CSV needs nothing) ----
Step "Ensuring Python 3 + openpyxl (for .xlsx feature backlogs)"
$Py = $null
foreach ($c in @('py','python','python3')) { if (Have $c) { $Py = $c; break } }
if ($Py) {
    $pyver = & $Py --version 2>&1
    Ok "Python: $pyver"
    & $Py -c "import openpyxl" 2>$null
    if ($LASTEXITCODE -eq 0) {
        Ok "openpyxl already installed"
    } else {
        Warn "openpyxl missing - installing (only needed for .xlsx; CSV backlogs need nothing)"
        & $Py -m pip install --user openpyxl 2>$null | Out-Null
        & $Py -c "import openpyxl" 2>$null
        if ($LASTEXITCODE -eq 0) { Ok "openpyxl installed" } else { Warn "Could not install openpyxl. Use CSV backlogs, or run: $Py -m pip install --user openpyxl" }
    }
} else {
    Warn "Python not found. Needed only for .xlsx parsing; CSV backlogs work without it."
    Warn "Install from https://www.python.org/downloads/ or 'winget install Python.Python.3'."
}

# ---------- 2. Godot 4.6.x --------------------------------------------------
Step "Ensuring Godot $GodotVersion (Forward+)"

function Find-Godot {
    if ($env:GODOT -and (Test-Path $env:GODOT)) { return $env:GODOT }
    foreach ($c in @('godot','godot4','Godot')) {
        $g = Get-Command $c -ErrorAction SilentlyContinue
        if ($g) { return $g.Source }
    }
    # common auto-download location from a previous run
    $local = Join-Path $env:LOCALAPPDATA 'Godot'
    if (Test-Path $local) {
        $exe = Get-ChildItem -Path $local -Filter 'Godot_v*.exe' -Recurse -ErrorAction SilentlyContinue |
               Where-Object { $_.Name -notmatch 'console' } | Select-Object -First 1
        if ($exe) { return $exe.FullName }
    }
    return $null
}

function Get-GodotDownloadUrl {
    $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'windows_arm64' } else { 'win64' }
    $asset = "Godot_v$GodotVersion-stable_$arch.exe.zip"
    if ($env:GODOT_URL) { return $env:GODOT_URL }
    return "https://github.com/godotengine/godot/releases/download/$GodotVersion-stable/$asset"
}

$GodotBin = Find-Godot
if ($GodotBin) {
    $ver = (& $GodotBin --version 2>$null | Select-Object -First 1)
    Ok "Godot found: $GodotBin ($ver)"
    if ($ver -notmatch '^4\.6') { Warn "This project targets Godot 4.6.x; you have $ver - it may still open." }
} elseif ($env:SKIP_GODOT_DOWNLOAD -eq '1') {
    Warn "No Godot found and SKIP_GODOT_DOWNLOAD=1. Verification will be skipped."
} else {
    $url = Get-GodotDownloadUrl
    $dest = Join-Path $env:LOCALAPPDATA 'Godot'
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    $zip = Join-Path $env:TEMP "godot_$GodotVersion.zip"
    Warn "No Godot found - downloading from: $url"
    try {
        Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
        Expand-Archive -Path $zip -DestinationPath $dest -Force
        Remove-Item $zip -ErrorAction SilentlyContinue
        $exe = Get-ChildItem -Path $dest -Filter 'Godot_v*.exe' -Recurse -ErrorAction SilentlyContinue |
               Where-Object { $_.Name -notmatch 'console' } | Select-Object -First 1
        if ($exe) {
            $GodotBin = $exe.FullName
            Ok "Godot installed: $GodotBin"
            Warn "Tip: add '$dest' to your PATH to call 'godot' directly."
        } else { Err "Extracted archive but couldn't find the Godot .exe." }
    } catch {
        Err "Download failed: $($_.Exception.Message)"
        Err "Get Godot $GodotVersion from https://godotengine.org/download/windows/ then re-run with:"
        Err "  `$env:GODOT='C:\path\to\godot.exe'; .\ONE_STEP_WINDOWS.ps1"
    }
}

# ---------- 3. skills: repo bundle and/or profile install ------------------
Step "Locating the six SRIB skills (repo bundle or personal install)"
$UserSkills    = if ($env:CLAUDE_SKILLS_DIR) { $env:CLAUDE_SKILLS_DIR } else { Join-Path $env:USERPROFILE '.claude\skills' }
$BundledSkills = Join-Path $RepoRoot '.claude\skills'
$AltBundled    = Join-Path $RepoRoot 'skills'

function Has-AllSkills($dir) {
    if (-not (Test-Path $dir)) { return $false }
    foreach ($s in $SkillNames) { if (-not (Test-Path (Join-Path $dir $s))) { return $false } }
    return $true
}

$ResolvedSkills = $null
foreach ($cand in @($BundledSkills, $AltBundled, $UserSkills)) {
    if ($cand -and (Has-AllSkills $cand)) { $ResolvedSkills = $cand; break }
}
if ($ResolvedSkills) {
    Ok "All six skills found in: $ResolvedSkills"
    if ($ResolvedSkills -eq $BundledSkills -or $ResolvedSkills -eq $AltBundled) {
        Ok "These are bundled in the repo - Claude Code auto-loads them when you run 'claude' here."
    }
} else {
    Warn "Not all six skills are bundled in the repo or present in $UserSkills."
}

# Copy bundled skills that are missing from the personal dir (never overwrites).
if ((Test-Path $BundledSkills) -and ($env:SKIP_SKILL_INSTALL -ne '1')) {
    $installed = @()
    foreach ($s in $SkillNames) {
        $src = Join-Path $BundledSkills $s
        $dst = Join-Path $UserSkills $s
        if ((Test-Path $src) -and -not (Test-Path $dst)) {
            New-Item -ItemType Directory -Force -Path $UserSkills | Out-Null
            Copy-Item -Recurse -Force $src $dst
            $installed += $s
        }
    }
    if ($installed.Count -gt 0) { Ok "Installed bundled skills into ${UserSkills}: $($installed -join ' ')" }
    else { Ok "Personal skills dir already covered (nothing to copy)." }
    if (-not $ResolvedSkills -and (Has-AllSkills $UserSkills)) { $ResolvedSkills = $UserSkills }
}

# ---------- 4. srib-identify parser sanity check ---------------------------
Step "Testing the srib-identify parser on the bundled backlog"
$Parser = $null
foreach ($d in @($ResolvedSkills, $BundledSkills, $UserSkills)) {
    if ($d) {
        $p = Join-Path $d 'srib-identify\scripts\parse_excel.py'
        if (Test-Path $p) { $Parser = $p; break }
    }
}
$Backlog = Join-Path $RepoRoot 'backlog\srib_feature_backlog.xlsx'
if ($Parser -and $Py -and (Test-Path $Backlog)) {
    $out = & $Py $Parser $Backlog 2>$null
    if ($LASTEXITCODE -eq 0) {
        $n = ([regex]::Matches(($out -join "`n"), '"feature_name"')).Count
        Ok "Parser read the backlog: $n features detected"
    } else {
        Warn "Parser could not read the .xlsx (openpyxl?). The skill also has a CSV fallback."
    }
} else {
    Warn "Skipping parser check (skill parser, Python, or backlog not available)."
}

# ---------- 5. verify the demo compiles + runs -----------------------------
Step "Verifying the demo project (headless import + smoke test)"
if ($GodotBin) {
    Write-Host "  Using Godot: $GodotBin"
    & $GodotBin --headless --path $RepoRoot --editor --quit | Out-Null
    Write-Host "  -- headless smoke test --"
    & $GodotBin --headless --path $RepoRoot "res://tests/smoke.tscn"
    if ($LASTEXITCODE -eq 0) { Ok "Project verified: import clean, smoke test PASS." }
    else { Err "Smoke test failed (exit $LASTEXITCODE) - see output above."; $Failed = $true }
} else {
    Warn "Skipped (no Godot). After installing Godot, run:"
    Warn "  godot --headless --path . --editor --quit"
    Warn "  godot --headless --path . res://tests/smoke.tscn"
}

# ---------- done -----------------------------------------------------------
Write-Host ""
Write-Host "------------------------------------------------------------"
if (-not $Failed) { Write-Host "  You are ready to use the SRIB skills on Windows." -ForegroundColor Green }
else { Write-Host "  Setup finished with warnings - check the [x] lines above." -ForegroundColor Yellow }
Write-Host "------------------------------------------------------------`n"

$godotHint = if ($GodotBin) { $GodotBin } else { 'godot' }
@"
Next steps (the skills run *inside Claude Code*, from this directory):

  1. Open Claude Code here:            cd "$RepoRoot"; claude
  2. Intake a backlog:                 srib-identify backlog/srib_feature_backlog.xlsx
  3. Read the generated plan:          issues/EXECUTION_PLAN.md
  4. Implement, ticket by ticket:      srib-view / srib-model / srib-design / srib-integration SRIB-NNN
  5. Route ad-hoc ideas:               srib-triage "your idea 1; your idea 2"

Try it live:
  - Run the demo app:      $godotHint --path . scenes/home_view.tscn
  - Re-verify anytime:     $godotHint --headless --path . res://tests/smoke.tscn

Learn / build your own:
  - docs/BUILDING_ON_LINUX.md   the workflow guide (Linux-focused; applies to Windows too)
  - docs/WALKTHROUGH.md         rebuild this demo from the spreadsheet
  - DEMO_LOG.md                 which skill produced which file
"@ | Write-Host

if ($Failed) { exit 1 } else { exit 0 }
