import 'dart:convert';
import 'dart:io' show Platform;
import 'package:http/http.dart' as http;
import '../models/flight.dart';
import '../models/airline.dart';
import '../models/extra_service.dart';
import '../models/booking.dart';
import '../models/user.dart';
import 'haptics_service.dart';

class ApiService {
  static final String baseUrl = _resolveBaseUrl();
  
  final HapticsService _hapticsService = HapticsService();

  static String _resolveBaseUrl() {
    const envOverride = String.fromEnvironment('API_BASE_URL');
    if (envOverride.isNotEmpty) {
      return envOverride;
    }

    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    }

    // iOS simulator and desktop platforms can talk to localhost directly.
    return 'http://127.0.0.1:8000';
  }

  Future<List<Flight>> fetchFlights() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/flights'));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> flightsJson = data['flights'] ?? [];
        return flightsJson.map((json) => Flight.fromJson(json)).toList();
      } else {
        _hapticsService.error();
        throw Exception('Failed to load flights: ${response.statusCode}');
      }
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to fetch flights: $e');
    }
  }

  Future<List<Airline>> fetchAirlines() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/airlines'));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> airlinesJson = data['airlines'] ?? [];
        return airlinesJson.map((json) => Airline.fromJson(json)).toList();
      } else {
        _hapticsService.error();
        throw Exception('Failed to load airlines: ${response.statusCode}');
      }
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to fetch airlines: $e');
    }
  }

  Future<List<Flight>> searchFlights({
    String? origin,
    String? destination,
    DateTime? departureDate,
    double? maxPrice,
    int? maxStops,
    List<String>? airlineCodes,
  }) async {
    try {
      // Build query parameters
      final Map<String, String> queryParams = {};
      if (origin != null) queryParams['origin'] = origin;
      if (destination != null) queryParams['destination'] = destination;
      if (departureDate != null) {
        queryParams['date'] = departureDate.toIso8601String().split('T').first;
      }
      
      final Uri uri = Uri.parse('$baseUrl/flights/search').replace(queryParameters: queryParams);
      final response = await http.get(uri);
      
      // Handle redirect
      if (response.statusCode == 307) {
        final location = response.headers['location'];
        if (location != null) {
          print('Following redirect to: $location');
          final redirectResponse = await http.get(Uri.parse(location));
          
          if (redirectResponse.statusCode == 200) {
            if (redirectResponse.body.isEmpty) {
              return [];
            }
            
            try {
              final Map<String, dynamic> data = json.decode(redirectResponse.body);
              final List<dynamic> flightsJson = data['flights'] ?? [];
              return flightsJson.map((json) => Flight.fromJson(json)).toList();
            } catch (e) {
              _hapticsService.error();
              throw Exception('Failed to parse flight data: ${e.toString()}');
            }
          } else {
            _hapticsService.error();
            throw Exception('Failed to search flights: ${redirectResponse.statusCode}');
          }
        } else {
          _hapticsService.error();
          throw Exception('Redirect received but no location header provided');
        }
      }
      
      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return [];
        }
        
        try {
          final Map<String, dynamic> data = json.decode(response.body);
          final List<dynamic> flightsJson = data['flights'] ?? [];
          return flightsJson.map((json) => Flight.fromJson(json)).toList();
        } catch (e) {
          _hapticsService.error();
          throw Exception('Failed to parse flight data: ${e.toString()}');
        }
      } else {
        _hapticsService.error();
        throw Exception('Failed to search flights: ${response.statusCode}');
      }
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to search flights: ${e.toString()}');
    }
  }

  Future<List<ExtraService>> fetchServices() async {
    try {
      // For now, we'll return a static list of services since the backend doesn't have this endpoint yet
      // In a real implementation, this would fetch from the backend
      return [
        ExtraService(
          id: '1',
          name: 'Extra Baggage',
          description: '20kg additional baggage allowance',
          price: 50.0,
          minQuantity: 0,
          maxQuantity: 3,
          isMandatory: false,
        ),
        ExtraService(
          id: '2',
          name: 'Priority Boarding',
          description: 'Board the plane first',
          price: 25.0,
          minQuantity: 0,
          maxQuantity: 1,
          isMandatory: false,
        ),
        ExtraService(
          id: '3',
          name: 'In-flight Meal',
          description: 'Special meal selection',
          price: 15.0,
          minQuantity: 0,
          maxQuantity: 1,
          isMandatory: false,
        ),
      ];
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to fetch services: $e');
    }
  }
  
  // Add method to create a booking
  Future<Booking> createBooking({
    required String flightId,
    required String firstName,
    required String lastName,
    required String passport,
    required String email,
    required Map<String, int> extras,
    required double totalCost,
  }) async {
    try {
      print('Creating booking with flight ID: $flightId');
      final response = await http.post(
        Uri.parse('$baseUrl/bookings/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'flight_id': flightId,
          'passenger': {
            'first_name': firstName,
            'last_name': lastName,
            'passport': passport,
            'email': email,
          },
          'extras': extras,
          'total_price': totalCost,
          'currency': 'USD',
        }),
      );
      
      print('Booking response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      // Handle redirect
      if (response.statusCode == 307) {
        final location = response.headers['location'];
        if (location != null) {
          print('Following redirect to: $location');
          // Make a new request to the redirected URL
          final redirectResponse = await http.post(
            Uri.parse(location),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'flight_id': flightId,
              'passenger': {
                'first_name': firstName,
                'last_name': lastName,
                'passport': passport,
                'email': email,
              },
              'extras': extras,
              'total_price': totalCost,
              'currency': 'USD',
            }),
          );
          
          print('Redirect response status: ${redirectResponse.statusCode}');
          print('Redirect response body: ${redirectResponse.body}');
          
          if (redirectResponse.statusCode == 200 || redirectResponse.statusCode == 201) {
            if (redirectResponse.body.isEmpty) {
              throw Exception('Empty response from server');
            }
            final Map<String, dynamic> responseData = json.decode(redirectResponse.body);
            _hapticsService.success();
            
            // Add default values for new required fields
            final bookingData = responseData as Map<String, dynamic>;
            bookingData['pnr'] = bookingData['pnr'] ?? 'ABC123';
            bookingData['status'] = bookingData['status'] ?? 'confirmed';
            
            return Booking.fromJson(bookingData);
          } else {
            if (redirectResponse.body.isNotEmpty) {
              final errorData = json.decode(redirectResponse.body);
              _hapticsService.error();
              throw Exception('Failed to create booking: ${errorData['detail'] ?? redirectResponse.statusCode}');
            } else {
              _hapticsService.error();
              throw Exception('Failed to create booking: ${redirectResponse.statusCode}');
            }
          }
        } else {
          _hapticsService.error();
          throw Exception('Redirect received but no location header provided');
        }
      }
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.body.isEmpty) {
          throw Exception('Empty response from server');
        }
        final Map<String, dynamic> responseData = json.decode(response.body);
        _hapticsService.success();
        
        // Add default values for new required fields
        final bookingData = responseData as Map<String, dynamic>;
        bookingData['pnr'] = bookingData['pnr'] ?? 'ABC123';
        bookingData['status'] = bookingData['status'] ?? 'confirmed';
        
        return Booking.fromJson(bookingData);
      } else {
        if (response.body.isNotEmpty) {
          final errorData = json.decode(response.body);
          _hapticsService.error();
          throw Exception('Failed to create booking: ${errorData['detail'] ?? response.statusCode}');
        } else {
          _hapticsService.error();
          throw Exception('Failed to create booking: ${response.statusCode}');
        }
      }
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to create booking: $e');
    }
  }
  
  // Fetch all bookings for a specific user by email
  Future<List<Booking>> fetchUserBookings(String email) async {
    try {
      print('Fetching bookings for email: $email');
      final response = await http.get(
        Uri.parse('$baseUrl/bookings/').replace(
          queryParameters: {'email': email},
        ),
      );
      
      print('Bookings response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return [];
        }
        final Map<String, dynamic> responseBody = json.decode(response.body);
        final List<dynamic> bookingsList = responseBody['bookings'] ?? [];
        
        // Add default values for new required fields
        final List<Booking> bookings = [];
        for (final bookingJson in bookingsList) {
          final bookingData = bookingJson as Map<String, dynamic>;
          bookingData['pnr'] = bookingData['pnr'] ?? 'ABC123';
          bookingData['status'] = bookingData['status'] ?? 'confirmed';
          bookings.add(Booking.fromJson(bookingData));
        }
        
        return bookings;
      } else {
        _hapticsService.error();
        throw Exception('Failed to load bookings: ${response.statusCode}');
      }
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to fetch bookings: $e');
    }
  }
  
  // Add method to fetch airports
  Future<List<dynamic>> fetchAirports() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/airports'));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return data['airports'] ?? [];
      } else {
        _hapticsService.error();
        throw Exception('Failed to load airports: ${response.statusCode}');
      }
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to fetch airports: $e');
      }
  }
  
  // Add method to search for airports by query
  Future<List<dynamic>> searchAirports(String query) async {
    try {
      // For now, we'll fetch all airports and filter client-side
      // In a real implementation, this would be a proper search endpoint
      final airports = await fetchAirports();
      if (query.isEmpty) return airports;
      
      // Filter airports based on query (case insensitive)
      return airports.where((airport) {
        final iata = (airport['iata'] as String?)?.toLowerCase() ?? '';
        final name = (airport['name'] as String?)?.toLowerCase() ?? '';
        final city = (airport['city'] as String?)?.toLowerCase() ?? '';
        final country = (airport['country'] as String?)?.toLowerCase() ?? '';
        
        final lowerQuery = query.toLowerCase();
        return iata.contains(lowerQuery) || 
               name.contains(lowerQuery) || 
               city.contains(lowerQuery) || 
               country.contains(lowerQuery);
      }).toList();
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to search airports: $e');
    }
  }
  
  Future<AuthResponse> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'username': email,
          'password': password,
        },
      );
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        _hapticsService.success();
        return AuthResponse.fromJson(data);
      } else {
        _hapticsService.error();
        final errorData = json.decode(response.body);
        throw Exception(errorData['detail'] ?? 'Login failed');
      }
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to login: $e');
    }
  }
  
  Future<AuthResponse> signup(String email, String password, String? fullName) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/signup'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
          'full_name': fullName,
        }),
      );
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        _hapticsService.success();
        return AuthResponse.fromJson(data);
      } else {
        _hapticsService.error();
        final errorData = json.decode(response.body);
        throw Exception(errorData['detail'] ?? 'Signup failed');
      }
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to signup: $e');
    }
  }
  
  // Add method to get user profile
  Future<User> getUserProfile(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/auth/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        _hapticsService.success();
        return User.fromJson(data);
      } else {
        _hapticsService.error();
        final errorData = json.decode(response.body);
        throw Exception(errorData['detail'] ?? 'Failed to fetch profile');
      }
    } catch (e) {
      _hapticsService.error();
      throw Exception('Failed to fetch profile: $e');
    }
  }
}