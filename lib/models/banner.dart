class BannerModel {
  final int id;
  final String title;
  final String? titleSi;
  final String? titleTa;
  final String? message;
  final String? messageSi;
  final String? messageTa;
  final String? imagePath;
  final String type; // promotion, update, alert, info
  final int priority;
  final int isActive;
  final String? linkUrl;

  BannerModel({
    required this.id,
    required this.title,
    this.titleSi,
    this.titleTa,
    this.message,
    this.messageSi,
    this.messageTa,
    this.imagePath,
    required this.type,
    required this.priority,
    required this.isActive,
    this.linkUrl,
  });

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    return BannerModel(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      titleSi: json['title_si'],
      titleTa: json['title_ta'],
      message: json['message'],
      messageSi: json['message_si'],
      messageTa: json['message_ta'],
      imagePath: json['image_path'],
      type: json['type'] ?? 'info',
      priority: json['priority'] ?? 0,
      isActive: json['is_active'] ?? 1,
      linkUrl: json['link_url'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'title_si': titleSi,
      'title_ta': titleTa,
      'message': message,
      'message_si': messageSi,
      'message_ta': messageTa,
      'image_path': imagePath,
      'type': type,
      'priority': priority,
      'is_active': isActive,
      'link_url': linkUrl,
    };
  }
}
