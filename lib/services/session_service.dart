import 'dart:convert';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/company_model.dart';
import '../models/image_url_helper.dart';
import '../models/user_model.dart';
import 'api_service.dart';

class SessionService {
  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';
  static const _companyKey = 'company_details';
  static const _memberBaseUrlKey = 'member_image_base_url';
  static const _noImageUrlKey = 'no_image_url';
  static const _fallbackUuidKey = 'device_uuid_v4';
  static const _androidChannel = MethodChannel('com.example.asamaj/device_info');

  final Future<String?> Function()? deviceIdProvider;

  SessionService({this.deviceIdProvider});

  /// Returns the platform's actual device identifier (`ANDROID_ID` on Android,
  /// `identifierForVendor` on iOS, `deviceId` on Windows, `systemGUID` on macOS,
  /// `machineId` on Linux), falling back to a persisted RFC-4122 UUID v4.
  Future<String> getDeviceId() async {
    if (deviceIdProvider != null) {
      final provided = await deviceIdProvider!();
      if (provided != null && provided.trim().isNotEmpty) {
        return provided.trim();
      }
    }

    if (!kIsWeb) {
      final platformId = await _readPlatformDeviceId();
      if (platformId != null && platformId.trim().isNotEmpty) {
        return platformId.trim();
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final existingUuid = prefs.getString(_fallbackUuidKey);
    if (existingUuid != null && existingUuid.trim().isNotEmpty) {
      return existingUuid.trim();
    }

    final uuid = _generateUuidV4();
    await prefs.setString(_fallbackUuidKey, uuid);
    return uuid;
  }

  Future<String?> _readPlatformDeviceId() async {
    try {
      final plugin = DeviceInfoPlugin();
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final androidId = await _androidChannel
              .invokeMethod<String>('getAndroidId')
              .timeout(const Duration(seconds: 2));
          if (androidId != null && androidId.trim().isNotEmpty) {
            return androidId.trim();
          }
          final info = await plugin.androidInfo.timeout(const Duration(seconds: 2));
          return info.id;
        case TargetPlatform.iOS:
          return (await plugin.iosInfo.timeout(const Duration(seconds: 2)))
              .identifierForVendor;
        case TargetPlatform.windows:
          return (await plugin.windowsInfo.timeout(const Duration(seconds: 2)))
              .deviceId;
        case TargetPlatform.macOS:
          return (await plugin.macOsInfo.timeout(const Duration(seconds: 2)))
              .systemGUID;
        case TargetPlatform.linux:
          return (await plugin.linuxInfo.timeout(const Duration(seconds: 2)))
              .machineId;
        case TargetPlatform.fuchsia:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
  }

  Future<void> saveSession(SessionData session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, session.token);
    await prefs.setString(_userKey, jsonEncode(session.user.toJson()));

    if (session.company != null) {
      await prefs.setString(_companyKey, jsonEncode(session.company!.toJson()));
    } else {
      await prefs.remove(_companyKey);
    }

    if (session.memberImageUrls.baseUrl != null) {
      await prefs.setString(_memberBaseUrlKey, session.memberImageUrls.baseUrl!);
    }
    if (session.memberImageUrls.noImageUrl != null) {
      await prefs.setString(_noImageUrlKey, session.memberImageUrls.noImageUrl!);
    }
  }

  Future<SessionData?> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final userStr = prefs.getString(_userKey);
    if (token == null || token.isEmpty || userStr == null || userStr.isEmpty) {
      return null;
    }

    try {
      final userMap = jsonDecode(userStr);
      if (userMap is! Map) return null;

      CompanyModel? company;
      final companyStr = prefs.getString(_companyKey);
      if (companyStr != null && companyStr.isNotEmpty) {
        final companyMap = jsonDecode(companyStr);
        if (companyMap is Map) {
          company = CompanyModel.fromJson(Map<String, dynamic>.from(companyMap));
        }
      }

      return SessionData(
        token: token,
        user: UserModel.fromJson(Map<String, dynamic>.from(userMap)),
        company: company,
        memberImageUrls: ImageUrlSet(
          baseUrl: prefs.getString(_memberBaseUrlKey),
          noImageUrl: prefs.getString(_noImageUrlKey),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> updateUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    await prefs.remove(_companyKey);
    await prefs.remove(_memberBaseUrlKey);
    await prefs.remove(_noImageUrlKey);
  }
}
