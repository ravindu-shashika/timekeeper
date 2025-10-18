class BusRoute {
  final int id;
  final String fromCity;
  final String toCity;
  final String fromCitySinhala;
  final String toCitySinhala;
  final String route;
  final String routeNum;
  final String routeSinhala;
  final String image;
  final double normalticketPrice;
  final String normaltimeTaken;
  final double semiticketPrice;
  final String semitimeTaken;
  final double acticketPrice;
  final String actimeTaken;
  final double luxuryticketPrice;
  final String luxurytimeTaken;
  final int status;
  // final List<Bus> buses;

  BusRoute(
      {required this.id,
      required this.fromCity,
      required this.toCity,
      required this.fromCitySinhala,
      required this.toCitySinhala,
      required this.route,
      required this.routeNum,
      required this.routeSinhala,
      required this.normaltimeTaken,
      required this.normalticketPrice,
      required this.semitimeTaken,
      required this.semiticketPrice,
      required this.actimeTaken,
      required this.acticketPrice,
      required this.luxurytimeTaken,
      required this.luxuryticketPrice,
      required this.image,
      required this.status});

  factory BusRoute.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is int) return value.toDouble();
      if (value is double) return value;
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    return BusRoute(
      id: json['id'] ?? 0,
      fromCity: json['from_en'] ?? '',
      toCity: json['to_en'] ?? '',
      fromCitySinhala: json['from_si'] ?? '',
      toCitySinhala: json['to_si'] ?? '',
      route: json['route'] ?? '',
      routeNum: json['route_num'] ?? '',
      routeSinhala: json['route_si'] ?? '',
      image: json['image'] ?? '',
      normalticketPrice: parseDouble(json['normal_ticket_price']),
      normaltimeTaken: json['normal_time_taken']?.toString() ?? '',
      semiticketPrice: parseDouble(json['semi_ticket_price']),
      semitimeTaken: json['semi_time_taken']?.toString() ?? '',
      acticketPrice: parseDouble(json['ac_ticket_price']),
      actimeTaken: json['ac_time_taken']?.toString() ?? '',
      luxuryticketPrice: parseDouble(json['luxury_ticket_price']),
      luxurytimeTaken: json['luxury_time_taken']?.toString() ?? '',
      status: json['status'] ?? 1,
    );
  }

  factory BusRoute.fromJsonL(Map<String, dynamic> json) {
    // var timesFromJson = json['times'] as List?; // Safely casting to List
    // List<Bus> busTimesList = timesFromJson != null
    //     ? timesFromJson.map((i) => Bus.fromJson(i)).toList()
    //     : [];

    return BusRoute(
      id: json['id'] ?? 0, // Defaulting to 0 if 'id' is null
      fromCity:
          json['from_en'] ?? '', // Defaulting to empty string if 'from' is null
      toCity: json['to_en'] ?? '', // Defaulting to empty string if 'to' is null
      fromCitySinhala: json['from_si'] ?? '', // Default to empty string if null
      toCitySinhala: json['to_si'] ?? '', // Default to empty string if null
      route:
          json['route'] ?? '', // Defaulting to empty string if 'route' is null
      routeSinhala:
          json['route_si'] ?? '', // Defaulting to empty string if null
      routeNum: json['route_num'] ??
          '', // Defaulting to empty string if 'route_num' is null
      normaltimeTaken: json['normal_time_taken'] ?? '',
      normalticketPrice:
          (json['normal_ticket_price'] as num?)?.toDouble() ?? 0.0,
      semitimeTaken: json['semi_time_taken'] ?? '',
      semiticketPrice: (json['semi_ticket_price'] as num?)?.toDouble() ?? 0.0,
      actimeTaken: json['ac_time_taken'] ?? '',
      acticketPrice: (json['ac_ticket_price'] as num?)?.toDouble() ?? 0.0,
      luxurytimeTaken: json['luxury_time_taken'] ?? '',
      luxuryticketPrice:
          (json['luxury_ticket_price'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 0, // Defaulting to 0 if 'status' is null
      image: json['image'] ?? '',
      // buses: busTimesList,
    );
  }
  // Convert the Bus object to a Map for inserting into the database
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'from_en': fromCity,
      'to_en': toCity,
      'from_si': fromCitySinhala,
      'to_si': toCitySinhala,
      'route': route,
      'route_num': routeNum,
      'route_si': routeSinhala,
      'normal_time_taken': normaltimeTaken,
      'normal_ticket_price': normalticketPrice,
      'semi_time_taken': semitimeTaken,
      'semi_ticket_price': semiticketPrice,
      'ac_time_taken': actimeTaken,
      'ac_ticket_price': acticketPrice,
      'luxury_time_taken': luxurytimeTaken,
      'luxury_ticket_price': luxuryticketPrice,
      'image': image,
      'status': status,
    };
  }

  // Factory method to create Bus from a Map<String, dynamic> (for SQLite)
  factory BusRoute.fromMap(Map<String, dynamic> map) {
    // var timesFromJson = map['times'] as List?; // Safely casting to List
    // List<Bus> busTimesList = timesFromJson != null
    //     ? timesFromJson.map((i) => Bus.fromMap(i)).toList()
    //     : [];
    return BusRoute(
      id: map['id'],
      fromCity: map['from_en'] ?? '',
      toCity: map['to_en'] ?? '',
      fromCitySinhala: map['from_si'] ?? '',
      toCitySinhala: map['to_si'] ?? '',
      route: map['route'] ?? '',
      routeNum: map['route_num'] ?? '',
      routeSinhala: map['route_si'] ?? '',
      normaltimeTaken: map['normal_time_taken'] ?? '',
      normalticketPrice:
          (map['normal_ticket_price'] as num?)?.toDouble() ?? 0.0,
      semitimeTaken: map['semi_time_taken'] ?? '',
      semiticketPrice: (map['semi_ticket_price'] as num?)?.toDouble() ?? 0.0,
      actimeTaken: map['ac_time_taken'] ?? '',
      acticketPrice: (map['ac_ticket_price'] as num?)?.toDouble() ?? 0.0,
      luxurytimeTaken: map['luxury_time_taken'] ?? '',
      luxuryticketPrice:
          (map['luxury_ticket_price'] as num?)?.toDouble() ?? 0.0,
      image: map['image'] ?? '',
      status: map['status'] ?? 0,
      // buses: busTimesList,
    );
  }
}
