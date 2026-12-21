import 'dart:convert';

import 'package:asamaj/main.dart';
import 'package:asamaj/services/api_service.dart';
import 'package:asamaj/services/session_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Full app flow: Login, Events, Committee, Family CRUD, Profile', (
    WidgetTester tester,
  ) async {
    final postedEventIds = <String>[];
    Map<String, dynamic>? createdFamilyPayload;
    Map<String, dynamic>? updatedFamilyPayload;
    var loginCalled = false;
    var profileFetched = false;

    final familyMembers = <Map<String, dynamic>>[
      {
        'id': 3465,
        'user_id': 2000,
        'family_member_name': 'VIJAY GOEL',
        'family_member_gender': 'Male',
        'family_member_dob': '2000-12-19',
        'family_member_relation': 'Father-In-Law',
        'family_member_qualification': 'B.com.,',
        'family_member_occupation': 'business',
      },
    ];

    final mockClient = MockClient((request) async {
      final path = request.url.path;

      if (path.endsWith('/check-mobile')) {
        expect(request.bodyFields['mobile'], '8867236195');
        return http.Response(
          jsonEncode({
            'code': 200,
            'message': 'OTP sent. Enter the code to proceed',
            'data': '123456',
            'otp': 4503,
            'company': {
              'company_name': 'Agrawal Samaj Karnataka (R)',
              'company_email': 'info@agrawalsamaj.co',
              'company_short': 'ASK',
              'company_mobile_no': '7892635602',
              'company_address': 'Bengaluru, Karnataka 560027',
            },
          }),
          200,
        );
      }

      if (path.endsWith('/login')) {
        loginCalled = true;
        expect(request.bodyFields['mobile'], '8867236195');
        expect(request.bodyFields.containsKey('user_mobile_number'), isFalse);
        expect(request.bodyFields['password'], '123456');
        expect(request.bodyFields['device_id'], 'test-device-123');
        return http.Response(
          jsonEncode({
            'code': 200,
            'message': 'You have successfully logged in.',
            'data': {
              'token': 'test-jwt-token',
              'user': {
                'id': 2000,
                'user_mid': '2308',
                'numid': 2308,
                'user_gender': 'Female',
                'name': 'PREETI GOEL',
                'user_mobile_number': '8867236195',
                'user_dob': '1981-12-20',
                'user_blood': 'B+',
                'gotra': 'Goel',
                'no_of_family': 4,
                'verify_status': 'VERIFIED',
                'member_type': 'L',
                'area': 'HSR Layout',
                'status': 'active',
                'event_entries': [
                  {'id': 1, 'event_id': 21, 'user_id': 2000},
                ],
              },
            },
            'company_detils': {
              'id': 1,
              'company_name': 'Agrawal Samaj Karnataka (R)',
              'company_email': 'info@agrawalsamaj.co',
              'company_short': 'ASK',
              'company_mobile_no': '7892635602',
              'company_address': 'Bengaluru, Karnataka 560027',
              'company_status': 'Active',
            },
            'image_url': [],
          }),
          200,
        );
      }

      if (path.endsWith('/fetch-upcoming-event')) {
        expect(request.headers['Authorization'], 'Bearer test-jwt-token');
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 21,
                'event_name': 'Registered Meetup',
                'event_image': null,
                'event_time': '10:00:00',
                'event_date': '2026-12-25',
                'event_des': 'Already booked event',
                'event_address': 'Bengaluru',
                'event_type': 'samaj',
                'event_button_text': 'Book Your Seat',
              },
              {
                'id': 26,
                'event_name': 'Agrawal Trade Fair 2.O',
                'event_image': null,
                'event_time': '09:00:00',
                'event_date': '2027-01-24',
                'event_des': 'A Premier Platform for Business',
                'event_address': 'Princess Shrine, Bengaluru',
                'event_type': 'samaj,mahila',
                'event_button_text': 'Book Your Stall',
              },
            ],
            'image_url': [],
          }),
          200,
        );
      }

      if (path.endsWith('/create-event-entry')) {
        expect(request.headers['Authorization'], 'Bearer test-jwt-token');
        postedEventIds.add(request.bodyFields['event_id'] ?? '');
        return http.Response(
          jsonEncode({'code': 200, 'message': 'Event entry created!'}),
          200,
        );
      }

      if (path.endsWith('/getCommitteByType/main')) {
        return http.Response(
          jsonEncode({
            'committes1': [
              {
                'name': 'MAHAVEER AGGARWAL',
                'mobile': null,
                'member_images': null,
                'committes_type': 'COMMUNITY MEMBERS',
                'position': 'PRESIDENT',
              },
            ],
            'image_url': [],
          }),
          200,
        );
      }

      if (path.endsWith('/getCommitteByType/yuva')) {
        return http.Response(
          jsonEncode({
            'committes1': [
              {
                'name': 'KUNAL GOEL',
                'mobile': '9972459366',
                'member_images': null,
                'committes_type': 'YUVA COMMIITTEE',
                'position': 'PRESIDENT',
              },
            ],
            'image_url': [],
          }),
          200,
        );
      }

      if (path.endsWith('/getCommitteByType/mahila')) {
        return http.Response(
          jsonEncode({
            'committes4': [
              {
                'name': 'MEERA AGARWAL',
                'mobile': '9743041567',
                'member_images': null,
                'committes_type': 'MAHILA COMMIITTEE',
                'position': 'ADVISORY',
              },
            ],
            'image_url': [],
          }),
          200,
        );
      }

      if (path.endsWith('/fetch-web-register-user-edit')) {
        profileFetched = true;
        expect(request.headers['Authorization'], 'Bearer test-jwt-token');
        return http.Response(
          jsonEncode({
            'data': {
              'id': 2000,
              'user_mid': '2308',
              'numid': 2308,
              'user_gender': 'Female',
              'name': 'PREETI GOEL',
              'user_mobile_number': '8867236195',
              'user_dob': '1981-12-20',
              'user_blood': 'B+',
              'gotra': 'Goel',
              'state': 'Haryana',
              'no_of_family': 4,
              'verify_status': 'VERIFIED',
              'member_type': 'L',
              'area': 'HSR Layout',
              'status': 'active',
            },
            'image_url': [],
          }),
          200,
        );
      }

      if (path.endsWith('/fetch-web-family-member')) {
        expect(request.headers['Authorization'], 'Bearer test-jwt-token');
        return http.Response(jsonEncode({'data': familyMembers}), 200);
      }

      if (path.endsWith('/create-family-member')) {
        expect(request.method, 'POST');
        expect(request.headers['Authorization'], 'Bearer test-jwt-token');
        createdFamilyPayload =
            Map<String, dynamic>.from(jsonDecode(request.body) as Map);
        final subList = createdFamilyPayload!['userfamily_sub_data'] as List;
        for (var i = 0; i < subList.length; i++) {
          final item = Map<String, dynamic>.from(subList[i] as Map);
          familyMembers.add({'id': 4000 + i, 'user_id': 2000, ...item});
        }
        return http.Response(
          jsonEncode({'code': 200, 'message': 'Family members saved'}),
          200,
        );
      }

      if (path.endsWith('/update-web-family-member/3465')) {
        expect(request.method, 'PUT');
        expect(request.headers['Authorization'], 'Bearer test-jwt-token');
        updatedFamilyPayload =
            Map<String, dynamic>.from(jsonDecode(request.body) as Map);
        familyMembers[0] = {
          ...familyMembers[0],
          ...updatedFamilyPayload!,
        };
        return http.Response(
          jsonEncode({'code': 200, 'message': 'Family member updated'}),
          200,
        );
      }

      return http.Response('{"message":"Not found"}', 404);
    });

    final apiService = ApiService(client: mockClient);
    final sessionService = SessionService(
      deviceIdProvider: () async => 'test-device-123',
    );

    await tester.pumpWidget(
      AgrawalSamajApp(
        apiService: apiService,
        sessionService: sessionService,
        splashDuration: const Duration(milliseconds: 50),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    // Login flow: must accept Privacy Policy & Terms before proceeding.
    await tester.enterText(find.byKey(const Key('mobile_input')), '8867236195');
    await tester.tap(find.byKey(const Key('send_otp_button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Please accept the Privacy Policy and Terms & Conditions to continue.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('accept_policies_checkbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send_otp_button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('otp_input')), '9999');
    await tester.ensureVisible(find.byKey(const Key('verify_login_button')));
    await tester.tap(find.byKey(const Key('verify_login_button')));
    await tester.pumpAndSettle();
    expect(loginCalled, isFalse);

    await tester.enterText(find.byKey(const Key('otp_input')), '4503');
    await tester.ensureVisible(find.byKey(const Key('verify_login_button')));
    await tester.tap(find.byKey(const Key('verify_login_button')));
    await tester.pumpAndSettle();
    expect(loginCalled, isTrue);

    // Profile fetch triggered via IndexedStack ProfileScreen init
    expect(profileFetched, isTrue);

    // Event booking button checks
    expect(
      tester.widget<ElevatedButton>(find.byKey(const Key('event_action_21'))).onPressed,
      isNull,
    );

    final event26ButtonFinder = find.byKey(const Key('event_action_26'));
    await tester.scrollUntilVisible(
      event26ButtonFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(event26ButtonFinder);
    await tester.pumpAndSettle();
    await tester.tap(event26ButtonFinder);
    await tester.pumpAndSettle();
    expect(postedEventIds, ['26']);
    expect(tester.widget<ElevatedButton>(event26ButtonFinder).onPressed, isNull);

    // Committee tabs
    await tester.tap(find.text('Committee'));
    await tester.pumpAndSettle();
    expect(find.text('MAHAVEER AGGARWAL'), findsOneWidget);

    await tester.tap(find.text('Yuva'));
    await tester.pumpAndSettle();
    expect(find.text('KUNAL GOEL'), findsOneWidget);

    await tester.tap(find.text('Mahila'));
    await tester.pumpAndSettle();
    expect(find.text('MEERA AGARWAL'), findsOneWidget);

    // Family screen: list, multi-add (+1 -> 4 + 2 = 6), and edit
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    expect(find.text('VIJAY GOEL'), findsOneWidget);

    // Edit existing member 3465
    await tester.tap(find.byKey(const Key('edit_family_3465')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('family_name_0')), 'VIJAY KUMAR GOEL');
    await tester.tap(find.byKey(const Key('update_family_btn')));
    await tester.pumpAndSettle();

    expect(updatedFamilyPayload?['family_member_name'], 'VIJAY KUMAR GOEL');
    expect(find.text('VIJAY KUMAR GOEL'), findsOneWidget);

    // Wait for SnackBar to auto-dismiss before tapping the bottom-right FAB.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Add 2 new family members in a single creation
    await tester.tap(find.byKey(const Key('add_family_fab')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('family_name_0')), 'AARAV GOEL');
    await tester.enterText(find.byKey(const Key('family_relation_0')), 'Son');

    await tester.ensureVisible(find.byKey(const Key('add_another_family_btn')));
    await tester.tap(find.byKey(const Key('add_another_family_btn')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('family_name_1')));
    await tester.enterText(find.byKey(const Key('family_name_1')), 'ANANYA GOEL');
    await tester.enterText(find.byKey(const Key('family_relation_1')), 'Daughter');

    await tester.ensureVisible(find.byKey(const Key('submit_family_btn')));
    await tester.tap(find.byKey(const Key('submit_family_btn')));
    await tester.pumpAndSettle();

    expect(createdFamilyPayload, isNotNull);
    expect(createdFamilyPayload!['no_of_family'], '6'); // 4 + 2 new members
    expect(createdFamilyPayload!['no_of_new_family'], '2');
    expect((createdFamilyPayload!['userfamily_sub_data'] as List).length, 2);
    expect(find.text('AARAV GOEL'), findsOneWidget);

    // About & Profile tabs
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('7892635602'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Haryana'), findsOneWidget);
  });

  test('SessionService reads native Android ID when available', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('com.example.asamaj/device_info');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getAndroidId') return '9774d56d682e549c';
      return null;
    });

    final sessionService = SessionService();
    final id = await sessionService.getDeviceId();
    expect(id, '9774d56d682e549c');

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });
}
