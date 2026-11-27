import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Tokens {
  const Tokens({required this.accessToken, required this.refreshToken});
  final String accessToken;
  final String refreshToken;
}

/// Where the session tokens live. The app uses [SecureTokenStore]; tests use
/// [MemoryTokenStore].
abstract class TokenStore {
  Tokens? get current;
  Future<Tokens?> load();
  Future<void> save(Tokens tokens);
  Future<void> clear();
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this._tokens]);
  Tokens? _tokens;

  @override
  Tokens? get current => _tokens;

  @override
  Future<Tokens?> load() async => _tokens;

  @override
  Future<void> save(Tokens tokens) async => _tokens = tokens;

  @override
  Future<void> clear() async => _tokens = null;
}

/// Android Keystore-backed storage, so tokens never sit in plain prefs.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  Tokens? _cache;

  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';

  @override
  Tokens? get current => _cache;

  @override
  Future<Tokens?> load() async {
    try {
      final a = await _storage.read(key: _kAccess);
      final r = await _storage.read(key: _kRefresh);
      _cache = (a != null && r != null) ? Tokens(accessToken: a, refreshToken: r) : null;
    } catch (_) {
      // A corrupted keystore entry (e.g. after a backup restore) means: sign in again.
      _cache = null;
      await clear();
    }
    return _cache;
  }

  @override
  Future<void> save(Tokens tokens) async {
    _cache = tokens;
    await _storage.write(key: _kAccess, value: tokens.accessToken);
    await _storage.write(key: _kRefresh, value: tokens.refreshToken);
  }

  @override
  Future<void> clear() async {
    _cache = null;
    try {
      await _storage.delete(key: _kAccess);
      await _storage.delete(key: _kRefresh);
    } catch (_) {}
  }
}
