import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/committee_model.dart';
import '../models/company_model.dart';
import '../models/event_model.dart';
import '../models/family_member_model.dart';
import '../models/image_url_helper.dart';
import '../models/user_model.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class CheckMobileResult {
  final int code;
  final String message;
  final String passwordData;
  final String otp;
  final CompanyModel? company;

  const CheckMobileResult({
    required this.code,
    required this.message,
    required this.passwordData,
    required this.otp,
    this.company,
  });
}

class LoginResult {
  final int code;
  final String message;
  final String token;
  final UserModel user;
  final CompanyModel? company;
  final ImageUrlSet memberImageUrls;

  const LoginResult({
    required this.code,
    required this.message,
    required this.token,
    required this.user,
    this.company,
    this.memberImageUrls = const ImageUrlSet(),
  });
}

class ProfileResult {
  final UserModel user;
  final ImageUrlSet memberImageUrls;

  const ProfileResult({
    required this.user,
    this.memberImageUrls = const ImageUrlSet(),
  });
}

class SessionData {
  final String token;
  final UserModel user;
  final CompanyModel? company;
  final ImageUrlSet memberImageUrls;

  const SessionData({
    required this.token,
    required this.user,
    this.company,
    this.memberImageUrls = const ImageUrlSet(),
  });

  SessionData copyWith({
    String? token,
    UserModel? user,
    CompanyModel? company,
    ImageUrlSet? memberImageUrls,
  }) {
    return SessionData(
      token: token ?? this.token,
      user: user ?? this.user,
      company: company ?? this.company,
      memberImageUrls: memberImageUrls ?? this.memberImageUrls,
    );
  }
}

class ApiService {
  static const String baseUrl = 'https://agrawalsamaj.co/crmapi/public/api';
  static const Duration _timeout = Duration(seconds: 20);

  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> _headers({String? token}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> _decodeJsonResponse(http.Response response) async {
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw ApiException(
        'Unexpected server response (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (decoded is! Map) {
      throw ApiException(
        'Invalid response format from server.',
        statusCode: response.statusCode,
      );
    }

    return Map<String, dynamic>.from(decoded);
  }

  Future<CheckMobileResult> checkMobile(String mobile) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/check-mobile'),
            headers: _headers(),
            body: {'mobile': mobile.trim()},
          )
          .timeout(_timeout);

      final json = await _decodeJsonResponse(response);
      final code = _parseInt(json['code']) ?? response.statusCode;
      final message = json['message']?.toString() ?? 'Unable to verify mobile.';

      if (code != 200) {
        throw ApiException(message, statusCode: code);
      }

      final otp = json['otp']?.toString().trim() ?? '';
      final passwordData = json['data']?.toString().trim() ?? '';
      final companyJson = json['company'];

