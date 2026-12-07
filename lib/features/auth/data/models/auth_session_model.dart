import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/media_url.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/auth_user.dart';

/// The user object of `/v1/auth/*` and `/v1/mobile/profile`. The same shape
/// is what is saved on the device.
class AuthUserModel extends AuthUser {
  const AuthUserModel({
    required super.id,
    required super.name,
    required super.email,
    super.phone,
    super.imageUrl,
    super.createdAt,
    super.birthDate,
  });

  /// Null when [json] is not a user (no id or e-mail).
  static AuthUserModel? tryFromJson(Map<String, dynamic> json) {
    final id = JsonReader.stringOrNull(json['id']);
    final email = JsonReader.stringOrNull(json['email']);
    if (id == null || email == null) return null;
    return AuthUserModel(
      id: id,
      name: JsonReader.string(json['name']),
      email: email,
      phone: JsonReader.stringOrNull(json['phone_number']),
      imageUrl: mediaUrl(JsonReader.stringOrNull(json['image_url'])),
      createdAt: DateTime.tryParse(JsonReader.string(json['created_at'])),
      birthDate: parseDay(json['birth_date']),
    );
  }

  factory AuthUserModel.fromJson(Map<String, dynamic> json) =>
      tryFromJson(json) ??
      (throw const ServerException('The server answered without a user'));

  factory AuthUserModel.of(AuthUser user) => AuthUserModel(
    id: user.id,
    name: user.name,
    email: user.email,
    phone: user.phone,
    imageUrl: user.imageUrl,
    createdAt: user.createdAt,
    birthDate: user.birthDate,
  );

  /// The same user with [day] as the birth date.
  AuthUserModel withBirthDate(DateTime? day) => AuthUserModel(
    id: id,
    name: name,
    email: email,
    phone: phone,
    imageUrl: imageUrl,
    createdAt: createdAt,
    birthDate: day,
  );

  /// `YYYY-MM-DD` (a longer timestamp is cut to its day) -> that day at local
  /// midnight; null when [value] is not a day.
  static DateTime? parseDay(Object? value) {
    final text = JsonReader.string(value);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(text)) return null;
    final parts = text.substring(0, 10).split('-').map(int.parse).toList();
    final day = DateTime(parts[0], parts[1], parts[2]);
    return day.month == parts[1] ? day : null;
  }

  /// `YYYY-MM-DD` of [day], as the API takes it.
  static String formatDay(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone_number': phone,
    'image_url': imageUrl,
    'created_at': createdAt?.toUtc().toIso8601String(),
    'birth_date': birthDate == null ? null : formatDay(birthDate!),
  };
}

class AuthSessionModel extends AuthSession {
  const AuthSessionModel({required super.token, required AuthUserModel user})
    : super(user: user);

  /// The login / register answer: `{token, user}`.
  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final token = JsonReader.stringOrNull(json['token']);
    if (token == null) {
      throw const ServerException('The server answered without a token');
    }
    return AuthSessionModel(
      token: token,
      user: AuthUserModel.fromJson(JsonReader.map(json['user'])),
    );
  }
}
