import 'package:boraq_super_admin/super_admin/domain/company.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';
import 'package:boraq_test_support/load_fonts.dart';
import 'package:boraq_test_support/pump_screen.dart';

import '../support/super_admin_app.dart';

void main() {
  setUpAll(loadAppFonts);

  Finder inRow(String id, String text) => find.descendant(
    of: find.byKey(ValueKey(id)),
    matching: find.textContaining(text),
  );

  Future<void> fillAdmin(WidgetTester tester) async {
    await tester.enter('admin-name', 'ليث قاسم');
    await tester.enter('admin-email', 'laith@example.com');
    await tester.enter('admin-password', 'long enough');
  }

  testWidgets('signing in opens the dashboard', (tester) async {
    final auth = FakeAuthRepository.signedOut()..account = superAdminSession;
    await tester.pumpWidget(superAdminApp(auth: auth));
    await tester.pumpAndSettle();
    expect(find.text('دخول المشرف العام'), findsOneWidget);
    await tester.enter('sign-in-email', 'super@example.com');
    await tester.enter('sign-in-password', 'correct');
    await tester.tapKey('sign-in-submit');
    expect(find.text('نشاط المنصة'), findsOneWidget);
  });

  testWidgets('the dashboard adds up the companies', (tester) async {
    await tester.openScreen(superAdminApp(), 'لوحة التحكم');
    // Buses, trips today and bookings this month.
    for (final total in ['80', '18', '805']) {
      expect(find.text(total), findsOneWidget, reason: total);
    }
    expect(
      find.text('النشطة 2 • حجوزاتها متوقفة 1 • المتوقفة 1'),
      findsOneWidget,
    );
    await tester.tapKey('open-company-2');
    expect(find.text('مدراء الشركة'), findsOneWidget);
    expect(find.text('مازن الحلبي'), findsOneWidget);
    expect(find.text('سامر العلي'), findsNothing);
  });

  testWidgets('companies are searched and filtered', (tester) async {
    await tester.openScreen(superAdminApp(), 'الشركات');
    await tester.enter('company-search', 'حلب');
    expect(find.text('شركة حلب إكسبرس'), findsOneWidget);
    expect(find.text('شركة الساحل الذهبي'), findsNothing);
    await tester.tapKey('company-filter-inactive');
    expect(find.text('لا توجد شركات مطابقة'), findsOneWidget);
    await tester.enter('company-search', '');
    expect(find.text('شركة النجم للسفر'), findsOneWidget);
    expect(inRow('company-4', 'لا يوجد مدير نشط'), findsOneWidget);
  });

  testWidgets('a company is added with its admin', (tester) async {
    final repository = TestPlatformRepository()
      ..refusal = PlatformRefusal.emailTaken;
    await tester.openScreen(superAdminApp(repository: repository), 'الشركات');
    await tester.tapKey('add-company');
    await tester.tapKey('submit-company');
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(4));
    await tester.enter('company-name', 'شركة قاسيون');
    await fillAdmin(tester);
    await tester.tapKey('submit-company');
    expect(find.text('يوجد حساب آخر بهذا البريد الإلكتروني'), findsOneWidget);
    repository.refusal = null;
    await tester.tapKey('submit-company');
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('شركة قاسيون'), findsOneWidget);
    expect(inRow('company-5', 'ليث قاسم'), findsOneWidget);
  });

  testWidgets('a company is edited', (tester) async {
    await tester.openScreen(superAdminApp(), 'الشركات');
    await tester.tapKey('edit-company-1');
    expect(find.byKey(const ValueKey('admin-email')), findsNothing);
    await tester.enter('company-name', 'شركة الشام الجديدة');
    await tester.tapKey('submit-company');
    expect(find.text('شركة الشام الجديدة'), findsOneWidget);
    // Editing leaves the status alone.
    expect(inRow('company-1', 'نشطة'), findsOneWidget);
  });

  testWidgets('booked trips keep a company in the stopping state', (
    tester,
  ) async {
    await tester.openScreen(superAdminApp(), 'الشركات');
    await tester.tapKey('deactivate-company-1');
    expect(
      inDialog('3 رحلات قيد التنفيذ، و11 رحلة مجدولة عليها حجوزات'),
      findsOneWidget,
    );
    expect(inDialog('96'), findsOneWidget);
    await tester.tapKey('confirm');
    expect(inRow('company-1', 'الحجوزات متوقفة'), findsOneWidget);
    expect(find.textContaining('ولم تنتهِ رحلات الشركة بعد'), findsOneWidget);

    // Its page says what is left, and opens the bookings again.
    await tester.tapKey('open-company-1');
    expect(find.textContaining('بقي قبل إكمال الإيقاف'), findsOneWidget);
    expect(find.text('إكمال الإيقاف'), findsOneWidget);
    await tester.tapKey('activate-company');
    await tester.tapKey('confirm');
    expect(find.textContaining('بقي قبل إكمال الإيقاف'), findsNothing);
  });

  testWidgets('a company without booked trips is deactivated', (tester) async {
    final repository = TestPlatformRepository();
    await repository.addCompany(
      const CompanyDetails(name: 'شركة جديدة', city: null, phone: null),
      const NewCompanyAdmin(name: 'x', phone: null, email: 'x', password: 'x'),
    );
    await tester.openScreen(superAdminApp(repository: repository), 'الشركات');
    await tester.tapKey('deactivate-company-5');
    expect(inDialog('يفقد كل فريق'), findsOneWidget);
    repository.refusal = PlatformRefusal.notAllowed;
    await tester.tapKey('confirm');
    expect(inDialog('لا يملك حسابك صلاحية'), findsOneWidget);
    repository.refusal = null;
    await tester.tapKey('confirm');
    expect(find.text('تم إيقاف الشركة'), findsOneWidget);
    await tester.tapKey('activate-company-5');
    await tester.tapKey('confirm');
    expect(inRow('company-5', 'نشطة'), findsOneWidget);
  });

  testWidgets('admins are added and deactivated', (tester) async {
    await tester.openScreen(superAdminApp(), 'مدراء الشركات');
    await tester.tapKey('toggle-admin-1');
    expect(inDialog('لا يوجد مدير نشط آخر'), findsOneWidget);
    await tester.tapKey('close-dialog');

    await tester.tapKey('add-admin');
    await fillAdmin(tester);
    await tester.tapKey('submit-admin');
    expect(find.text('هذا الحقل مطلوب'), findsOneWidget);
    await tester.choose('admin-company', 'شركة الشام');
    await tester.tapKey('submit-admin');
    expect(inRow('admin-5', 'شركة الشام'), findsOneWidget);

    // Now another admin is left.
    await tester.tapKey('toggle-admin-1');
    expect(inDialog('لا يوجد مدير نشط آخر'), findsNothing);
    await tester.tapKey('confirm');
    expect(inRow('admin-1', 'متوقف'), findsOneWidget);
    await tester.tapKey('admin-filter-active');
    expect(find.byKey(const ValueKey('admin-1')), findsNothing);
    await tester.enter('admin-search', 'laith');
    expect(find.text('ليث قاسم'), findsOneWidget);
    expect(find.text('مازن الحلبي'), findsNothing);
  });

  testWidgets('an admin is added from the company page', (tester) async {
    await tester.openScreen(superAdminApp(), 'الشركات');
    await tester.tapKey('open-company-3');
    await tester.tapKey('add-admin');
    await fillAdmin(tester);
    await tester.tapKey('submit-admin');
    expect(find.text('ليث قاسم'), findsOneWidget);
    await tester.tapKey('back-to-companies');
    expect(find.text('سجل الشركات'), findsOneWidget);
  });

  testWidgets('the profile is saved and the session ends', (tester) async {
    final auth = FakeAuthRepository(saved: superAdminSession);
    await tester.openScreen(superAdminApp(auth: auth), 'الملف الشخصي');
    await tester.enter('profile-name', 'طارق العلي');
    await tester.tapKey('save-profile');
    expect(auth.savedProfile?.name, 'طارق العلي');
    await tester.tapKey('sign-out');
    expect(find.text('دخول المشرف العام'), findsOneWidget);
  });

  testWidgets('failures can be retried', (tester) async {
    final repository = TestPlatformRepository()..isOffline = true;
    await tester.openScreen(superAdminApp(repository: repository), 'الشركات');
    expect(find.text('سجل الشركات'), findsNothing);
    repository.isOffline = false;
    await tester.tapOn(find.text('إعادة المحاولة'));
    expect(find.text('سجل الشركات'), findsOneWidget);
  });

  testWidgets('an empty platform and an unknown company', (tester) async {
    final repository = TestPlatformRepository()..isEmpty = true;
    await tester.openScreen(superAdminApp(repository: repository), 'الشركات');
    expect(find.text('لا توجد شركات بعد'), findsOneWidget);
    await tester.goTo('مدراء الشركات');
    expect(find.text('لا يوجد مدراء بعد'), findsOneWidget);
    await tester.binding.handlePushRoute('/companies/unknown');
    await tester.pumpAndSettle();
    expect(find.text('لم يُعثر على هذه الشركة'), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 1024.0, 1280.0]) {
    testWidgets('fits at ${width.toInt()}px', (tester) async {
      await tester.openScreen(
        superAdminApp(),
        'مدراء الشركات',
        size: Size(width, 900),
      );
      await tester.tapKey('add-admin');
      await tester.tapKey('submit-admin');
      await tester.tapKey('close-dialog');
      await tester.goTo('الشركات');
      await tester.tapKey('add-company');
      await tester.tapKey('submit-company');
      await tester.tapKey('close-dialog');
      await tester.tapKey('open-company-3');
      await tester.tapKey('deactivate-company');
      await tester.tapKey('close-dialog');
      await tester.goTo('الملف الشخصي');
      await tester.tapKey('sign-out');
      expect(find.text('دخول المشرف العام'), findsOneWidget);
    });
  }
}
