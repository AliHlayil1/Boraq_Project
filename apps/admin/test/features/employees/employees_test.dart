import 'dart:convert';

import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_project/features/employees/data/repositories/demo_staff_repository.dart';
import 'package:boraq_project/features/employees/data/repositories/supabase_staff_repository.dart';
import 'package:boraq_project/features/employees/domain/entities/staff_member.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

import 'package:boraq_test_support/fake_auth_repository.dart';
import 'package:boraq_test_support/fake_supabase.dart';
import 'package:boraq_test_support/load_fonts.dart';
import 'package:boraq_test_support/pump_screen.dart';

import '../../support/test_app.dart';

class _TestStaff extends DemoStaffRepository {
  StaffRefusal? refusal;

  @override
  Future<void> createStaff(NewStaff staff) async {
    if (refusal case final refusal?) throw StaffRefusedException(refusal);
    return super.createStaff(staff);
  }
}

void main() {
  setUpAll(loadAppFonts);

  const newcomer = NewStaff(
    name: ' سمير ',
    phone: null,
    role: StaffRole.assistant,
    email: ' samir@example.com ',
    password: ' spaces count ',
  );
  Matcher refuses(StaffRefusal refusal) => throwsA(
    isA<StaffRefusedException>().having((e) => e.refusal, 'refusal', refusal),
  );

  test('staff are read without admins and customers', () async {
    final server = FakeSupabase({
      'profiles': [
        {
          'id': '1',
          'full_name': 'سمير',
          'phone': null,
          'role': 'assistant',
          'is_active': false,
        },
      ],
    });
    final overview = await SupabaseStaffRepository(server.client).loadStaff();
    expect(overview.members.single.role, StaffRole.assistant);
    expect(overview.members.single.isActive, isFalse);
    expect(
      server.requestTo('profiles').url.queryParameters['role'],
      allOf(contains('employee'), contains('assistant')),
    );
  });

  test('accounts are created by the server function', () async {
    final server = FakeSupabase({
      'create-staff': {'id': 'new'},
    });
    final repository = SupabaseStaffRepository(server.client);
    await repository.createStaff(newcomer);
    expect(jsonDecode(server.requestTo('create-staff').body), {
      'full_name': 'سمير',
      'phone': null,
      'role': 'assistant',
      'email': 'samir@example.com',
      'password': ' spaces count ',
    });
    for (final (status, error, refusal) in [
      (409, 'email_taken', StaffRefusal.emailTaken),
      (400, 'weak_password', StaffRefusal.weakPassword),
      (400, 'invalid', StaffRefusal.invalidDetails),
      (403, 'not_allowed', StaffRefusal.notAllowed),
      (404, 'whatever', StaffRefusal.serviceMissing),
    ]) {
      server.answers['create-staff'] = FakeSupabase.error(status, {
        'error': error,
      });
      await expectLater(repository.createStaff(newcomer), refuses(refusal));
    }
    server.answers['create-staff'] = FakeSupabase.error(500, {
      'error': 'unavailable',
    });
    await expectLater(
      repository.createStaff(newcomer),
      throwsA(isA<FunctionException>()),
    );
  });

  test('an edit sends the details and explains a refusal', () async {
    final server = FakeSupabase({});
    final repository = SupabaseStaffRepository(server.client);
    const details = StaffDetails(name: ' ليلى ', phone: '1', isActive: false);
    await repository.updateStaff('1', details);
    expect(jsonDecode(server.requestTo('update_staff').body), {
      'p_user_id': '1',
      'p_full_name': 'ليلى',
      'p_phone': '1',
      'p_is_active': false,
    });
    server.answers['update_staff'] = FakeSupabase.error(400, {
      'code': 'P0001',
      'message': 'not_allowed',
    });
    await expectLater(
      repository.updateStaff('1', details),
      refuses(StaffRefusal.notAllowed),
    );
  });

  testWidgets('creates an account', (tester) async {
    final staff = _TestStaff();
    await tester.openScreen(testApp(staff: staff), 'الموظفون');
    await tester.tapKey('staff-filter-employee');
    expect(find.text('سامر حداد'), findsNothing);
    await tester.tapKey('add-staff');
    await tester.tapKey('submit-staff');
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(3));
    await tester.enter('staff-name', 'وائل درويش');
    await tester.enter('staff-email', 'wael');
    await tester.enter('staff-password', 'short');
    expect(find.text('أدخل بريداً إلكترونياً صحيحاً'), findsOneWidget);
    expect(find.text('استخدم 8 أحرف على الأقل'), findsOneWidget);
    await tester.enter('staff-email', 'wael@example.com');
    await tester.enter('staff-password', 'long enough');
    await tester.choose('staff-role', 'معاون:');
    staff.refusal = StaffRefusal.emailTaken;
    await tester.tapKey('submit-staff');
    expect(find.text('يوجد حساب آخر بهذا البريد الإلكتروني'), findsOneWidget);
    staff.refusal = null;
    await tester.tapKey('submit-staff');
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('وائل درويش'), findsOneWidget);
    expect(find.text('معاون'), findsNWidgets(4));
  });

  testWidgets('edits and deactivates an account', (tester) async {
    await tester.openScreen(testApp(), 'الموظفون');
    expect(find.text('متوقف'), findsOneWidget);
    await tester.tapKey('edit-staff-1');
    expect(find.byKey(const ValueKey('staff-email')), findsNothing);
    await tester.enter('staff-name', 'سمير شهاب');
    await tester.tapOn(find.byType(Switch));
    await tester.tapKey('submit-staff');
    expect(find.text('سمير شهاب'), findsOneWidget);
    expect(find.text('متوقف'), findsNWidgets(2));
  });

  testWidgets('employees see no admin-only screens', (tester) async {
    await tester.openScreen(
      testApp(
        auth: FakeAuthRepository(saved: staffSession(AdminRole.employee)),
      ),
      'الحجوزات',
    );
    for (final label in ['لوحة التحكم', 'الموظفون', 'المصاريف', 'التقارير']) {
      expect(find.text(label), findsNothing, reason: label);
    }
    // Nor by typing the address.
    await tester.binding.handlePushRoute('/employees');
    await tester.pumpAndSettle();
    expect(find.text('سجل الحسابات'), findsNothing);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('fits at ${width.toInt()}px', (tester) async {
      await tester.openScreen(testApp(), 'الموظفون', size: Size(width, 900));
      await tester.tapKey('add-staff');
      await tester.tapKey('submit-staff');
      expect(find.text('هذا الحقل مطلوب'), findsNWidgets(3));
    });
  }
}
