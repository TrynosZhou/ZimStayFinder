import 'package:equatable/equatable.dart';

class ReviewModel extends Equatable {
  const ReviewModel({
    required this.id,
    required this.listingId,
    required this.tenantId,
    required this.tenantName,
    required this.rating,
    required this.feedback,
    required this.timestamp,
  });

  final String id;
  final String listingId;
  final String tenantId;
  final String tenantName;
  final int rating;
  final String feedback;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'listingId': listingId,
        'tenantId': tenantId,
        'tenantName': tenantName,
        'rating': rating,
        'feedback': feedback,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ReviewModel.fromJson(Map<String, dynamic> json) => ReviewModel(
        id: json['id'] as String,
        listingId: json['listingId'] as String,
        tenantId: json['tenantId'] as String,
        tenantName: json['tenantName'] as String? ?? '',
        rating: json['rating'] as int,
        feedback: json['feedback'] as String? ?? '',
        timestamp: DateTime.parse(json['timestamp'] as String),
      );

  @override
  List<Object?> get props => [id, listingId, rating];
}
