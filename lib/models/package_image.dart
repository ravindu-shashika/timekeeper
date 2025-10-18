class PackageImage {
  final int id;
  final int packageId;
  final String image;

  const PackageImage({
    required this.id,
    required this.packageId,
    required this.image,
  });

  factory PackageImage.fromJson(Map<String, dynamic> json) {
    // String getImageUrl() {
    //   return 'http://192.168.8.145:8080/frontend/places/small/$image';
    // }

    return PackageImage(
        id: json['id'],
        packageId: json['package_id'] ?? 0,
        image: json['image'] ?? ''
        // Add other fields as needed
        );
  }

  factory PackageImage.fromJsonl(Map<String, dynamic> json) {
    // String getImageUrl() {
    //   return 'http://192.168.8.145:8080/frontend/places/small/$image';
    // }

    return PackageImage(
        id: json['id'],
        packageId: json['package_id'] ?? 0,
        image: json['image'] ?? '');
  }

  // Convert Recommendplace object to Map<String, dynamic> (for SQLite)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'package_id': packageId,
      'image': image // Convert list to JSON string for SQLite
    };
  }

  // Factory method to create a Recommendplace from a Map<String, dynamic> (for SQLite)
  factory PackageImage.fromMap(Map<String, dynamic> map) {
    return PackageImage(
        id: map['id'],
        packageId: map['package_id'] ?? 0,
        image: map['image'] ?? '');
  }

  String getImageUrl() {
    return 'https://traveller.newgenideas.com/frontend/camps/small/$image';
  }
}
