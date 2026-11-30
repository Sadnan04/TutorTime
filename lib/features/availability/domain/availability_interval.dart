class AvailabilityInterval {
  const AvailabilityInterval({
    required this.startMinutes,
    required this.endMinutes,
  });

  final int startMinutes;
  final int endMinutes;

  bool get isValid =>
      startMinutes >= 0 &&
      endMinutes <= 24 * 60 &&
      startMinutes < endMinutes;

  bool overlaps(AvailabilityInterval other) =>
      startMinutes < other.endMinutes &&
      other.startMinutes < endMinutes;
}
