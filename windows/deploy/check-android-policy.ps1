param([switch]$Generate)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
$tools = (Resolve-Path "$root/../tools").Path
$poly = "$tools/poly"
$gnat = Get-ChildItem "$poly/gnat-local/*/bin/gnatmake.exe" | Select-Object -First 1
if (!$gnat) {throw 'Missing GNAT toolchain'}
$reference = Join-Path $tools "flag-reference-$PID.txt"
$previous = $env:Path, $env:OCAMLLIB, $env:CAML_LD_LIBRARY_PATH
Push-Location $root
try {
    $env:Path = "$poly/otp-local/bin;$poly/elixir/bin;$($gnat.DirectoryName);$poly/cyg/usr/bin;$env:Path"
    $env:OCAMLLIB = & "$poly/cyg/usr/bin/cygpath.exe" -u "$poly/cyg/usr/lib/ocaml"
    $env:CAML_LD_LIBRARY_PATH = "$env:OCAMLLIB/stublibs"
    $options = @()
    if ($Generate) {$options += '--generate'}
    & elixir.bat common/session_policy/generate.exs @options
    if ($LASTEXITCODE) {throw 'Session generation failed'}
    & elixir.bat tests/flag_import/check.exs @options --reference $reference
    if ($LASTEXITCODE) {throw 'Flag generation failed'}
    $env:Path = $previous[0]
    & ./tests/flag_import/check-local.ps1 -Reference $reference
} finally {
    $env:Path, $env:OCAMLLIB, $env:CAML_LD_LIBRARY_PATH = $previous
    if (Test-Path -LiteralPath $reference) {Remove-Item -LiteralPath $reference}
    Pop-Location
}
