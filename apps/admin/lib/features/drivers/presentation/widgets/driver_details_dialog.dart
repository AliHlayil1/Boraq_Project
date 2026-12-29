import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_fact.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';

import '../../domain/entities/driver.dart';
import 'driver_status_badge.dart';

class DriverDetailsDialog extends StatelessWidget {
  const DriverDetailsDialog({super.key, required this.driver});

  final Driver driver;

  @override
  Widget build(BuildContext context) {
    final license = driver.licenseNumber;
    return BoraqDialog(
      title: driver.name,
      badge: DriverStatusBadge(status: driver.status),
      onClose: () => Navigator.pop(context),
      maxWidth: 480,
      children: [
        BoraqFieldGrid(
          fields: [
            for (final (label, value) in [
              ('رقم الهاتف', BoraqFormat.ltr(driver.phone)),
              (
                'رقم رخصة القيادة',
                license == null ? 'غير مسجل' : BoraqFormat.ltr(license),
              ),
              (
                'الرحلات الجديدة',
                driver.isActive ? 'يمكن إسنادها إليه' : 'لا تُسند إليه',
              ),
            ])
              BoraqFact(
                label: label,
                value: value,
                style: BoraqText.labelLg.on(BoraqColors.onSurface),
              ),
          ],
        ),
      ],
    );
  }
}
