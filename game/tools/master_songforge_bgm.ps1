param(
    [string]$RawRoot = "C:\Users\qcraz\Desktop\claude-projects\tools\SongForge-MCP\output\trpg_bgm\renders"
)

$ErrorActionPreference = "Stop"
$gameRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$outputRoot = Join-Path $gameRoot "assets\audio\ambience"
$workRoot = Join-Path $gameRoot ".codex_tmp\bgm_mastering"
$manifestPath = Join-Path $gameRoot "docs\bgm_production_manifest.json"
New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null
New-Item -ItemType Directory -Path $workRoot -Force | Out-Null

$tracks = @(
    @{ id = "nox_office"; prefix = "trpg-nox-office-the-first-record_"; title = "The First Record" },
    @{ id = "apartment"; prefix = "trpg-apartment-the-empty-room_"; title = "The Empty Room" },
    @{ id = "mansion"; prefix = "trpg-mansion-inherited-silence_"; title = "Inherited Silence" },
    @{ id = "index_room"; prefix = "trpg-index-room-catalogue-without-end_"; title = "Catalogue Without End" },
    @{ id = "coast"; prefix = "trpg-coast-harbor-before-the-bell_"; title = "Harbor Before the Bell" },
    @{ id = "coast_tension"; prefix = "trpg-coast-tension-the-bell-below_"; title = "The Bell Below" },
    @{ id = "still_sea"; prefix = "trpg-still-sea-sea-without-sound_"; title = "Sea Without Sound" },
    @{ id = "still_sea_combat"; prefix = "trpg-still-sea-combat-what-failed-to-cross_"; title = "What Failed to Cross" }
)

$results = @()
foreach ($track in $tracks) {
    $source = Get-ChildItem -LiteralPath $RawRoot -File |
        Where-Object { $_.Name.StartsWith($track.prefix) -and $_.Extension -eq ".wav" } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if ($null -eq $source) {
        throw "Missing SongForge render for $($track.id) ($($track.prefix)*)"
    }

    $loopReady = Join-Path $workRoot "$($track.id)_loop_float.wav"
    $destination = Join-Path $outputRoot "$($track.id).wav"
    $loopFilter = "[0:a]atrim=start=4:end=60,asetpts=PTS-STARTPTS[body];" +
        "[0:a]atrim=start=60:end=64,asetpts=PTS-STARTPTS[tail];" +
        "[0:a]atrim=start=0:end=4,asetpts=PTS-STARTPTS[head];" +
        "[tail][head]acrossfade=d=4:c1=tri:c2=tri[seam];" +
        "[body][seam]concat=n=2:v=0:a=1[loop]"

    & ffmpeg -y -hide_banner -loglevel error -i $source.FullName `
        -filter_complex $loopFilter -map "[loop]" -ar 48000 -ac 2 -c:a pcm_f32le $loopReady
    if ($LASTEXITCODE -ne 0) { throw "Loop render failed for $($track.id)" }

    $ErrorActionPreference = "Continue"
    $analysis = (& ffmpeg -hide_banner -nostats -i $loopReady `
        -af "loudnorm=I=-24:TP=-2:LRA=7:print_format=json" -f null NUL 2>&1 | Out-String)
    $ErrorActionPreference = "Stop"
    $match = [regex]::Match($analysis, '(?s)\{\s*"input_i".*?\}')
    if (-not $match.Success) { throw "Could not parse loudness analysis for $($track.id)" }
    $measured = $match.Value | ConvertFrom-Json

    $normalize = "loudnorm=I=-24:TP=-2:LRA=7:" +
        "measured_I=$($measured.input_i):measured_LRA=$($measured.input_lra):" +
        "measured_TP=$($measured.input_tp):measured_thresh=$($measured.input_thresh):" +
        "offset=$($measured.target_offset):linear=true:print_format=summary"
    & ffmpeg -y -hide_banner -loglevel error -i $loopReady -af $normalize `
        -ar 48000 -ac 2 -c:a pcm_s16le $destination
    if ($LASTEXITCODE -ne 0) { throw "Master render failed for $($track.id)" }

    $probe = (& ffprobe -v error -show_entries "format=duration:stream=codec_name,sample_rate,channels,bits_per_sample" `
        -of json $destination | Out-String) | ConvertFrom-Json
    $ErrorActionPreference = "Continue"
    $finalAnalysis = (& ffmpeg -hide_banner -nostats -i $destination `
        -af "loudnorm=I=-24:TP=-2:LRA=7:print_format=json" -f null NUL 2>&1 | Out-String)
    $ErrorActionPreference = "Stop"
    $finalMatch = [regex]::Match($finalAnalysis, '(?s)\{\s*"input_i".*?\}')
    if (-not $finalMatch.Success) { throw "Could not verify loudness for $($track.id)" }
    $finalMeasured = $finalMatch.Value | ConvertFrom-Json
    $stream = $probe.streams[0]
    $duration = [double]$probe.format.duration
    if ([math]::Abs($duration - 60.0) -gt 0.05) { throw "Unexpected duration for $($track.id): $duration" }
    if ($stream.sample_rate -ne "48000" -or $stream.channels -ne 2 -or $stream.codec_name -ne "pcm_s16le") {
        throw "Unexpected output format for $($track.id)"
    }
    if ([double]$finalMeasured.input_tp -gt -1.8) { throw "Peak too high for $($track.id): $($finalMeasured.input_tp) dBTP" }

    $results += [ordered]@{
        id = $track.id
        title = $track.title
        source_file = $source.Name
        source_sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $source.FullName).Hash
        output_path = "res://assets/audio/ambience/$($track.id).wav"
        output_sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $destination).Hash
        duration_seconds = $duration
        sample_rate = [int]$stream.sample_rate
        channels = [int]$stream.channels
        codec = $stream.codec_name
        integrated_lufs = [double]$finalMeasured.input_i
        true_peak_dbtp = [double]$finalMeasured.input_tp
        loop_crossfade_seconds = 4
    }
    Write-Host "Mastered $($track.id): $duration sec, $($finalMeasured.input_i) LUFS, $($finalMeasured.input_tp) dBTP"
}

$manifest = [ordered]@{
    generated_at = (Get-Date).ToUniversalTime().ToString("o")
    generator = "SongForge MCP 0.5.0 / ACE-Step 1.5 SFT"
    mastering = [ordered]@{
        loop_duration_seconds = 60
        loop_crossfade_seconds = 4
        target_integrated_lufs = -24
        target_true_peak_dbtp = -2
        sample_rate = 48000
        codec = "pcm_s16le"
    }
    tracks = $results
}
$manifestJson = ($manifest | ConvertTo-Json -Depth 8) + [Environment]::NewLine
[IO.File]::WriteAllText($manifestPath, $manifestJson, (New-Object Text.UTF8Encoding($false)))
Write-Host "Wrote $manifestPath"
