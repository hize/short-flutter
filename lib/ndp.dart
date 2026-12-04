import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:pointycastle/export.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';
import 'app_version.dart';

const ndpEnabled = bool.fromEnvironment(
  'STORYFRAME_ENABLE_NDP',
  defaultValue: true,
);

const _host = 'api.shortplaylets.com';
const _package = 'com.shortflick.playlets';
const _version = '$appReleaseVersion.$appBuildNumber';
const _timeout = Duration(seconds: 12);
const _reportTimeout = Duration(seconds: 15);
const _reportPath = '/reports/v3/public';
const _reportBodyIv = '12345678';
const _redeemRewardsPath = '/overseas/users/money/withdraw-v8/public';
const _idPreference = 'ndp_installation_id';
const _ivAlphabet =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
final _uuidFormat = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  caseSensitive: false,
);

class NdpHttpException extends HttpException {
  const NdpHttpException(this.statusCode)
    : super('Catalog request failed ($statusCode).');

  final int statusCode;
}

class NdpClient {
  NdpClient(this._preferences, {AppLanguage Function()? selectedLanguage})
    : _selectedLanguage = selectedLanguage;

  final SharedPreferences _preferences;
  final AppLanguage Function()? _selectedLanguage;
  final _random = Random.secure();
  late final Future<String> _installationId = _loadInstallationId();

  AppLanguage get language => _selectedLanguage?.call() ?? AppLanguage.english;

