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
  });

  final String id;
  final String name;
  final List<String> subjects;
  final String biography;
  final int sessionMinutes;
  final String hourlyNote;

  String get biographyPreview {
    const previewLength = 110;
    if (biography.length <= previewLength) return biography;
    return '${biography.substring(0, previewLength).trimRight()}...';
  }
}
