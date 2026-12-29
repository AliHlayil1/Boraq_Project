import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';

import '../../domain/company.dart';
import '../platform_providers.dart';
import 'admin_form_dialog.dart';
import 'company_form_dialog.dart';
import 'company_labels.dart';
import 'confirm_dialog.dart';

/// The dialogs that change companies and admins, opened from several screens.
class PlatformActions {
  PlatformActions(this._context, WidgetRef ref)
    : _platform = ref.read(platformProvider.notifier);

  final BuildContext _context;
  final PlatformController _platform;

  /// Shows [dialog], then [notice] when it saved.
  Future<void> _show(Widget dialog, String Function() notice) async {
    final isDone = await showDialog<bool>(
      context: _context,
      barrierDismissible: false,
      builder: (_) => dialog,
    );
    if (isDone == true && _context.mounted) {
      showBoraqNotice(_context, notice());
    }
  }

  Future<void> addCompany() => _show(
    CompanyFormDialog.create(onCreate: _platform.addCompany),
    () => 'تمت إضافة الشركة ومديرها',
  );

  Future<void> editCompany(Company company) => _show(
    CompanyFormDialog.edit(
      company: company,
      onSave: (details) => _platform.updateCompany(company.id, details),
    ),
    () => 'تم حفظ بيانات الشركة',
  );

  Future<void> addAdmin(List<Company> companies) => _show(
    AdminFormDialog(companies: companies, onCreate: _platform.addAdmin),
    () => 'تم إنشاء حساب المدير',
  );

  Future<void> deactivateCompany(Company company) {
    final isStopping = company.status == CompanyStatus.stopping;
    var isDeactivated = false;
    return _show(
      ConfirmDialog(
        title: '${isStopping ? 'إكمال إيقاف' : 'إيقاف'} ${company.name}',
        points: [
          if (!isStopping)
            'تتوقف الحجوزات الجديدة فوراً، من الزبائن ومن مكاتب الشركة، وتبقى '
                'الحجوزات الحالية كما هي.',
          if (company.hasOpenTrips) ...[
            'لدى الشركة ${describeOpenTrips(company)}، وعدد الحجوزات المفتوحة '
                '${BoraqFormat.number(company.openBookings)}.',
            'يواصل فريقها العمل حتى تنتهي هذه الرحلات أو تُلغى، ثم تعود إلى '
                'هنا لإكمال الإيقاف.',
          ] else
            'لا توجد رحلات قيد التنفيذ ولا حجوزات مفتوحة، لذلك يفقد كل فريق '
                'الشركة الوصول إلى التطبيقات فوراً.',
        ],
        confirmLabel: isStopping || !company.hasOpenTrips
            ? 'إيقاف الشركة'
            : 'إيقاف الحجوزات الجديدة',
        isDestructive: true,
        onConfirm: () async =>
            isDeactivated = await _platform.deactivateCompany(company.id),
      ),
      () => isDeactivated
          ? 'تم إيقاف الشركة'
          : 'الحجوزات الجديدة متوقفة، ولم تنتهِ رحلات الشركة بعد',
    );
  }

  Future<void> activateCompany(Company company) => _show(
    ConfirmDialog(
      title: 'تفعيل ${company.name}',
      points: [
        if (company.status == CompanyStatus.inactive)
          'يستعيد فريق الشركة الوصول إلى التطبيقات، ما عدا الحسابات الموقوفة.',
        'تُفتح الحجوزات الجديدة على رحلاتها من جديد.',
      ],
      confirmLabel: 'تفعيل الشركة',
      onConfirm: () => _platform.activateCompany(company.id),
    ),
    () => 'تم تفعيل الشركة',
  );

  /// [isLastActive] when the company would be left without an admin.
  Future<void> toggleAdmin(CompanyAdmin admin, {required bool isLastActive}) {
    final activates = !admin.isActive;
    return _show(
      ConfirmDialog(
        title: '${activates ? 'تفعيل' : 'إيقاف'} حساب ${admin.name}',
        points: [
          if (activates)
            'يستعيد المدير الوصول إلى بيانات ${admin.companyName}.'
          else ...[
            'يفقد المدير الوصول إلى بيانات ${admin.companyName} فوراً.',
            if (isLastActive)
              'لا يوجد مدير نشط آخر لهذه الشركة، ولن يستطيع أحد مراجعة '
                  'حجوزاتها أو إلغاء رحلاتها. أضف مديراً بديلاً أولاً.',
          ],
        ],
        confirmLabel: activates ? 'تفعيل الحساب' : 'إيقاف الحساب',
        isDestructive: !activates,
        onConfirm: () =>
            _platform.setAdminActive(admin.id, isActive: activates),
      ),
      () => activates ? 'تم تفعيل الحساب' : 'تم إيقاف الحساب',
    );
  }
}
