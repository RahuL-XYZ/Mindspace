import 'package:flutter/material.dart';

import 'models/soundscape.dart';

/// Curated Phase 1 collection of ambient soundscapes.
abstract final class SoundscapeCatalog {
  static const List<Soundscape> items = [
    Soundscape(
      id: 'forest_rain',
      title: 'Forest Rain',
      description: 'Soft rain filtering through a quiet canopy',
      category: SoundscapeCategory.nature,
      imageAsset: 'assets/images/soundscapes/forest_rain.jpg',
      audioAsset: 'assets/audio/soundscapes/forest_rain.mp3',
      palette: SoundscapePalette(
        topColor: Color(0xFF284237),
        bottomColor: Color(0xFF15241E),
        accentColor: Color(0xFF8FB9A3),
        icon: Icons.water_drop_rounded,
      ),
    ),
    Soundscape(
      id: 'ocean_waves',
      title: 'Ocean Waves',
      description: 'Slow, rhythmic surf along a calm shore',
      category: SoundscapeCategory.relax,
      imageAsset: 'assets/images/soundscapes/ocean_waves.jpg',
      audioAsset: 'assets/audio/soundscapes/ocean_waves.mp3',
      palette: SoundscapePalette(
        topColor: Color(0xFF2B4D59),
        bottomColor: Color(0xFF142730),
        accentColor: Color(0xFF9CBFC4),
        icon: Icons.waves_rounded,
      ),
    ),
    Soundscape(
      id: 'thunderstorm',
      title: 'Thunderstorm',
      description: 'Distant rolling thunder and steady rainfall',
      category: SoundscapeCategory.sleep,
      imageAsset: 'assets/images/soundscapes/thunderstorm.jpg',
      audioAsset: 'assets/audio/soundscapes/thunderstorm.mp3',
      palette: SoundscapePalette(
        topColor: Color(0xFF2D3648),
        bottomColor: Color(0xFF151923),
        accentColor: Color(0xFF9AA8C7),
        icon: Icons.thunderstorm_rounded,
      ),
    ),
    Soundscape(
      id: 'crackling_fire',
      title: 'Crackling Fire',
      description: 'Warm hearth embers gently popping at dusk',
      category: SoundscapeCategory.relax,
      imageAsset: 'assets/images/soundscapes/crackling_fire.jpg',
      audioAsset: 'assets/audio/soundscapes/crackling_fire.mp3',
      palette: SoundscapePalette(
        topColor: Color(0xFF4F3227),
        bottomColor: Color(0xFF241510),
        accentColor: Color(0xFFD9A679),
        icon: Icons.local_fire_department_rounded,
      ),
    ),
    Soundscape(
      id: 'flowing_river',
      title: 'Flowing River',
      description: 'Clear mountain stream over smooth stones',
      category: SoundscapeCategory.focus,
      imageAsset: 'assets/images/soundscapes/flowing_river.jpg',
      audioAsset: 'assets/audio/soundscapes/flowing_river.mp3',
      palette: SoundscapePalette(
        topColor: Color(0xFF2D4C4A),
        bottomColor: Color(0xFF152726),
        accentColor: Color(0xFF93C4BC),
        icon: Icons.water_rounded,
      ),
    ),
    Soundscape(
      id: 'morning_birds',
      title: 'Morning Birds',
      description: 'Gentle dawn chorus in a sunlit woodland',
      category: SoundscapeCategory.nature,
      imageAsset: 'assets/images/soundscapes/morning_birds.jpg',
      audioAsset: 'assets/audio/soundscapes/morning_birds.mp3',
      palette: SoundscapePalette(
        topColor: Color(0xFF485A3A),
        bottomColor: Color(0xFF1E2918),
        accentColor: Color(0xFFC8D69B),
        icon: Icons.wb_twilight_rounded,
      ),
    ),
    Soundscape(
      id: 'night_forest',
      title: 'Night Forest',
      description: 'Still nocturnal woods with soft crickets',
      category: SoundscapeCategory.sleep,
      imageAsset: 'assets/images/soundscapes/night_forest.jpg',
      audioAsset: 'assets/audio/soundscapes/night_forest.mp3',
      palette: SoundscapePalette(
        topColor: Color(0xFF1E2D2B),
        bottomColor: Color(0xFF0E1615),
        accentColor: Color(0xFFA8C5A0),
        icon: Icons.nights_stay_rounded,
      ),
    ),
    Soundscape(
      id: 'gentle_wind',
      title: 'Gentle Wind',
      description: 'Warm breeze moving through tall meadow grass',
      category: SoundscapeCategory.focus,
      imageAsset: 'assets/images/soundscapes/gentle_wind.jpg',
      audioAsset: 'assets/audio/soundscapes/gentle_wind.mp3',
      palette: SoundscapePalette(
        topColor: Color(0xFF3E5245),
        bottomColor: Color(0xFF1B2720),
        accentColor: Color(0xFFB5CEB9),
        icon: Icons.air_rounded,
      ),
    ),
  ];
}