  Future<Map<String, dynamic>> get(
    String path,
    Map<String, String> query, {
    AppLanguage? language,
  }) async {
    if (!path.startsWith('/') || path.startsWith('//')) {
      throw ArgumentError.value(path, 'path', 'Use an absolute API path.');
    }
    final requestLanguage = language ?? this.language;
    final uuid = await _installationId;
    final iv = _sessionIv();
    final cipher = _NdpCipher(uuid, iv);
    final metadata = jsonEncode(_metadata(uuid, requestLanguage));
    final original = Uri.https(_host, path, query.isEmpty ? null : query);
    final route = original.hasQuery
        ? '${original.path}?${Uri.decodeQueryComponent(original.query)}'
        : original.path;
    final uri = ndpEnabled
        ? Uri.parse('https://$_host/${cipher.encodeForUrl(route)}')
        : original;
    final client = HttpClient()..connectionTimeout = _timeout;

    try {
      final text = await _request(
        client,
        uri,
        metadata,
        cipher.encodeForUrl(metadata),
        iv,
      ).timeout(_timeout);
      final decoded = jsonDecode(ndpEnabled ? cipher.decrypt(text) : text);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const FormatException('Expected a catalog response object.');
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> redeemRewards(
    Map<String, Object?> payload,
  ) async {
    final json = jsonEncode(payload);
    final language = _selectedLanguage?.call() ?? AppLanguage.english;
    final uuid = await _installationId;
    final iv = _sessionIv();
    final cipher = _NdpCipher(uuid, iv);
    final metadata = jsonEncode(_metadata(uuid, language));
    final uri = ndpEnabled
        ? Uri.parse('https://$_host/${cipher.encodeForUrl(_redeemRewardsPath)}')
        : Uri.https(_host, _redeemRewardsPath);
    final body = utf8.encode(ndpEnabled ? cipher.encrypt(json) : json);
    final client = HttpClient()..connectionTimeout = _timeout;

    try {
      final response = await _request(
        client,
        uri,
        metadata,
        cipher.encodeForUrl(metadata),
        iv,
        body: body,
      ).timeout(_timeout);
      try {
        final decoded = jsonDecode(
          ndpEnabled ? cipher.decrypt(response) : response,
        );
        if (decoded is Map<String, dynamic>) return decoded;
      } on FormatException {
        // Keep malformed response data out of error messages.
      } on ArgumentError {
        // An invalid encrypted response can also fail block decryption.
      }
      throw const FormatException(
        'Expected a JSON object from the rewards API.',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<void> report(List<Map<String, Object?>> events) async {
    if (events.isEmpty) return;
    final language = _selectedLanguage?.call() ?? AppLanguage.english;
    final uuid = await _installationId;

    // The report endpoint gunzips first, then decrypts using its own IV.
    final bodyCipher = _NdpCipher(uuid, _reportBodyIv);
    final body = gzip.encode(
      utf8.encode(bodyCipher.encrypt(jsonEncode(events))),
    );
    final iv = ndpEnabled ? _sessionIv() : _reportBodyIv;
    final cipher = _NdpCipher(uuid, iv);
    final metadata = jsonEncode(_metadata(uuid, language));
    final uri = ndpEnabled
        ? Uri.parse('https://$_host/${cipher.encodeForUrl(_reportPath)}')
        : Uri.https(_host, _reportPath);
    final client = HttpClient()..connectionTimeout = _reportTimeout;

    try {
      final response = await _request(
        client,
        uri,
        metadata,
        cipher.encodeForUrl(metadata),
        iv,
        body: body,
        contentType: 'application/octet-stream; charset=utf-8',
        bodyIv: _reportBodyIv,
      ).timeout(_reportTimeout);
      if (ndpEnabled && response.trim().isNotEmpty) cipher.decrypt(response);
    } finally {
      client.close(force: true);
    }
  }

  String _sessionIv() => List.generate(
    8,
    (_) => _ivAlphabet[_random.nextInt(_ivAlphabet.length)],
  ).join();

  Future<String> _request(
    HttpClient client,
    Uri uri,
    String metadata,
    String session,
    String iv, {
    List<int>? body,
    String contentType = 'application/json; charset=utf-8',
    String? bodyIv,
  }) async {
    final request = body == null
        ? await client.getUrl(uri)
        : await client.postUrl(uri);
    request.followRedirects = false;
    request.headers
      ..set(HttpHeaders.cookieHeader, 'Session=$session')
      ..set('x-mygold-trace', metadata)
      ..set('x-vi-session', iv);
    if (ndpEnabled) request.headers.set('ndp', '1');
    if (body != null) {
      request.headers.set(HttpHeaders.contentTypeHeader, contentType);
      if (bodyIv != null) request.headers.set('x-vi-body', bodyIv);
      request.contentLength = body.length;
      request.add(body);
    }
    final response = await request.close();
    final status = response.statusCode;
    final succeeded = body == null
        ? status == HttpStatus.ok
        : status >= 200 && status < 300;
    if (!succeeded) {
      throw NdpHttpException(status);
    }
    return utf8.decoder.bind(response).join();
  }

  Map<String, String> _metadata(String uuid, AppLanguage language) {
    final region =
        language.locale.countryCode ??
        PlatformDispatcher.instance.locale.countryCode;
    final osVersion = RegExp(
      r'\d+(?:\.\d+)*',
    ).firstMatch(Platform.operatingSystemVersion)?.group(0);
    return {
      'uuid2': uuid,
      'pkg': _package,
      'ver': _version,
      'os': Platform.operatingSystem,
      'os-ver': osVersion ?? '',
      'channel': Platform.isIOS ? 'apple' : 'google',
      'language': language.code,
      'sub': region?.toLowerCase() ?? '',
    };
  }

  Future<String> _loadInstallationId() async {
    final stored = _preferences.getString(_idPreference);
    if (stored != null && _uuidFormat.hasMatch(stored)) return stored;

    final bytes = List.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
    final uuid =
        '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
    await _preferences.setString(_idPreference, uuid);
    return uuid;
  }
}

class _NdpCipher {
  _NdpCipher(String uuid, String iv)
    : _desKey = utf8.encode(uuid.split('').reversed.take(8).join()),
      _iv = utf8.encode(iv);

  final Uint8List _desKey;
  final Uint8List _iv;

  Uint8List _process(Uint8List input, {required bool encrypt}) {
    // Repeating the key makes Triple DES's EDE operations equivalent to DES.
    final key = KeyParameter(
      Uint8List.fromList([..._desKey, ..._desKey, ..._desKey]),
    );
    final cipher =
        PaddedBlockCipherImpl(PKCS7Padding(), CBCBlockCipher(DESedeEngine()))
          ..init(
            encrypt,
            PaddedBlockCipherParameters(ParametersWithIV(key, _iv), null),
          );
    return cipher.process(input);
  }

  String encrypt(String text) {
    final encrypted = _process(utf8.encode(text), encrypt: true);
    return base64.encode(encrypted).replaceAll('=', '');
  }

  String encodeForUrl(String text) => Uri.encodeComponent(encrypt(text));

  String decrypt(String text) {
    if (text.isEmpty) throw const FormatException('Empty NDP response.');
    return utf8.decode(
      _process(base64.decode(base64.normalize(text)), encrypt: false),
    );
  }
}
