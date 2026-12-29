import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';

/// Greeting, today's date and the primary action.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.userName,
    required this.date,
    required this.isDemo,
    required this.onAddTrip,
  });

  final String userName;
  final DateTime date;
  final bool isDemo;
  final VoidCallback onAddTrip;

  @override
  Widget build(BuildContext context) {
    return BoraqPageHeader(
      title: 'مرحباً، $userName',
      subtitle: 'إليك ملخص أداء شركتك ونشاطها اليوم.',
      isDemo: isDemo,
      actions: [
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: BoraqColors.surfaceContainerLow,
            borderRadius: BoraqRadius.control,
            border: Border.all(color: BoraqColors.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: BoraqSpacing.sm,
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: BoraqColors.secondary,
              ),
              Text(
                BoraqFormat.longDate(date),
                style: BoraqText.labelMd.on(BoraqColors.onSurface),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: onAddTrip,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('إضافة رحلة جديدة'),
          style: const ButtonStyle(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }
}
