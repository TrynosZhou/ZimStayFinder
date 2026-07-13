import 'package:equatable/equatable.dart';

class InquiryModel extends Equatable {
  const InquiryModel({
    required this.id,
    required this.tenantId,
    required this.listingId,
    required this.listingTitle,
    required this.agentName,
    required this.agentEmail,
    required this.message,
    required this.timestamp,
  });

  final String id;
  final String tenantId;
  final String listingId;
  final String listingTitle;
  final String agentName;
  final String agentEmail;
  final String message;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tenantId': tenantId,
        'listingId': listingId,
        'listingTitle': listingTitle,
        'agentName': agentName,
        'agentEmail': agentEmail,
        'message': message,
        'timestamp': timestamp.toIso8601String(),
      };

  factory InquiryModel.fromJson(Map<String, dynamic> json) => InquiryModel(
        id: json['id'] as String,
        tenantId: json['tenantId'] as String,
        listingId: json['listingId'] as String,
        listingTitle: json['listingTitle'] as String? ?? '',
        agentName: json['agentName'] as String? ?? '',
        agentEmail: json['agentEmail'] as String? ?? '',
        message: json['message'] as String? ?? '',
        timestamp: DateTime.parse(json['timestamp'] as String),
      );

  @override
  List<Object?> get props => [id, listingId];
}
