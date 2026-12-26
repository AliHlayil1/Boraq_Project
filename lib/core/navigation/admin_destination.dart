import 'package:material_ui/material_ui.dart';

/// Company admin screens, in sidebar order.
enum AdminDestination {
  dashboard('لوحة التحكم', Icons.dashboard_outlined),
  trips('الرحلات', Icons.route_outlined, title: 'إدارة الرحلات'),
  bookings(
    'الحجوزات',
    Icons.confirmation_number_outlined,
    title: 'إدارة الحجوزات',
  ),
  passengers('المسافرون', Icons.groups_outlined, title: 'إدارة المسافرين'),
  buses('الحافلات', Icons.directions_bus_outlined, title: 'إدارة الحافلات'),
  drivers('السائقون', Icons.badge_outlined, title: 'إدارة السائقين'),
  employees('الموظفون', Icons.manage_accounts_outlined),
  payments('المدفوعات', Icons.payments_outlined, title: 'إدارة المدفوعات'),
  expenses('المصاريف', Icons.receipt_long_outlined),
  reports('التقارير', Icons.bar_chart_outlined),
  notifications('الإشعارات', Icons.notifications_outlined),
  settings('الإعدادات', Icons.settings_outlined);

  const AdminDestination(this.label, this.icon, {String? title})
    : title = title ?? label;

  final String label;
  final IconData icon;

  /// The heading of the screen itself.
  final String title;

  String get path => '/$name';
}
