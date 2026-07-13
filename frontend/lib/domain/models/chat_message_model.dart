import 'package:equatable/equatable.dart';

class ChatMessageModel extends Equatable {
  const ChatMessageModel({
    required this.id,
    required this.listingId,
    required this.senderId,
    required this.senderName,
    required this.message,
    required this.timestamp,
    this.isFromOwner = false,
  });

  final String id;
  final String listingId;
  final String senderId;
  final String senderName;
  final String message;
  final DateTime timestamp;
  final bool isFromOwner;

  Map<String, dynamic> toJson() => {
        'id': id,
        'listingId': listingId,
        'senderId': senderId,
        'senderName': senderName,
        'message': message,
        'timestamp': timestamp.toIso8601String(),
        'isFromOwner': isFromOwner,
      };

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) =>
      ChatMessageModel(
        id: json['id'] as String,
        listingId: json['listingId'] as String,
        senderId: json['senderId'] as String,
        senderName: json['senderName'] as String? ?? '',
        message: json['message'] as String? ?? '',
        timestamp: DateTime.parse(json['timestamp'] as String),
        isFromOwner: json['isFromOwner'] == true || json['isFromOwner'] == 1,
      );

  @override
  List<Object?> get props => [id, listingId, message];
}
