$dir = "$env:LOCALAPPDATA\Pub\Cache\hosted\pub.dev\flutter_paystack-1.0.7\lib"
Get-ChildItem -Path $dir -Recurse -Filter *.dart | ForEach-Object {
    $content = Get-Content $_.FullName -Raw
    $content = $content -replace '\bheadline1\b', 'displayLarge'
    $content = $content -replace '\bsubtitle1\b', 'titleMedium'
    $content = $content -replace '\bheadline6\b', 'titleLarge'
    Set-Content -Path $_.FullName -Value $content
}
