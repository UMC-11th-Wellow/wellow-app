import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final authTokenStoreProvider = Provider<AuthTokenStore>((ref) {
  final store = AuthTokenStore(
    const FlutterSecureStorage(
      // 잠금 화면에서 걸려 온 전화도 받을 수 있게 잠긴 동안에도 읽되, 다른 기기로는 옮기지 않는다.
      iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
    ),
  );
  ref.onDispose(store.dispose);
  return store;
});

/// 서버가 준 로그인 토큰 한 쌍. 로그에 찍지 않는다.
class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  /// 약속한 모양이 아니면 null을 준다.
  static AuthTokens? tryParse(Object? json) => switch (json) {
    {'accessToken': final String accessToken, 'refreshToken': final String refreshToken} =>
      AuthTokens(accessToken: accessToken, refreshToken: refreshToken),
    _ => null,
  };

  /// 서버 요청에 붙인다. 30분 동안 쓸 수 있다.
  final String accessToken;

  /// 새 토큰을 받을 때만 쓴다. 한 번 쓰면 바뀐다.
  final String refreshToken;

  Map<String, Object?> toJson() => {'accessToken': accessToken, 'refreshToken': refreshToken};
}

/// 로그인 토큰을 Keychain에만 저장한다.
class AuthTokenStore {
  AuthTokenStore(this._storage);

  static const _key = 'authTokens';

  final FlutterSecureStorage _storage;
  final _signedOut = StreamController<void>.broadcast();
  Future<AuthTokens?>? _tokens;
  int _session = 0;

  /// 지금 로그인의 번호. 새로 로그인하거나 로그인이 끊기면 바뀌고, 재발급할 때는 그대로다.
  int get session => _session;

  /// 로그인이 끊겨 다시 로그인해야 할 때 알린다.
  Stream<void> get signedOut => _signedOut.stream;

  /// 로그인하지 않았으면 null을 준다.
  Future<AuthTokens?> read() => _tokens ??= _load();

  /// 새로 로그인해서 받은 토큰을 저장한다.
  Future<void> save(AuthTokens tokens) {
    _session++;
    return _write(tokens);
  }

  /// 같은 로그인에서 재발급받은 토큰을 저장한다.
  Future<void> renew(AuthTokens tokens) => _write(tokens);

  Future<void> _write(AuthTokens tokens) async {
    _tokens = Future.value(tokens);
    try {
      await _storage.write(key: _key, value: jsonEncode(tokens));
    } on Exception {
      // 저장하지 못해도 앱을 켠 동안에는 쓸 수 있다. 다음에 켜면 다시 로그인한다.
    }
  }

  /// 로그인이 끊겼을 때 토큰을 지우고 알린다.
  Future<void> signOut() async {
    _session++;
    _tokens = Future.value();
    try {
      await _storage.delete(key: _key);
    } on Exception {
      // 남은 토큰은 서버가 거절하므로 다음에 켰을 때 다시 지운다.
    }
    if (!_signedOut.isClosed) _signedOut.add(null);
  }

  void dispose() => unawaited(_signedOut.close());

  Future<AuthTokens?> _load() async {
    try {
      final saved = await _storage.read(key: _key);
      return saved == null ? null : AuthTokens.tryParse(jsonDecode(saved));
    } on Exception {
      // 읽을 수 없으면 로그인하지 않은 것으로 보고 로그인 화면을 보여 준다.
      return null;
    }
  }
}
