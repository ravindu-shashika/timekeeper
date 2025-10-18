class BusTime {
  final int id;
  final int busId;
  final String departureAt;
  final String departureAtSinhala;
  final String reachAt;
  final String reachAtSinhala;
  final int status;

  BusTime({
    required this.id,
    required this.busId,
    required this.departureAt,
    required this.departureAtSinhala,
    required this.reachAt,
    required this.reachAtSinhala,
    required this.status,
  });

  factory BusTime.fromJson(Map<String, dynamic> json) {
    return BusTime(
      id: json['id'] ?? 0,
      busId: json['bus_id'] ?? 0,
      departureAt: json['departure_at'] ?? '',
      departureAtSinhala: json['departure_at_si'] ?? '',
      reachAt: json['reach_at'] ?? '',
      reachAtSinhala: json['reach_at_si'] ?? '',
      status: json['status'] ?? 0,
    );
  }

  // Convert the TransportTime object to a Map for inserting into the database
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bus_id': busId,
      'departure_at': departureAt,
      'departure_at_si': departureAtSinhala,
      'reach_at': reachAt,
      'reach_at_si': reachAtSinhala,
      'status': status,
    };
  }

  // Factory method to create TransportTime from a Map<String, dynamic> (for SQLite)
  factory BusTime.fromMap(Map<String, dynamic> map) {
    return BusTime(
      id: map['id'],
      busId: map['bus_id'] ?? 0,
      departureAt: map['departure_at'] ?? '',
      departureAtSinhala: map['departure_at_si'] ?? '',
      reachAt: map['reach_at'] ?? '',
      reachAtSinhala: map['reach_at_si'] ?? '',
      status: map['status'] ?? 0,
    );
  }
}
