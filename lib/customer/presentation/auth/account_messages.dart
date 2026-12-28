import '../../domain/customer_accounts.dart';

String describeAccountFailure(Object error) => switch (error) {
  AccountException(:final failure) => switch (failure) {
    AccountFailure.emailTaken => 'هذا البريد مسجّل من قبل، سجّل الدخول به',
    AccountFailure.emailInvalid => 'عنوان البريد الإلكتروني غير صالح',
    AccountFailure.weakPassword => 'كلمة المرور ضعيفة، اختر كلمة أقوى',
    AccountFailure.samePassword => 'كلمة المرور الجديدة مطابقة للحالية',
    AccountFailure.wrongCode => 'الرمز غير صحيح أو انتهت صلاحيته',
    AccountFailure.tooManyAttempts =>
      'محاولات كثيرة، يرجى الانتظار ثم المحاولة',
    AccountFailure.emailNotSent =>
      'تعذّر إرسال البريد إلى هذا العنوان، حاول لاحقاً',
    AccountFailure.serverError =>
      'حدث خطأ في الخادم ولم يكتمل الطلب، حاول لاحقاً',
  },
  _ => 'تعذّر الاتصال بالخادم، تحقق من الإنترنت وحاول مجدداً',
};
