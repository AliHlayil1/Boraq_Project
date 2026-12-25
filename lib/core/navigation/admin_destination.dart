import 'package:material_ui/material_ui.dart';

/// Company admin screens, in sidebar order.
enum AdminDestination {
  dashboard('لوحة التحكم', Icons.dashboard_outlined),
  trips('الرحلات', Icons.route_outlined),
  bookings('الحجوزات', Icons.confirmation_number_outlined),
  passengers('المسافرون', Icons.groups_outlined),
  buses('الحافلات', Icons.directions_bus_outlined),
  drivers('السائقون', Icons.badge_outlined),
  employees('الموظفون', Icons.manage_accounts_outlined),
  payments('المدفوعات', Icons.payments_outlined),
  expenses('المصاريف', Icons.receipt_long_outlined),
  reports('التقارير', Icons.bar_chart_outlined),
  notifications('الإشعارات', Icons.notifications_outlined),
  settings('الإعدادات', Icons.settings_outlined);

  const AdminDestination(this.label, this.icon);

  final String label;
  final IconData icon;
}
