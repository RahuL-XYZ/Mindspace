# Soundscapes Asset Manifest (Phase 2)

Both `assets/images/soundscapes/` and `assets/audio/soundscapes/` are registered in `pubspec.yaml`.
All 16 media files listed below are currently **unbundled** in this repository.
- Missing image assets render an intentional nature-inspired gradient and motif fallback.
- Missing audio assets are detected via `AssetManifest` and surfaced cleanly in the player/library UI without crashing or simulating playback.

## Image Assets (`assets/images/soundscapes/`)
Recommended format: **WebP** or **JPEG** (1080×1920 px portrait, 9:16 aspect ratio, < 400 KB each, royalty-free / licensed).

| Soundscape ID | Required Filename | Subject |
|---|---|---|
| `forest_rain` | `assets/images/soundscapes/forest_rain.jpg` | Raindrops on lush green forest leaves |
| `ocean_waves` | `assets/images/soundscapes/ocean_waves.jpg` | Calm ocean waves washing onto shore |
| `thunderstorm` | `assets/images/soundscapes/thunderstorm.jpg` | Moody storm clouds over distant hills |
| `crackling_fire` | `assets/images/soundscapes/crackling_fire.jpg` | Warm campfire embers in soft evening light |
| `flowing_river` | `assets/images/soundscapes/flowing_river.jpg` | Clear forest stream over smooth stones |
| `morning_birds` | `assets/images/soundscapes/morning_birds.jpg` | Sunlit woodland canopy at dawn |
| `night_forest` | `assets/images/soundscapes/night_forest.jpg` | Tranquil moonlit pine forest |
| `gentle_wind` | `assets/images/soundscapes/gentle_wind.jpg` | Soft breeze over tall meadow grass |

## Audio Assets (`assets/audio/soundscapes/` — Phase 2)
Recommended format: **OGG Vorbis** or **AAC/M4A** (seamless loopable, 44.1 kHz stereo, 128–192 kbps).

| Soundscape ID | Required Filename |
|---|---|
| `forest_rain` | `assets/audio/soundscapes/forest_rain.mp3` |
| `ocean_waves` | `assets/audio/soundscapes/ocean_waves.mp3` |
| `thunderstorm` | `assets/audio/soundscapes/thunderstorm.mp3` |
| `crackling_fire` | `assets/audio/soundscapes/crackling_fire.mp3` |
| `flowing_river` | `assets/audio/soundscapes/flowing_river.mp3` |
| `morning_birds` | `assets/audio/soundscapes/morning_birds.mp3` |
| `night_forest` | `assets/audio/soundscapes/night_forest.mp3` |
| `gentle_wind` | `assets/audio/soundscapes/gentle_wind.mp3` |
