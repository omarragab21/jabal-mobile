import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/features/address/data/datasources/address_remote_data_source.dart';
import 'package:dr_jabel/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:dr_jabel/features/auth/data/models/auth_session_model.dart';
import 'package:dr_jabel/features/home/data/datasources/wishlist_remote_data_source.dart';
import 'package:dr_jabel/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:dr_jabel/features/support/data/datasources/store_info_remote_data_source.dart';
import 'package:dr_jabel/features/support/data/models/store_info_model.dart';
import 'package:dr_jabel/features/support/domain/entities/store_info.dart';

const fakeEmail = 'sara@example.com';
const fakePassword = 'password123';
const fakeToken = 'fake-token';

AuthUserModel fakeUser({
  String name = 'Sara Ali',
  String email = fakeEmail,
  String? phone = '+962791234567',
}) => AuthUserModel(
  id: '7',
  name: name,
  email: email,
  phone: phone,
  createdAt: DateTime.utc(2026, 3, 15, 10, 30),
);

/// What a saved session looks like in the preferences.
const Map<String, Object> signedInPrefs = {
  'auth_token': fakeToken,
  'auth_user':
      '{"id":"7","name":"Sara Ali","email":"$fakeEmail",'
      '"phone_number":"+962791234567","created_at":"2026-03-15T10:30:00.000Z"}',
};

/// The signed-in side of the backend, in memory. Set [failure] to make every
/// call throw it.
class FakeAccount {
  AuthUserModel user = fakeUser();
  AppException? failure;
  int logouts = 0;

  void check() {
    if (failure case final error?) throw error;
  }
}

class FakeAuthRemote implements AuthRemoteDataSource {
  FakeAuthRemote([FakeAccount? account]) : account = account ?? FakeAccount();

  final FakeAccount account;

  @override
  Future<AuthSessionModel> login({
    required String email,
    required String password,
  }) async {
    account.check();
    if (email != account.user.email || password != fakePassword) {
      throw const ServerException('Wrong credentials', statusCode: 422);
    }
    return AuthSessionModel(token: fakeToken, user: account.user);
  }

  @override
  Future<AuthSessionModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    account.check();
    if (email == fakeEmail) {
      throw const ServerException(
        'Validation error.',
        statusCode: 422,
        fieldErrors: {
          'email': ['The email has already been taken.'],
        },
      );
    }
    account.user = fakeUser(name: name, email: email, phone: phone);
    return AuthSessionModel(token: fakeToken, user: account.user);
  }

  @override
  Future<AuthUserModel> fetchCurrentUser() async {
    account.check();
    return account.user;
  }

  @override
  Future<void> logout() async {
    account.logouts++;
    account.check();
  }
}

class FakeProfileRemote implements ProfileRemoteDataSource {
  FakeProfileRemote([FakeAccount? account])
    : account = account ?? FakeAccount();

  final FakeAccount account;

  @override
  Future<AuthUserModel> fetchProfile() async {
    account.check();
    return account.user;
  }

  @override
  Future<AuthUserModel> updateProfile({
    String? name,
    String? email,
    String? phone,
  }) async {
    account.check();
    final old = account.user;
    return account.user = AuthUserModel(
      id: old.id,
      name: name ?? old.name,
      email: email ?? old.email,
      phone: phone ?? old.phone,
      createdAt: old.createdAt,
    );
  }
}

/// Behaves like the server: the first address is the default one, and the
/// default comes first.
class FakeAddressRemote implements AddressRemoteDataSource {
  final List<Map<String, dynamic>> records = [];
  AppException? failure;
  int _nextId = 1;

  void _check() {
    if (failure case final error?) throw error;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchAll() async {
    _check();
    return [
      ...records.where((r) => r['is_default'] == true),
      ...records.where((r) => r['is_default'] != true),
    ];
  }

  @override
  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async {
    _check();
    final record = {...body, 'id': _nextId++, 'is_default': records.isEmpty};
    records.add(record);
    return record;
  }

  @override
  Future<Map<String, dynamic>> update(
    String id,
    Map<String, dynamic> body,
  ) async {
    _check();
    final index = records.indexWhere((r) => '${r['id']}' == id);
    if (index < 0) throw const NotFoundException();
    return records[index] = {...records[index], ...body};
  }

  @override
  Future<void> delete(String id) async {
    _check();
    records.removeWhere((r) => '${r['id']}' == id);
  }

  @override
  Future<void> setDefault(String id) async {
    _check();
    for (final record in records) {
      record['is_default'] = '${record['id']}' == id;
    }
  }
}

class FakeWishlistRemote implements WishlistRemoteDataSource {
  final Set<int> ids = {};
  AppException? failure;

  @override
  Future<Set<int>> fetchProductIds() async {
    if (failure case final error?) throw error;
    return {...ids};
  }

  @override
  Future<bool> toggle(int productId) async {
    if (failure case final error?) throw error;
    if (ids.remove(productId)) return false;
    ids.add(productId);
    return true;
  }
}

class FakeStoreInfoRemote implements StoreInfoRemoteDataSource {
  const FakeStoreInfoRemote();

  static const Map<String, dynamic> settings = {
    'whatsapp': 'https://wa.me/966500000000',
    'support_email': 'info@jabel.com',
    'support_phone': '8001240198',
    'social_links': {
      'facebook': 'https://facebook.com/jabel',
      'instagram': 'https://instagram.com/jabel',
      'x_twitter': 'https://x.com/jabel',
      'tiktok': 'https://tiktok.com/@jabel',
      'snapchat': 'https://snapchat.com/add/jabel',
      'youtube': 'https://youtube.com/@jabel',
      'linkedin': 'https://linkedin.com/company/jabel',
    },
  };

  @override
  Future<StoreInfo> fetchStoreInfo() async =>
      StoreInfoModel.fromSettings(settings);
}
