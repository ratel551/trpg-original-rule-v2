# BGM production

The game uses eight original instrumental BGM masters generated locally through the SongForge MCP server and ACE-Step 1.5 SFT. No reference audio, existing song, artist name, cloned voice, or copyrighted melody was supplied.

## Direction

- `nox_office` — **The First Record**: quiet warmth and cosmic unease in Nox's old office.
- `apartment` — **The Empty Room**: contemporary domestic space becoming subtly wrong.
- `mansion` — **Inherited Silence**: faded chamber music, family memory, and restrained gothic dread.
- `index_room` — **Catalogue Without End**: cold, impossible archive and intellectual terror.
- `coast` — **Harbor Before the Bell**: melancholy fishing village, wood, wind, and a distant bell.
- `coast_tension` — **The Bell Below**: the harbor motif under controlled pressure.
- `still_sea` — **Sea Without Sound**: suspended harmony, deep time, and an indifferent sea.
- `still_sea_combat` — **What Failed to Cross**: urgent seven-beat resolve without heroic trailer bombast.

All prompts and generation settings are recorded in `tools/songforge_bgm_manifest.json`. Raw MCP renders remain outside `res://` under the local SongForge output directory. Their names and hashes are recorded in `docs/bgm_production_manifest.json`.

## Mastering

`tools/master_songforge_bgm.ps1` converts the reviewed raw renders into runtime assets:

- 60-second loop
- four-second cyclic crossfade
- 48 kHz stereo PCM 16-bit WAV
- approximately -24 LUFS integrated for dialogue headroom
- true peak below -2 dBTP

Run it after new MCP renders are available:

```powershell
& .\tools\master_songforge_bgm.ps1
```

`tools/generate_audio_assets.py` now preserves these masters by default and regenerates only the nonverbal character cues. The former procedural BGM can still be rebuilt deliberately:

```powershell
python tools/generate_audio_assets.py --replace-bgm-with-procedural
```

## Generation

The game-side MCP client is reproducible at the prompt/settings level:

```powershell
& C:\Users\qcraz\Desktop\claude-projects\tools\SongForge-MCP\.venv310\Scripts\python.exe `
  tools\generate_bgm_via_mcp.py --all
```

SongForge communicates with ACE-Step over its MCP stdio tools. The client deliberately disables automatic media-player launches and never imports SongForge's generation implementation directly.
