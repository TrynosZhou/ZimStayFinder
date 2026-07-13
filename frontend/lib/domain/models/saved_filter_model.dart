import 'package:equatable/equatable.dart';

class SavedFilterModel extends Equatable {
  const SavedFilterModel({
    required this.id,
    required this.tenantId,
    required this.name,
    this.country = 'Zimbabwe',
    this.town = 'All',
    this.maxPrice,
    this.emailNotificationsEnabled = false,
    this.pushNotificationsEnabled = true,
  });

  final String id;
  final String tenantId;
  final String name;
  final String country;
  final String town;
  final double? maxPrice;
  final bool emailNotificationsEnabled;
  final bool pushNotificationsEnabled;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tenantId': tenantId,
        'name': name,
        'country': country,
        'town': town,
        'maxPrice': maxPrice,
        'emailNotificationsEnabled': emailNotificationsEnabled,
        'pushNotificationsEnabled': pushNotificationsEnabled,
      };

  factory SavedFilterModel.fromJson(Map<String, dynamic> json) =>
      SavedFilterModel(
        id: json['id'] as String,
        tenantId: json['tenantId'] as String,
        name: json['name'] as String,
        country: json['country'] as String? ?? 'Zimbabwe',
        town: json['town'] as String? ?? 'All',
        maxPrice: (json['maxPrice'] as num?)?.toDouble(),
        emailNotificationsEnabled:
            json['emailNotificationsEnabled'] as bool? ?? false,
        pushNotificationsEnabled:
            json['pushNotificationsEnabled'] as bool? ?? true,
      );

  @override
  List<Object?> get props => [id, tenantId, name];
}
