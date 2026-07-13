import 'package:equatable/equatable.dart';

class PropertyNotificationModel extends Equatable {
  const PropertyNotificationModel({
    required this.id,
    required this.tenantId,
    required this.title,
    required this.message,
    this.propertyId = '',
    this.isRead = false,
    required this.timestamp,
  });

  final String id;
  final String tenantId;
  final String title;
  final String message;
  final String propertyId;
  final bool isRead;
  final DateTime timestamp;

  PropertyNotificationModel copyWith({bool? isRead}) => PropertyNotificationModel(
        id: id,
        tenantId: tenantId,
        title: title,
        message: message,
        propertyId: propertyId,
        isRead: isRead ?? this.isRead,
        timestamp: timestamp,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tenantId': tenantId,
        'title': title,
        'message': message,
        'propertyId': propertyId,
        'isRead': isRead,
        'timestamp': timestamp.toIso8601String(),
      };

  factory PropertyNotificationModel.fromJson(Map<String, dynamic> json) =>
      PropertyNotificationModel(
        id: json['id'] as String,
        tenantId: json['tenantId'] as String,
        title: json['title'] as String? ?? '',
        message: json['message'] as String? ?? '',
        propertyId: json['propertyId'] as String? ?? '',
        isRead: json['isRead'] as bool? ?? false,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );

  @override
  List<Object?> get props => [id, propertyId, isRead];
}