      return CheckMobileResult(
        code: code,
        message: message,
        passwordData: passwordData,
        otp: otp,
        company: companyJson is Map
            ? CompanyModel.fromJson(Map<String, dynamic>.from(companyJson))
            : null,
      );
    } on TimeoutException {
      throw const ApiException('Request timed out. Please check your connection.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  Future<LoginResult> login({
    required String mobile,
    required String password,
    required String deviceId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/login'),
            headers: _headers(),
            body: {
              'mobile': mobile.trim(),
              'password': password.trim(),
              'device_id': deviceId.trim(),
            },
          )
          .timeout(_timeout);

      final json = await _decodeJsonResponse(response);
      final code = _parseInt(json['code']) ?? response.statusCode;
      final message = json['message']?.toString() ?? 'Login failed.';

      if (code != 200) {
        throw ApiException(message, statusCode: code);
      }

      final data = json['data'];
      if (data is! Map) {
        throw const ApiException('Missing login payload from server.');
      }
      final dataMap = Map<String, dynamic>.from(data);
      final token = dataMap['token']?.toString() ?? '';
      final userRaw = dataMap['user'];
      if (token.isEmpty || userRaw is! Map) {
        throw const ApiException('Incomplete login session data.');
      }

      final companyRaw = json['company_detils'] ?? json['company_details'] ?? json['company'];

      return LoginResult(
        code: code,
        message: message,
        token: token,
        user: UserModel.fromJson(Map<String, dynamic>.from(userRaw)),
        company: companyRaw is Map
            ? CompanyModel.fromJson(Map<String, dynamic>.from(companyRaw))
            : null,
        memberImageUrls: ImageUrlSet.fromApiList(
          json['image_url'],
          targetKey: 'Member',
        ),
      );
    } on TimeoutException {
      throw const ApiException('Login request timed out. Please try again.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  Future<EventsResponse> fetchUpcomingEvents(String token) async {
    try {
      final response = await _client
          .get(
            Uri.parse('$baseUrl/fetch-upcoming-event'),
            headers: _headers(token: token),
          )
          .timeout(_timeout);

      final json = await _decodeJsonResponse(response);
      if (response.statusCode == 401 ||
          json['message']?.toString().toLowerCase() == 'unauthenticated.') {
        throw const ApiException(
          'Session expired. Please log in again.',
          statusCode: 401,
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          json['message']?.toString() ?? 'Failed to fetch upcoming events.',
          statusCode: response.statusCode,
        );
      }

      return EventsResponse.fromJson(json);
    } on TimeoutException {
      throw const ApiException('Could not load events in time. Pull to refresh.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to load events: $e');
    }
  }

  Future<String> createEventEntry({
    required String token,
    required int eventId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/create-event-entry'),
            headers: _headers(token: token),
            body: {'event_id': eventId.toString()},
          )
          .timeout(_timeout);

      final json = await _decodeJsonResponse(response);
      final code = _parseInt(json['code']);

      if (response.statusCode == 401 ||
          json['message']?.toString().toLowerCase() == 'unauthenticated.') {
        throw const ApiException(
          'Session expired. Please log in again.',
          statusCode: 401,
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          (code != null && code != 200 && code != 201)) {
        throw ApiException(
          json['message']?.toString() ?? 'Could not submit event entry.',
          statusCode: code ?? response.statusCode,
        );
      }

      return json['message']?.toString() ?? 'Event registration submitted!';
    } on TimeoutException {
      throw const ApiException('Request timed out. Please try again.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to submit entry: $e');
    }
  }

  Future<CommitteeResponse> fetchCommitteeByType(
    String type, {
    String? token,
  }) async {
    try {
      final response = await _client
          .get(
            Uri.parse('$baseUrl/getCommitteByType/$type'),
            headers: _headers(token: token),
          )
          .timeout(_timeout);

      final json = await _decodeJsonResponse(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          json['message']?.toString() ?? 'Failed to load $type committee.',
          statusCode: response.statusCode,
        );
      }

      return CommitteeResponse.fromJson(json);
    } on TimeoutException {
      throw const ApiException('Committee request timed out. Pull to refresh.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to load committee: $e');
    }
  }

  Future<ProfileResult> fetchUserProfile(String token) async {
    final json = await _getAuthenticatedJson(
      endpoint: 'fetch-web-register-user-edit',
      token: token,
      fallbackError: 'Failed to load profile.',
    );

    final rawUser = json['data'];
    if (rawUser is! Map) {
      throw const ApiException('Profile payload missing from server.');
    }

    return ProfileResult(
      user: UserModel.fromJson(Map<String, dynamic>.from(rawUser)),
      memberImageUrls: ImageUrlSet.fromApiList(
        json['image_url'],
        targetKey: 'Member',
      ),
    );
  }

  Future<List<FamilyMemberModel>> fetchFamilyMembers(String token) async {
    final json = await _getAuthenticatedJson(
      endpoint: 'fetch-web-family-member',
      token: token,
      fallbackError: 'Failed to load family members.',
    );

    final rawList = json['data'];
    if (rawList is! List) return const [];

    return rawList
        .whereType<Map>()
        .map((item) => FamilyMemberModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<String> createFamilyMembers({
    required String token,
    required int noOfFamily,
    required int noOfNewFamily,
    required List<FamilyMemberInput> members,
  }) async {
    final payload = {
      'no_of_family': noOfFamily.toString(),
      'no_of_new_family': noOfNewFamily.toString(),
      'userfamily_sub_data': members.map((m) => m.toJson()).toList(),
    };

    final json = await _sendJsonAuthenticated(
      method: 'POST',
      endpoint: 'create-family-member',
      token: token,
      body: payload,
      fallbackError: 'Failed to add family members.',
    );

    return json['message']?.toString() ?? 'Family member(s) added successfully.';
  }

  Future<String> updateFamilyMember({
    required String token,
    required int id,
    required FamilyMemberInput member,
  }) async {
    final json = await _sendJsonAuthenticated(
      method: 'PUT',
      endpoint: 'update-web-family-member/$id',
      token: token,
      body: member.toJson(),
      fallbackError: 'Failed to update family member.',
    );

    return json['message']?.toString() ?? 'Family member updated successfully.';
  }

  Future<Map<String, dynamic>> _getAuthenticatedJson({
    required String endpoint,
    required String token,
    required String fallbackError,
  }) async {
    try {
      final response = await _client
          .get(
            Uri.parse('$baseUrl/$endpoint'),
            headers: _headers(token: token),
          )
          .timeout(_timeout);

      final json = await _decodeJsonResponse(response);
      _validateAuthenticatedResponse(response.statusCode, json, fallbackError);
      return json;
    } on TimeoutException {
      throw const ApiException('Request timed out. Pull to refresh.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('$fallbackError ($e)');
    }
  }

  Future<Map<String, dynamic>> _sendJsonAuthenticated({
    required String method,
    required String endpoint,
    required String token,
    required Map<String, dynamic> body,
    required String fallbackError,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/$endpoint');
      final headers = {
        ..._headers(token: token),
        'Content-Type': 'application/json',
      };
      final encoded = jsonEncode(body);

      final http.Response response;
      if (method == 'PUT') {
        response = await _client
            .put(uri, headers: headers, body: encoded)
            .timeout(_timeout);
      } else {
        response = await _client
            .post(uri, headers: headers, body: encoded)
            .timeout(_timeout);
      }

      final json = await _decodeJsonResponse(response);
      _validateAuthenticatedResponse(response.statusCode, json, fallbackError);
      return json;
    } on TimeoutException {
      throw const ApiException('Request timed out. Please try again.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('$fallbackError ($e)');
    }
  }

  void _validateAuthenticatedResponse(
    int statusCode,
    Map<String, dynamic> json,
    String fallbackError,
  ) {
    if (statusCode == 401 ||
        json['message']?.toString().toLowerCase() == 'unauthenticated.') {
      throw const ApiException(
        'Session expired. Please log in again.',
        statusCode: 401,
      );
    }

    final code = _parseInt(json['code']);
    if (statusCode < 200 ||
        statusCode >= 300 ||
        (code != null && code != 200 && code != 201)) {
      throw ApiException(
        json['message']?.toString() ?? fallbackError,
        statusCode: code ?? statusCode,
      );
    }
  }

  int? _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}
