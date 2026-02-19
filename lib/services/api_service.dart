import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/booking_model.dart';
import '../models/tariff_model.dart';
import '../models/driver_model.dart';

class ApiService {
  final String baseUrl = 'https://kanitaxi.com/api';

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', data['token']);
        await prefs.setString('user', jsonEncode(data['user']));
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['errors']?[0]?['message'] ?? 'Login failed',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr != null) {
      return jsonDecode(userStr);
    }
    return null;
  }

  Future<List<Booking>> getBookings() async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$baseUrl/bookings?depth=1&limit=50&sort=-createdAt'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List docs = data['docs'] ?? [];
        return docs.map((doc) => Booking.fromJson(doc)).toList();
      } else {
        throw Exception('Failed to load bookings');
      }
    } catch (e) {
      print('Error fetching bookings: $e');
      return [];
    }
  }

  Future<Booking?> getBooking(String id) async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$baseUrl/bookings/$id?depth=1'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Booking.fromJson(data);
      } else {
        throw Exception('Failed to load booking');
      }
    } catch (e) {
      print('Error fetching booking: $e');
      return null;
    }
  }

  Future<bool> updateBookingStatus(String id, String status) async {
    try {
      final token = await getToken();
      final response = await http.patch(
        Uri.parse('$baseUrl/bookings/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
        body: jsonEncode({'status': status}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error updating booking: $e');
      return false;
    }
  }

  Future<List<Tariff>> getTariffs() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/tariffs'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List docs = data['docs'] ?? [];
        return docs.map((doc) => Tariff.fromJson(doc)).toList();
      } else {
        throw Exception('Failed to load tariffs');
      }
    } catch (e) {
      print('Error fetching tariffs: $e');
      return [];
    }
  }

  Future<bool> updateTariff(String id, Map<String, dynamic> data) async {
    try {
      final token = await getToken();
      final response = await http.patch(
        Uri.parse('$baseUrl/tariffs/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
        body: jsonEncode(data),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error updating tariff: $e');
      return false;
    }
  }

  Future<List<Vehicle>> getVehicles() async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$baseUrl/vehicles?limit=100'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List docs = data['docs'] ?? [];
        return docs.map((doc) => Vehicle.fromJson(doc)).toList();
      } else {
        throw Exception('Failed to load vehicles');
      }
    } catch (e) {
      print('Error fetching vehicles: $e');
      return [];
    }
  }

  Future<bool> createTariff(Map<String, dynamic> data) async {
    try {
      final token = await getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/tariffs'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
        body: jsonEncode(data),
      );

      return response.statusCode == 201;
    } catch (e) {
      print('Error creating tariff: $e');
      return false;
    }
  }

  Future<bool> updateVehicle(String id, Map<String, dynamic> data) async {
    try {
      final token = await getToken();
      final response = await http.patch(
        Uri.parse('$baseUrl/vehicles/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
        body: jsonEncode(data),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error updating vehicle: $e');
      return false;
    }
  }

  Future<bool> createVehicle(Map<String, dynamic> data) async {
    try {
      final token = await getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/vehicles'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
        body: jsonEncode(data),
      );

      return response.statusCode == 201;
    } catch (e) {
      print('Error creating vehicle: $e');
      return false;
    }
  }

  Future<List<Driver>> getDrivers() async {
    try {
      final token = await getToken();
      final response = await http.get(
        Uri.parse('$baseUrl/drivers?limit=100&depth=1'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List docs = data['docs'] ?? [];
        return docs.map((doc) => Driver.fromJson(doc)).toList();
      } else {
        throw Exception('Failed to load drivers');
      }
    } catch (e) {
      print('Error fetching drivers: $e');
      return [];
    }
  }

  Future<bool> assignDriver(String bookingId, String driverId) async {
    try {
      final token = await getToken();
      final response = await http.patch(
        Uri.parse('$baseUrl/bookings/$bookingId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
        body: jsonEncode({'driver': driverId}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error assigning driver: $e');
      return false;
    }
  }

  Future<bool> updateDriverStatus(String driverId, String status) async {
    try {
      final token = await getToken();
      final response = await http.patch(
        Uri.parse('$baseUrl/drivers/$driverId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
        body: jsonEncode({'status': status}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error updating driver status: $e');
      return false;
    }
  }

  Future<bool> updateFcmToken(String userId, String fcmToken) async {
    try {
      final token = await getToken();
      final response = await http.patch(
        Uri.parse('$baseUrl/users/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'JWT $token',
        },
        body: jsonEncode({'fcmToken': fcmToken}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error updating FCM token: $e');
      return false;
    }
  }
}
