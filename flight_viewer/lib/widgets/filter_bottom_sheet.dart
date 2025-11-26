import 'package:flutter/material.dart';

class FilterBottomSheet extends StatefulWidget {
  final double currentMaxPrice;
  final int currentMaxStops;
  final Set<String> selectedAirlines;
  final double minPrice;
  final double maxPrice;
  final List<String> allAirlines;
  final void Function({double? maxPrice, int? maxStops, Set<String>? airlines}) onApply;

  const FilterBottomSheet({
    super.key,
    required this.currentMaxPrice,
    required this.currentMaxStops,
    required this.selectedAirlines,
    required this.minPrice,
    required this.maxPrice,
    required this.allAirlines,
    required this.onApply,
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late double _price;
  late int _stops;
  late Set<String> _airlines;
  late TextEditingController _priceController;

  @override
  void initState() {
    super.initState();
    _price = widget.currentMaxPrice;
    _stops = widget.currentMaxStops;
    _airlines = {...widget.selectedAirlines};
    _priceController = TextEditingController(text: _price.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Filter Flights', style: Theme.of(context).textTheme.headlineSmall),
                IconButton(
                  icon: Icon(
                    Icons.close,
                    color: isDarkMode ? Colors.white70 : Colors.black87,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Divider(
              color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300,
              thickness: 1,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPriceFilter(),
                    const SizedBox(height: 24),
                    _buildStopsFilter(),
                    const SizedBox(height: 24),
                    _buildAirlinesFilter(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceFilter() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Price Range', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '\$${widget.minPrice.toStringAsFixed(0)}', 
              style: TextStyle(
                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
            Text(
              '\$${_price.toStringAsFixed(0)}', 
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '\$${widget.maxPrice.toStringAsFixed(0)}', 
              style: TextStyle(
                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: Theme.of(context).colorScheme.primary,
            inactiveTrackColor: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300,
            thumbColor: Theme.of(context).colorScheme.primary,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12.0),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 24.0),
            valueIndicatorColor: Theme.of(context).colorScheme.primary,
            valueIndicatorTextStyle: TextStyle(
              color: isDarkMode ? Colors.white : Colors.black,
            ),
          ),
          child: Slider(
            min: widget.minPrice,
            max: widget.maxPrice,
            divisions: (widget.maxPrice - widget.minPrice).toInt(),
            value: _price,
            label: '\$${_price.toStringAsFixed(0)}',
            onChanged: (value) {
              setState(() {
                _price = value;
                _priceController.text = _price.toStringAsFixed(0);
              });
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Max Price',
                  prefixText: '\$',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade300,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade300,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 2,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  labelStyle: TextStyle(
                    color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                  filled: true,
                  fillColor: isDarkMode ? const Color(0xFF2D2D2D) : Colors.white,
                ),
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
                onChanged: (value) {
                  if (value.isNotEmpty) {
                    final price = double.tryParse(value);
                    if (price != null && price >= widget.minPrice && price <= widget.maxPrice) {
                      setState(() => _price = price);
                    }
                  }
                },
              ),
            ),
            const SizedBox(width: 16),
            OutlinedButton(
              onPressed: () {
                setState(() {
                  _price = widget.maxPrice;
                  _priceController.text = _price.toStringAsFixed(0);
                });
              },
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: BorderSide(
                  color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade300,
                ),
                foregroundColor: isDarkMode ? Colors.white : Colors.black87,
              ),
              child: const Text('Reset'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStopsFilter() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Maximum Stops', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$_stops ${_stops == 1 ? 'Stop' : 'Stops'}', 
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _stops = 3),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
              ),
              child: const Text('Any'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: Theme.of(context).colorScheme.primary,
            inactiveTrackColor: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300,
            thumbColor: Theme.of(context).colorScheme.primary,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12.0),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 24.0),
            valueIndicatorColor: Theme.of(context).colorScheme.primary,
            valueIndicatorTextStyle: TextStyle(
              color: isDarkMode ? Colors.white : Colors.black,
            ),
          ),
          child: Slider(
            min: 0,
            max: 3,
            divisions: 3,
            value: _stops.toDouble(),
            label: '$_stops',
            onChanged: (value) => setState(() => _stops = value.toInt()),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 4,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              return ChoiceChip(
                label: Text(
                  index == 0 ? 'Nonstop' : '$index Stop${index > 1 ? 's' : ''}',
                  style: TextStyle(
                    color: _stops == index 
                        ? (isDarkMode ? Colors.white : Colors.black)
                        : (isDarkMode ? Colors.grey.shade300 : Colors.grey.shade700),
                    fontWeight: _stops == index ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                selected: _stops == index,
                selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                backgroundColor: isDarkMode ? const Color(0xFF2D2D2D) : Colors.grey.shade100,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: _stops == index 
                        ? Theme.of(context).colorScheme.primary 
                        : (isDarkMode ? Colors.grey.shade600 : Colors.grey.shade300),
                  ),
                ),
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _stops = index);
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAirlinesFilter() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Airlines', style: Theme.of(context).textTheme.titleMedium),
            if (_airlines.isNotEmpty)
              Text(
                '${_airlines.length} selected', 
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (widget.allAirlines.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF2D2D2D) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'No airlines available',
              style: TextStyle(
                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 150,
                  child: GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 2.5,
                    ),
                    itemCount: widget.allAirlines.length,
                    itemBuilder: (context, index) {
                      final airline = widget.allAirlines[index];
                      final selected = _airlines.contains(airline);
                      return FilterChip(
                        label: Text(
                          airline,
                          style: TextStyle(
                            fontSize: 12,
                            color: selected 
                                ? Theme.of(context).colorScheme.primary
                                : (isDarkMode ? Colors.white : Colors.black),
                            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        selected: selected,
                        selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                        backgroundColor: isDarkMode ? const Color(0xFF2D2D2D) : Colors.grey.shade100,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: selected 
                                ? Theme.of(context).colorScheme.primary 
                                : (isDarkMode ? Colors.grey.shade600 : Colors.grey.shade300),
                          ),
                        ),
                        onSelected: (_) {
                          setState(() {
                            if (selected) {
                              _airlines.remove(airline);
                            } else {
                              _airlines.add(airline);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
                Divider(
                  height: 1,
                  color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300,
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => setState(() => _airlines.clear()),
                        style: TextButton.styleFrom(
                          foregroundColor: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                        ),
                        child: const Text('Clear All'),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => setState(() => _airlines = {...widget.allAirlines.toSet()}),
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.primary,
                        ),
                        child: const Text('Select All'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildActionButtons() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton(
          onPressed: () {
            // Reset all filters
            setState(() {
              _price = widget.maxPrice;
              _stops = 3;
              _airlines.clear();
              _priceController.text = _price.toStringAsFixed(0);
            });
          },
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            side: BorderSide(
              color: isDarkMode ? Colors.grey.shade600 : Colors.grey.shade300,
            ),
            foregroundColor: isDarkMode ? Colors.white : Colors.black87,
          ),
          child: const Text('Reset All'),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: () {
            widget.onApply(maxPrice: _price, maxStops: _stops, airlines: _airlines);
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: isDarkMode ? Colors.black : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: const Text('Apply Filters'),
        ),
      ],
    );
  }
}