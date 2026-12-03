import 'package:flutter/material.dart';

import '../../../../core/domain/booking.dart';
import '../../../../core/domain/booking_status.dart';
import '../../../../core/domain/repositories/booking_repository.dart';
import '../../../../core/providers/auth_scope.dart';
import '../../../../core/providers/booking_provider.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../widgets/booking_card.dart';
import 'booking_details_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key, this.repository, this.studentId});

  final BookingRepository? repository;
  final String? studentId;

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  Future<List<Booking>>? _bookingsFuture;
  BookingProvider? _bookingProvider;
  String? _effectiveStudentId;
  int _lastMutationVersion = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final provider = BookingScope.maybeOf(context);
    final studentId =
        widget.studentId ?? AuthScope.maybeOf(context)?.currentUser?.id;
    final mutationVersion = provider?.mutationVersion ?? 0;

    if (_bookingsFuture == null ||
        !identical(provider, _bookingProvider) ||
        studentId != _effectiveStudentId ||
        mutationVersion != _lastMutationVersion) {
      _bookingProvider = provider;
      _effectiveStudentId = studentId;
      _lastMutationVersion = mutationVersion;
      _loadBookings();
    }
  }

  void _loadBookings() {
    final provider = _bookingProvider;
    final studentId = _effectiveStudentId;

    if (studentId == null || studentId.isEmpty) {
      _bookingsFuture = Future.value(const <Booking>[]);
      return;
    }

    if (provider != null) {
      _bookingsFuture = provider.getBookingsForStudent(studentId);
      return;
    }

    final repository = widget.repository;
    if (repository != null) {
      _bookingsFuture = repository.getBookingsForStudent(studentId);
      return;
    }

    _bookingsFuture = Future.value(const <Booking>[]);
  }

  void _retry() {
    setState(_loadBookings);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Bookings'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Upcoming'),
              Tab(text: 'Past'),
            ],
          ),
        ),
        body: FutureBuilder<List<Booking>>(
          future: _bookingsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 40),
                      const SizedBox(height: AppSpacing.sm),
                      const Text('Could not load your bookings.'),
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton(
                        onPressed: _retry,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final bookings = snapshot.data ?? [];
            final upcoming =
                bookings
                    .where(
                      (booking) => booking.status == BookingStatus.upcoming,
                    )
                    .toList()
                  ..sort((a, b) => a.startAt.compareTo(b.startAt));

            final past =
                bookings
                    .where(
                      (booking) => booking.status != BookingStatus.upcoming,
                    )
                    .toList()
                  ..sort((a, b) => b.startAt.compareTo(a.startAt));

            return TabBarView(
              children: [
                _buildBookingList(
                  bookings: upcoming,
                  emptyMessage: 'You have no upcoming bookings.',
                ),
                _buildBookingList(
                  bookings: past,
                  emptyMessage: 'Your past bookings will appear here.',
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBookingList({
    required List<Booking> bookings,
    required String emptyMessage,
  }) {
    if (bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.event_note_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: bookings.length,
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        return BookingCard(
          booking: bookings[index],
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BookingDetailsScreen(
                  booking: bookings[index],
                  repository: widget.repository,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
