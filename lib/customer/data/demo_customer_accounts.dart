import '../domain/customer_accounts.dart';

/// Accepts everything and sends nothing; the code is `123456`.
class DemoCustomerAccounts implements CustomerAccounts {
  static const code = '123456';

  @override
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async => true;

  @override
  Future<void> confirmEmail({
    required String email,
    required String code,
  }) async => _check(code);

  @override
  Future<void> resendConfirmation(String email) async {}

  @override
  Future<void> sendRecoveryCode(String email) async {}

  @override
  Future<void> verifyRecoveryCode({
    required String email,
    required String code,
  }) async => _check(code);

  @override
  Future<void> replacePassword(String password) async {}

  static void _check(String entered) {
    if (entered != code) {
      throw const AccountException(AccountFailure.wrongCode);
    }
  }
}
