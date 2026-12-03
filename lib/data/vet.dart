class VetClinic {
  final String id;
  final String name;
  final String address;
  final String? mapsUrl;
  final String? website;
  final String? phone;

  const VetClinic({
    required this.id,
    required this.name,
    required this.address,
    this.mapsUrl,
    this.website,
    this.phone,
  });

  factory VetClinic.fromJson(Map<String, dynamic> json) {
    return VetClinic(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Veterinary Clinic',
      address: json['address'] as String? ?? '',
      mapsUrl: json['mapsUrl'] as String?,
      website: json['website'] as String?,
      phone: json['phone'] as String?,
    );
  }
}
