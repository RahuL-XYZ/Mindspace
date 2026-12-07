# Soundscapes Asset Manifest

Flutter bundles all eight JPEGs and all eight MP3s through the directory entries in `pubspec.yaml`. The Soundscapes catalog points to these assets and the player opens the selected MP3 on demand for offline playback in the installed app.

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

## Audio Assets (`assets/audio/soundscapes/`)

All files use MPEG Layer III (MP3). Durations and average file bitrates were measured with FFprobe. The player reads duration from the audio decoder at runtime.

| File | Duration | Average bitrate | Sample rate | Channels | Size (bytes) |
|---|---:|---:|---:|---|---:|
| `forest_rain.mp3` | 6:00.281 | 256 kbps | 44.1 kHz | Stereo | 11,528,986 |
| `ocean_waves.mp3` | 11:59.448 | 160 kbps | 24 kHz | Stereo | 14,388,960 |
| `thunderstorm.mp3` | 9:41.982 | 256 kbps | 44.1 kHz | Stereo | 18,623,425 |
| `crackling_fire.mp3` | 9:54.051 | 256 kbps | 44.1 kHz | Stereo | 19,009,619 |
| `flowing_river.mp3` | 2:13.968 | 160 kbps | 24 kHz | Stereo | 2,679,360 |
| `morning_birds.mp3` | 10:36.312 | 160 kbps | 24 kHz | Stereo | 12,726,240 |
| `night_forest.mp3` | 13:36.984 | 256 kbps | 48 kHz | Mono | 26,143,488 |
| `gentle_wind.mp3` | 1:53.352 | 160 kbps | 24 kHz | Stereo | 2,267,040 |

The recordings total **107,367,118 bytes (102.39 MiB)**. Artwork adds **1,585,986 bytes (1.51 MiB)**, bringing the media total to **108,953,104 bytes (103.91 MiB)**. The Android debug APK stores the MP3s at their full size. Archive compression of the original files yields about **98.66 MiB** of audio payload, so distribution size can vary with packaging.

All eight files decoded through EOF with FFmpeg. The native player repeats the selected track without reloading it. Near-silent audio at the boundaries is part of the original recordings. At a −60 dBFS threshold, the combined lead-in and tail measure about 1.61 s for Ocean Waves, 0.54 s for Thunderstorm, 0.27 s for Morning Birds, 0.15 s for Crackling Fire, and 0.09 s for Flowing River.
