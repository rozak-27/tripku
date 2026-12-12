import 'package:flutter/material.dart';

import '../../data/destinations.dart';
import '../../models/trip.dart';
import '../../widgets/add_trip_sheet.dart';
import '../../widgets/stitch_ui.dart';

/// Halaman wrapper yang meneruskan ke komponen AddTripSheet bergaya Stitch.
class TripFormScreen extends StatelessWidget {
  const TripFormScreen({
    super.key,
    this.trip,
    this.destination,
    this.useDestinationTemplate = false,
    this.initialBudget,
  });

  final Trip? trip;
  final Destination? destination;
  final bool useDestinationTemplate;
  final double? initialBudget;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(trip == null ? 'Tambah trip' : 'Edit trip')),
      body: MobileFrame(
        child: SingleChildScrollView(
          child: AddTripSheet(
            trip: trip,
            destination: destination,
            useDestinationTemplate: useDestinationTemplate,
            initialBudget: initialBudget,
          ),
        ),
      ),
    );
  }
}
