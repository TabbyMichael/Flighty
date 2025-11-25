import '../utils/navigation_utils.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/flight/flight_bloc.dart';
import '../blocs/flight/flight_event.dart';
import 'home_screen.dart';
import '../services/haptics_service.dart';
import '../widgets/airport_autocomplete_field.dart';

class SearchFormScreen extends StatefulWidget {
  const SearchFormScreen({super.key});

  @override
  State<SearchFormScreen> createState() => _SearchFormScreenState();
}

enum TripType { roundTrip, oneWay }

class _SearchFormScreenState extends State<SearchFormScreen> {
  final _origCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  final HapticsService _hapticsService = HapticsService();
  DateTime? _depDate;
  DateTime? _retDate;
  int _passengers = 1;
  TripType _tripType = TripType.oneWay; // Changed default to oneWay for simplicity

  Future<void> _pickDate({required bool isDeparture}) async {
    final now = DateTime.now();
    final initial = isDeparture ? _depDate ?? now : _retDate ?? now.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        if (isDeparture) {
          _depDate = picked;
          if (_tripType == TripType.roundTrip && (_retDate == null || _retDate!.isBefore(picked))) {
            _retDate = picked.add(const Duration(days: 1));
          }
        } else {
          _retDate = picked;
        }
      });
    }
  }

  void _search() async {
    // Validate that origin and destination are not empty
    if (_origCtrl.text.trim().isEmpty || _destCtrl.text.trim().isEmpty) {
      // Show validation error
      if (mounted) {
        _hapticsService.error();
        
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Validation Error'),
              content: const Text('Please enter both origin and destination airports.'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      }
      return;
    }
    
    // If departure date is not selected, use today's date
    final departureDate = _depDate ?? DateTime.now();
    
    final flightBloc = context.read<FlightBloc>();
    
    // Trigger haptic feedback when search begins
    _hapticsService.selection();
    
    try {
      // Perform search with form data
      flightBloc.add(SearchFlights(
        origin: _origCtrl.text.trim(),
        destination: _destCtrl.text.trim(),
        departureDate: departureDate,
      ));
      
      // Navigate to home screen immediately to show loading state
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
      
      // Trigger success haptic feedback
      _hapticsService.success();
    } catch (e) {
      if (mounted) {
        // Trigger error haptic feedback
        _hapticsService.error();
        
        // Show error dialog
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Search Error'),
              content: Text('Failed to search flights: $e'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Search Flights', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('Find the best flights for your journey', style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Radio<TripType>(
                value: TripType.roundTrip,
                groupValue: _tripType,
                onChanged: (v) => setState(() => _tripType = v!),
              ),
              const Text('Round Trip'),
              const SizedBox(width: 16),
              Radio<TripType>(
                value: TripType.oneWay,
                groupValue: _tripType,
                onChanged: (v) => setState(() => _tripType = v!),
              ),
              const Text('One Way'),
            ],
          ),
          const SizedBox(height: 20),
          AirportAutocompleteField(
            controller: _origCtrl,
            labelText: 'From',
            onSelected: (value) {
              // Optional: Handle selection
            },
          ),
          const SizedBox(height: 20),
          AirportAutocompleteField(
            controller: _destCtrl,
            labelText: 'To',
            onSelected: (value) {
              // Optional: Handle selection
            },
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _pickDate(isDeparture: true),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Departure Date',
                    ),
                    child: Text(_depDate == null ? 'Select date' : DateFormat.yMMMd().format(_depDate!)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (_tripType == TripType.roundTrip)
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(isDeparture: false),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Return Date',
                      ),
                      child: Text(_retDate == null ? 'Select date' : DateFormat.yMMMd().format(_retDate!)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<int>(
            value: _passengers,
            decoration: const InputDecoration(labelText: 'Passengers'),
            items: List.generate(6, (i) => i + 1)
                .map((n) => DropdownMenuItem(value: n, child: Text('$n Passenger${n > 1 ? 's' : ''}')))
                .toList(),
            onChanged: (v) => setState(() => _passengers = v!),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _search,
              icon: const Icon(Icons.search),
              label: const Text('Search Flights'),
            ),
          ),
        ],
      ),
    );
  }
}