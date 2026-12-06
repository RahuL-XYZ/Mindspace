import 'package:flutter/material.dart';

/// Categories for ambient soundscapes.
enum SoundscapeCategory {
  relax('Relax', Icons.waves_rounded),
  sleep('Sleep', Icons.nights_stay_rounded),
  focus('Focus', Icons.center_focus_strong_rounded),
  nature('Nature', Icons.park_rounded);

  const SoundscapeCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Filter options shown in the Soundscapes library.
enum SoundscapeFilter {
  all('All'),
  relax('Relax'),
  sleep('Sleep'),
  focus('Focus'),
  nature('Nature'),
  favourites('Favourites');

  const SoundscapeFilter(this.label);

  final String label;
}

/// Intentional fallback visual palette when photographic assets are absent.
@immutable
class SoundscapePalette {
  const SoundscapePalette({
    required this.topColor,
    required this.bottomColor,
    required this.accentColor,
    required this.icon,
  });

  final Color topColor;
  final Color bottomColor;
  final Color accentColor;
  final IconData icon;
}

/// Immutable metadata model for a Mindspace ambient soundscape.
@immutable
class Soundscape {
  const Soundscape({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.imageAsset,
    required this.audioAsset,
    required this.palette,
    this.audioUrl,
    this.isFavourite = false,
  });

  final String id;
  final String title;
  final String description;
  final SoundscapeCategory category;
  final String imageAsset;
  final String audioAsset;
  final String? audioUrl;
  final SoundscapePalette palette;
  final bool isFavourite;

  Soundscape copyWith({bool? isFavourite}) {
    return Soundscape(
      id: id,
      title: title,
      description: description,
      category: category,
      imageAsset: imageAsset,
      audioAsset: audioAsset,
      audioUrl: audioUrl,
      palette: palette,
      isFavourite: isFavourite ?? this.isFavourite,
    );
  }
}
