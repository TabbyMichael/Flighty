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
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header section with improved styling
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkMode ? theme.colorScheme.primary.withValues(alpha: 0.1) : theme.colorScheme.primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Search Flights', 
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Find the best flights for your journey', 
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isDarkMode ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.flight_takeoff,
                  color: theme.colorScheme.primary,
                  size: 32,
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Trip type selection with improved styling
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildTripTypeOption(
                    context,
                    TripType.roundTrip,
                    Icons.sync_alt,
                    'Round Trip',
                  ),
                  Container(
                    height: 40,
                    width: 1,
                    color: isDarkMode ? Colors.grey[600] : Colors.grey[300],
                  ),
                  _buildTripTypeOption(
                    context,
                    TripType.oneWay,
                    Icons.arrow_forward,
                    'One Way',
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Origin and Destination fields
          _buildSectionTitle(context, 'Route'),
          const SizedBox(height: 12),
          AirportAutocompleteField(
            controller: _origCtrl,
            labelText: 'From',
            onSelected: (value) {
              // Optional: Handle selection
            },
          ),
          const SizedBox(height: 16),
          AirportAutocompleteField(
            controller: _destCtrl,
            labelText: 'To',
            onSelected: (value) {
              // Optional: Handle selection
            },
          ),
          
          const SizedBox(height: 24),
          
          // Date selection
          _buildSectionTitle(context, 'Dates'),
          const SizedBox(height: 12),
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(isDeparture: true),
                          child: _buildDateSelector(
                            context,
                            'Departure',
                            _depDate,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (_tripType == TripType.roundTrip)
                        Expanded(
                          child: InkWell(
                            onTap: () => _pickDate(isDeparture: false),
                            child: _buildDateSelector(
                              context,
                              'Return',
                              _retDate,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Passengers selection
          _buildSectionTitle(context, 'Passengers'),
          const SizedBox(height: 12),
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: DropdownButtonFormField<int>(
                value: _passengers,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                items: List.generate(6, (i) => i + 1)
                    .map((n) => DropdownMenuItem(
                      value: n, 
                      child: Text('$n Passenger${n > 1 ? 's' : ''}')
                    ))
                    .toList(),
                onChanged: (v) => setState(() => _passengers = v!),
              ),
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Search button with enhanced styling
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _search,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 2,
              ),
              icon: const Icon(Icons.search),
              label: const Text(
                'Search Flights',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  // Helper method to build trip type options
  Widget _buildTripTypeOption(BuildContext context, TripType type, IconData icon, String label) {
    final isSelected = _tripType == type;
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tripType = type),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected 
                ? theme.colorScheme.primary.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? theme.colorScheme.primary : (isDarkMode ? Colors.white70 : Colors.black54),
                size: 24,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? theme.colorScheme.primary : (isDarkMode ? Colors.white70 : Colors.black54),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  // Helper method to build section titles
  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
      ),
    );
  }
  
  // Helper method to build date selectors
  Widget _buildDateSelector(BuildContext context, String label, DateTime? date) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: isDarkMode ? Colors.white70 : Colors.black54,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(
              color: isDarkMode ? Colors.grey[600]! : Colors.grey[300]!,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                date == null ? 'Select date' : DateFormat.yMMMd().format(date),
                style: theme.textTheme.bodyLarge,
              ),
              Icon(
                Icons.calendar_today,
                size: 18,
                color: isDarkMode ? Colors.white70 : Colors.black54,
              ),
            ],
          ),
        ),
      ],
    );
  }
}