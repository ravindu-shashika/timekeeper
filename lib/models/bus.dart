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
  final int seats;
  final List<BusTime> times;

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
      this.seats = 0,
      required this.times});

   factory Bus.fromJson(Map<String, dynamic> json) {
    var timesFromJson = json['times'] as List? ?? [];
    List<BusTime> times = timesFromJson.map((time) => BusTime.fromJson(time)).toList();

    return Bus(
      id: json['id'] ?? 0,
      transportType: json['transport_type'] ?? '',
      routeId: json['route_id'] ?? 0,
      routeNum: json['route_num'] ?? '',
      transportSinhala: json['transport_type_si'] ?? '',
      transportName: json['transport_name'] ?? '',
      transportNameSinhala: json['transport_name_si'] ?? '',
      vehicleNumber: json['vehicle_number'] ?? '',
      mobile: json['mobile'] ?? '',
      status: json['status'] ?? 0,
      seats: json['seats'] ?? 0,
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
      'seats': seats,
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
      routeId: map['route_id'] ?? '',
      routeNum: map['route_num'] ?? '',
      transportType: map['transport_type'] ?? '',
      vehicleNumber: map['vehicle_number'] ?? '',
      transportSinhala: map['transport_type_si'] ?? '',
      transportName: map['transport_name'] ?? '',
      transportNameSinhala: map['transport_name_si'] ?? '',
      mobile: map['mobile'] ?? '',
      status: map['status'] ?? '',
      seats: map['seats'] ?? 0,
      times: busTimesList,
    );
  }
}
