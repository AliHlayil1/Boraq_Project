import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';
import 'package:boraq_test_support/load_fonts.dart';
import 'package:boraq_test_support/pump_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a new name shows everywhere at once', (tester) async {
    final auth = FakeAuthRepository();
    await tester.openScreen(testApp(auth: auth), 'الإعدادات');
    await tester.enter('profile-name', ' ');
    await tester.enter('profile-name', '');
    await tester.tapKey('save-profile');
    expect(find.text('هذا الحقل مطلوب'), findsOneWidget);

    await tester.enter('profile-name', ' سمر المنصور ');
    await tester.enter('profile-phone', ' ');
    await tester.tapKey('save-profile');
    expect(auth.savedProfile, (name: 'سمر المنصور', phone: null));
    // In the sidebar and the top bar; the field keeps what was typed.
    expect(find.text('سمر المنصور'), findsNWidgets(2));
    expect(find.text('تم حفظ بياناتك'), findsOneWidget);
  });

  testWidgets('a failed save keeps the old name', (tester) async {
    final auth = FakeAuthRepository()..saveFailure = StateError('offline');
    await tester.openScreen(testApp(auth: auth), 'الإعدادات');
    await tester.enter('profile-name', 'سمر');
    await tester.tapKey('save-profile');
    expect(find.textContaining('تعذّر حفظ بياناتك'), findsOneWidget);
    expect(find.text('أحمد المنصور'), findsNWidgets(2));
  });

  testWidgets('changing the password needs the current one', (tester) async {
    final auth = FakeAuthRepository();
    await tester.openScreen(testApp(auth: auth), 'الإعدادات');
    await tester.enter('password-current', 'wrong');
    await tester.enter('password-new', 'long enough');
    await tester.enter('password-repeated', 'something else');
    await tester.tapKey('save-password');
    expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
    await tester.enter('password-repeated', 'long enough');
    await tester.tapKey('save-password');
    expect(find.text('كلمة المرور الحالية غير صحيحة'), findsOneWidget);
    expect(auth.password, isNull);
    await tester.enter('password-current', 'correct');
    await tester.tapKey('save-password');
    expect(auth.password, 'long enough');
    expect(find.text('تم تغيير كلمة المرور'), findsOneWidget);
    expect(find.text('long enough'), findsNothing);
  });

  testWidgets('employees have settings too', (tester) async {
    await tester.openScreen(
      testApp(
        auth: FakeAuthRepository(saved: staffSession(AdminRole.employee)),
      ),
      'الإعدادات',
    );
    expect(find.text('إعدادات الحساب'), findsOneWidget);
    expect(find.text('غير مسجلة'), findsOneWidget);
  });

  // An overflow raises a FlutterError, which fails the test.
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('fits at ${width.toInt()}px', (tester) async {
      await tester.openScreen(testApp(), 'الإعدادات', size: Size(width, 900));
      expect(find.text('بياناتي'), findsOneWidget);
    });
  }
}
