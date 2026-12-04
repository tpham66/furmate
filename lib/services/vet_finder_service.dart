import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class Veterinarian {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String mapsUrl;
  final String? website;
  final String? phone;
  final List<String> services;
  final bool servicesVerified;
  final String specialtyMatch;

  const Veterinarian({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.mapsUrl,
    this.website,
    this.phone,
    required this.services,
    required this.servicesVerified,
    this.specialtyMatch = 'unverified',
  });

  factory Veterinarian.fromJson(Map<String, dynamic> json) {
    return Veterinarian(
      id: json['id'].toString(),
      name: json['name'] ?? 'Veterinary Clinic',
      address: json['address'] ?? 'Address not listed',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      mapsUrl: json['mapsUrl'] ?? '',
      website: json['website'],
      phone: json['phone'],
      services: List<String>.from(json['services'] ?? []),
      servicesVerified: json['servicesVerified'] ?? false,
      specialtyMatch: json['specialtyMatch'] as String? ?? 'unverified',
    );
  }
}

class VetService {
  static const String baseUrl = 'https://furmate-nutrition-api.furmate.workers.dev';

  Future<List<Veterinarian>> searchVets(String location, {Set<String> services = const <String>{}, int radiusMiles = 10}) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Unable to authenticate.');
    }

    final uri = Uri.parse('$baseUrl/api/vets/search').replace(
      queryParameters: {
        'location': location.trim(),
        'services': services.join(','),
        'radiusMiles': radiusMiles.toString(),
      },
    );

    final response = await http.get(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 25));

    final data = jsonDecode(response.body)
        as Map<String, dynamic>;

    if (response.statusCode != 200) {
      throw Exception(
        data['error'] ?? 'Unable to search veterinarians.',
      );
    }

    final clinics = data['clinics'] as List<dynamic>? ?? [];

    return clinics.map((clinic) {
      return Veterinarian.fromJson(
        clinic as Map<String, dynamic>,
      );
    }).toList();
  }
}
