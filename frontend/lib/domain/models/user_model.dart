import 'package:equatable/equatable.dart';
import 'package:zimstay_finder/core/constants/app_constants.dart';

class UserModel extends Equatable {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
    this.location = AppConstants.defaultLocation,
    this.token = '',
    this.passwordHash = '',
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String phone;
  final String location;
  final String token;
  final String passwordHash;

  bool get isOwner => role == UserRole.owner;

  bool get isTenant => role == UserRole.tenant;

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    String? phone,
    String? location,
    String? token,
    String? passwordHash,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      token: token ?? this.token,
      passwordHash: passwordHash ?? this.passwordHash,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.name,
        'phone': phone,
        'location': location,
        'token': token,
        'passwordHash': passwordHash,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        role: UserRoleX.fromString(json['role'] as String? ?? 'tenant'),
        phone: json['phone'] as String? ?? '',
        location: json['location'] as String? ?? AppConstants.defaultLocation,
        token: json['token'] as String? ?? '',
        passwordHash: json['passwordHash'] as String? ?? '',
      );

  @override
  List<Object?> get props => [id, email, role, token];
}
