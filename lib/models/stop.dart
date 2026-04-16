class Stop {
  final int id;
  final String name;
  final String? nameSi;
  final String? nameTa;
  final String? city;
  final double? latitude;
  final double? longitude;

  Stop({
    required this.id,
    required this.name,
    this.nameSi,
    this.nameTa,
    this.city,
    this.latitude,
    this.longitude,
  });

  factory Stop.fromJson(Map<String, dynamic> json) {
    return Stop(
      id: json['id'] ?? 0,
      name: json['stop_name'] ?? json['name'] ?? '',
      nameSi: json['stop_name_si'] ?? json['name_si'],
      nameTa: json['stop_name_ta'] ?? json['name_ta'],
      city: json['city'],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'name_si': nameSi,
      'name_ta': nameTa,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
