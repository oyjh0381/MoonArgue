param(
    [string]$PathShimDirectory = '',
    [ValidateSet('all', 'wasm', 'wasm-gc', 'js', 'native')]
    [string]$Target = 'all'
)
$ErrorActionPreference = 'Stop'
$moonPath = (Get-Command moon -ErrorAction Stop).Source
$saved = @{}
$overrides = @{
    MOONC_OVERRIDE = 'moonc.exe'
    MOONFMT_OVERRIDE = 'moonfmt.exe'
    MOONINFO_OVERRIDE = 'mooninfo.exe'
}
Push-Location (Join-Path $PSScriptRoot '..')
try {
    if (-not $PathShimDirectory -and [Environment]::OSVersion.Platform -eq 'Win32NT') {
        $PathShimDirectory = Join-Path (Get-Location) '_build\windows-path-shims'
        if (-not (Test-Path -LiteralPath (Join-Path $PathShimDirectory 'moonc.exe'))) {
            & (Join-Path $PSScriptRoot 'windows\build-shim.ps1') | Out-Host
        }
    }
    if ($PathShimDirectory) {
        foreach ($key in $overrides.Keys) {
            $candidate = Join-Path $PathShimDirectory $overrides[$key]
            if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) {
                throw "Missing optional path adapter: $candidate"
            }
        }
        foreach ($key in $overrides.Keys) {
            $saved[$key] = [Environment]::GetEnvironmentVariable($key, 'Process')
            [Environment]::SetEnvironmentVariable($key, (Join-Path $PathShimDirectory $overrides[$key]), 'Process')
        }
    }
    $checks = @(
        @{ Args = @('fmt', '--check') },
        @{ Args = @('check', '--target', $Target, '--deny-warn') },
        @{ Args = @('test', '--target', $Target, '--deny-warn') },
        @{ Args = @('build', '--target', $Target, '--deny-warn') },
        @{ Args = @('run', 'examples/basic') },
        @{ Args = @('run', 'examples/configuration') },
        @{ Args = @('run', 'examples/alarms') },
        @{ Args = @('run', 'examples/knowledge') },
        @{ Args = @('run', 'examples/review') },
        @{ Args = @('run', 'examples/ideal_consensus') },
        @{ Args = @('run', 'examples/semantic_exchange') },
        @{ Args = @('run', 'examples/portfolio') },
        @{ Args = @('info') }
    )
    foreach ($check in $checks) {
        $arguments = $check.Args
        & $moonPath @arguments
        if ($LASTEXITCODE -ne 0) {
            throw "MoonBit verification failed: $arguments"
        }
    }
} finally {
    foreach ($key in $saved.Keys) {
        [Environment]::SetEnvironmentVariable($key, $saved[$key], 'Process')
    }
    Pop-Location
}
