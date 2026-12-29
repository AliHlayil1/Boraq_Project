import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';

import '../../domain/company.dart';

String companyStatusLabel(CompanyStatus status) => switch (status) {
  CompanyStatus.active => 'نشطة',
  CompanyStatus.stopping => 'الحجوزات متوقفة',
  CompanyStatus.inactive => 'متوقفة',
};

/// What must end before the company can be deactivated.
String describeOpenTrips(Company company) => [
  if (company.ongoingTrips > 0)
    '${BoraqFormat.trips(company.ongoingTrips)} قيد التنفيذ',
  if (company.bookedTrips > 0)
    '${BoraqFormat.trips(company.bookedTrips)} مجدولة عليها حجوزات',
].join('، و');

String describePlatformFailure(Object error) => switch (error) {
  PlatformRefusedException(:final refusal) => switch (refusal) {
    PlatformRefusal.notAllowed => 'لا يملك حسابك صلاحية تنفيذ هذا التغيير',
    PlatformRefusal.emailTaken => 'يوجد حساب آخر بهذا البريد الإلكتروني',
    PlatformRefusal.weakPassword => 'كلمة المرور ضعيفة، اختر كلمة أقوى',
    PlatformRefusal.invalidDetails =>
      'تحقق من اسم الشركة واسم المدير والبريد الإلكتروني',
    PlatformRefusal.serviceMissing =>
      'خدمة إنشاء الحسابات غير مفعّلة على الخادم بعد',
  },
  _ => 'تعذّر حفظ التغيير، يرجى المحاولة مجدداً',
};

class CompanyStatusBadge extends StatelessWidget {
  const CompanyStatusBadge(this.status, {super.key});

  final CompanyStatus status;

  @override
  Widget build(BuildContext context) => BoraqBadge(
    label: companyStatusLabel(status),
    tone: switch (status) {
      CompanyStatus.active => BoraqTone.success,
      CompanyStatus.stopping => BoraqTone.warning,
      CompanyStatus.inactive => BoraqTone.error,
    },
    showDot: true,
    verticalPadding: 4,
  );
}

class AccountStatusBadge extends StatelessWidget {
  const AccountStatusBadge({super.key, required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) => BoraqBadge(
    label: isActive ? 'نشط' : 'متوقف',
    tone: isActive ? BoraqTone.success : BoraqTone.error,
    showDot: true,
    verticalPadding: 4,
  );
}
