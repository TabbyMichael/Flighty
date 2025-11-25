import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AirportAutocompleteField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final String? Function(String?)? validator;
  final void Function(String)? onSelected;

  const AirportAutocompleteField({
    super.key,
    required this.controller,
    required this.labelText,
    this.validator,
    this.onSelected,
  });

  @override
  State<AirportAutocompleteField> createState() => _AirportAutocompleteFieldState();
}

class _AirportAutocompleteFieldState extends State<AirportAutocompleteField> {
  final ApiService _apiService = ApiService();
  List<dynamic> _suggestions = [];
  bool _isLoading = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    _fetchSuggestions(widget.controller.text);
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus && _suggestions.isNotEmpty) {
      setState(() {
        _suggestions = [];
      });
    }
  }

  Future<void> _fetchSuggestions(String query) async {
    if (query.isEmpty) {
      setState(() {
        _suggestions = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Add a small delay to avoid too many API calls
      await Future.delayed(const Duration(milliseconds: 300));
      
      // Check if the query is still the same after the delay
      if (query != widget.controller.text) {
        return;
      }

      final suggestions = await _apiService.searchAirports(query);
      if (mounted) {
        setState(() {
          _suggestions = suggestions.take(5).toList(); // Limit to 5 suggestions
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _suggestions = [];
          _isLoading = false;
        });
      }
    }
  }

  void _selectSuggestion(Map<String, dynamic> airport) {
    final iata = airport['iata'] as String? ?? '';
    widget.controller.text = iata;
    widget.onSelected?.call(iata);
    
    setState(() {
      _suggestions = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          decoration: InputDecoration(
            labelText: widget.labelText,
            hintText: 'e.g., JFK, New York',
            suffixIcon: _isLoading 
                ? const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
        ),
        if (_suggestions.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            top: 60,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 200),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _suggestions.length,
                  itemBuilder: (context, index) {
                    final airport = _suggestions[index];
                    final iata = airport['iata'] as String? ?? '';
                    final name = airport['name'] as String? ?? '';
                    final city = airport['city'] as String? ?? '';
                    final country = airport['country'] as String? ?? '';
                    
                    return ListTile(
                      title: Text(iata, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('$name, $city, $country'),
                      onTap: () => _selectSuggestion(airport),
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}