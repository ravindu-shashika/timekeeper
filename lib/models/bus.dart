import 'package:TimeKeeperLK/models/bustime.dart';

class Bus {
  final int id;
  final int routeId;
  final String routeNum;
  final String transportType;
  final String vehicleNumber;
  final String transportSinhala;
  final String transportName;
  final String transportNameSinhala;
  final String mobile;
  final int status;
  final List<BusTime> times;
  // Optional seat/book fields
  final int seatTypeId; // 1,2,3// often duplicates seats
  final int hasBookingFacility; // 0/1

  Bus(
      {required this.id,
      required this.routeId,
      required this.routeNum,
      required this.transportType,
      required this.vehicleNumber,
      required this.transportSinhala,
      required this.transportName,
      required this.transportNameSinhala,
      required this.mobile,
      required this.status,
      required this.seatTypeId,
      required this.hasBookingFacility,
      required this.times});

   factory Bus.fromJson(Map<String, dynamic> json) {
    var timesFromJson = json['times'] as List? ?? [];
    List<BusTime> times = timesFromJson.map((time) => BusTime.fromJson(time)).toList();

    return Bus(
      id: json['id'] ?? 0,
      transportType: json['bus_type'] ?? '',
      routeId: json['route_id'] ?? 0,
      routeNum: json['route_num'] ?? '',
      transportSinhala: json['bus_type_si'] ?? '',
      transportName: json['name'] ?? '',
      transportNameSinhala: json['name_si'] ?? '',
      vehicleNumber: json['bus_number'] ?? '',
      mobile: json['mobile'] ?? '',
      status: (json['is_active'] == true || json['is_active'] == 1) ? 1 : 0,
      seatTypeId: json['seat_type_id'] ?? 0,
      hasBookingFacility: (json['has_booking_facility'] == true || json['has_booking_facility'] == 1) ? 1 : 0,
      times: times,
    );
  }


  // Convert the Bus object to a Map for inserting into the database
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'route_id': routeId,
      'route_num': routeNum,
      'transport_type': transportType,
      'vehicle_number': vehicleNumber,
      'transport_type_si': transportSinhala,
      'transport_name': transportName,
      'transport_name_si': transportNameSinhala,
      'mobile': mobile,
      'status': status,
      'seat_type_id': seatTypeId,
      'has_booking_facility': hasBookingFacility,
    };
  }

  // Factory method to create Bus from a Map<String, dynamic> (for SQLite)
  factory Bus.fromMap(Map<String, dynamic> map) {
    var timesFromJson = map['times'] as List?; // Safely casting to List
    List<BusTime> busTimesList = timesFromJson != null
        ? timesFromJson.map((i) => BusTime.fromMap(i)).toList()
        : [];
    return Bus(
      id: map['id'],
      routeId: map['route_id'] ?? 0,
      routeNum: map['route_num'] ?? '',
      transportType: map['bus_type'] ?? '',
      vehicleNumber: map['bus_number'] ?? '',
      transportSinhala: map['bus_type_si'] ?? '',
      transportName: map['name'] ?? '',
      transportNameSinhala: map['name_si'] ?? '',
      mobile: map['mobile'] ?? '',
      status: map['is_active'] ?? 0,
      seatTypeId: map['seat_type_id'] ?? 0,
      hasBookingFacility: map['has_booking_facility'] ?? 0,
      times: busTimesList,
    );
  }
}
