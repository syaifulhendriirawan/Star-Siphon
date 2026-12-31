<#
.SYNOPSIS
Runs Star-Siphon headless Godot 4.8 tests with a hard timeout and log error check.

.EXAMPLE
pwsh -File game/tests/run_tests.ps1
pwsh -File game/tests/run_tests.ps1 -Filter test_mining_rig
pwsh -File game/tests/run_tests.ps1 -SelfTestFail
#>
[CmdletBinding()]
param(
	[string]$Filter = "",
	[switch]$SelfTestFail,
	[int]$TimeoutSec = 90,
	[string]$GodotBin = ""
)

$ErrorActionPreference = "Stop"

function Resolve-GodotBinary([string]$ExplicitPath) {
	if (-not [string]::IsNullOrWhiteSpace($ExplicitPath)) {
		if (Test-Path $ExplicitPath) { return (Resolve-Path $ExplicitPath).Path }
		throw "Godot binary not found at: $ExplicitPath"
	}
	if (-not [string]::IsNullOrWhiteSpace($env:GODOT_BIN) -and (Test-Path $env:GODOT_BIN)) {
		return (Resolve-Path $env:GODOT_BIN).Path
	}
	$cmd = Get-Command godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
	if ($cmd) { return $cmd.Source }
	$defaultWin = "C:\Godot\Godot_v4.8-stable_win64_console.exe"
	if (Test-Path $defaultWin) { return $defaultWin }
	throw "Godot 4.8 console binary not found. Set GODOT_BIN or pass -GodotBin."
}

$godot = Resolve-GodotBinary $GodotBin
$projectDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

$argsList = @("--headless", "--path", $projectDir, "--script", "res://tests/test_runner.gd")
if ($SelfTestFail) {
	$argsList += @("--", "--self-test-fail")
} elseif (-not [string]::IsNullOrWhiteSpace($Filter)) {
	$argsList += @("--", "--filter=$Filter")
}

$psi = [System.Diagnostics.ProcessStartInfo]::new()
$psi.FileName = $godot
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.CreateNoWindow = $true
foreach ($a in $argsList) {
	[void]$psi.ArgumentList.Add($a)
}

$proc = [System.Diagnostics.Process]::new()
$proc.StartInfo = $psi
try {
	[void]$proc.Start()
	$stdoutTask = $proc.StandardOutput.ReadToEndAsync()
	$stderrTask = $proc.StandardError.ReadToEndAsync()

	if (-not $proc.WaitForExit($TimeoutSec * 1000)) {
		try { $proc.Kill($true) } catch { }
		Write-Error "Godot headless test runner timed out after ${TimeoutSec}s and was terminated."
		exit 124
	}
	$proc.WaitForExit()
	$exitCode = $proc.ExitCode
	$stdout = $stdoutTask.GetAwaiter().GetResult()
	$stderr = $stderrTask.GetAwaiter().GetResult()

	if (-not [string]::IsNullOrEmpty($stdout)) { Write-Host $stdout.TrimEnd() }
	if (-not [string]::IsNullOrEmpty($stderr)) { Write-Host $stderr.TrimEnd() }

	$combined = ($stdout + "`n" + $stderr) -split "`r?`n"
	$errorLines = $combined | Where-Object { $_ -match '^\s*(SCRIPT ERROR:|ERROR:|Parse Error:|SHADER ERROR:)|Shader compilation failed' }

	if ($SelfTestFail) {
		if ($exitCode -eq 1) {
			Write-Host "Self-test failure detection verified (exit code 1)."
			exit 0
		}
		Write-Error "Expected exit code 1 for -SelfTestFail, got $exitCode."
		exit 1
	}

	if ($exitCode -ne 0) {
		Write-Error "Headless tests failed with exit code $exitCode."
		exit $exitCode
	}
	if ($errorLines.Count -gt 0) {
		Write-Error "Headless tests exited 0 but logged $($errorLines.Count) Godot error line(s)."
		exit 1
	}
	if (-not ($combined -match '^Results: [1-9][0-9]* passed, 0 failed$')) {
		Write-Error "Missing passing summary line ('Results: N passed, 0 failed')."
		exit 1
	}
	exit 0
}
finally {
	$proc.Dispose()
}
