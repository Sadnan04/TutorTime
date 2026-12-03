import 'package:flutter/foundation.dart';

@immutable
class Tutor {
  const Tutor({
    required this.id,
    required this.name,
    required this.subjects,
    required this.biography,
    required this.sessionMinutes,
    required this.hourlyNote,
    this.hasAvailableSlots = true,
  });

  final String id;
  final String name;
  final List<String> subjects;
  final String biography;
  final int sessionMinutes;
  final String hourlyNote;
  final bool hasAvailableSlots;

  String get biographyPreview {
    const previewLength = 110;
    if (biography.length <= previewLength) return biography;
    return '${biography.substring(0, previewLength).trimRight()}...';
  }

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    return parts.map((part) => part[0]).take(2).join().toUpperCase();
  }
}
