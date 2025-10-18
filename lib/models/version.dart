class Version {
  final int id;
  final String type;
  final int currentVersion;

  Version({
    required this.id,
    required this.type,
    required this.currentVersion,
  });

  factory Version.fromJson(Map<String, dynamic> json) {
    return Version(
      id: json['id'] ?? 0, // Defaulting to 0 if 'id' is null
      type: json['type'] ?? 0,
      currentVersion: json['current_version'] ??
          '', // Defaulting to empty string if 'to' is null
    );
  }
  factory Version.fromJsonL(Map<String, dynamic> json) {
    return Version(
      id: json['id'] ?? 0, // Defaulting to 0 if 'id' is null
      type: json['type'] ?? 0,
      currentVersion: json['current_version'] ??
          '', // Defaulting to empty string if 'to' is null
    );
  }
  // Convert the Bus object to a Map for inserting into the database
  Map<String, dynamic> toJson() {
    return {'id': id, 'type': type, 'current_version': currentVersion};
  }

  // Factory method to create Bus from a Map<String, dynamic> (for SQLite)
  factory Version.fromMap(Map<String, dynamic> map) {
    return Version(
        id: map['id'],
        type: map['type'] ?? '',
        currentVersion: map['current_version'] ?? '');
  }
}
