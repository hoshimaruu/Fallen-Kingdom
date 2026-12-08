$ErrorActionPreference = 'Stop'
$path = Join-Path $PSScriptRoot 'Data\map_3_dialogue.json'
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
    throw "Map 3 dialogue file not found: $path. Extract this patch into the project folder containing project.godot."
}
$original = [System.IO.File]::ReadAllText($path)
$null = ConvertFrom-Json -InputObject $original -ErrorAction Stop
# U+2019 is unsupported by the current dialogue font; use the ASCII apostrophe.
$updated = $original.Replace([string][char]0x2019, "'")
# Also handle JSON files that encode the same character as a Unicode escape.
$updated = [regex]::Replace($updated, '(?<!\\)\\u2019', "'", [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
$null = ConvertFrom-Json -InputObject $updated -ErrorAction Stop
if ($updated -ceq $original) {
    Write-Host 'No unsupported curly apostrophes found. No changes made.'
    exit 0
}
[System.IO.File]::WriteAllText($path, $updated, (New-Object System.Text.UTF8Encoding($false)))
Write-Host 'Fixed Map 3 dialogue apostrophes. No scene or script changes.'
