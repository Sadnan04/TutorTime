import 'package:flutter/foundation.dart';

@immutable
class BookingSlot {
  const BookingSlot({required this.id, required this.startsAt});

  final String id;
  final DateTime startsAt;

  DateTime get date => DateTime(startsAt.year, startsAt.month, startsAt.day);
}
