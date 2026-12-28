import 'package:material_ui/material_ui.dart';

/// Company admin screens, in sidebar order.
enum AdminDestination {
  dashboard('لوحة التحكم', Icons.dashboard_outlined, isAdminOnly: true),
  trips('الرحلات', Icons.route_outlined, title: 'إدارة الرحلات'),
  bookings(
    'الحجوزات',
    Icons.confirmation_number_outlined,
    title: 'إدارة الحجوزات',
  ),
  passengers('المسافرون', Icons.groups_outlined, title: 'إدارة المسافرين'),
  buses('الحافلات', Icons.directions_bus_outlined, title: 'إدارة الحافلات'),
  drivers('السائقون', Icons.badge_outlined, title: 'إدارة السائقين'),
  employees(
    'الموظفون',
    Icons.manage_accounts_outlined,
    title: 'إدارة الموظفين',
    isAdminOnly: true,
  ),
  payments('المدفوعات', Icons.payments_outlined, title: 'إدارة المدفوعات'),
  expenses(
    'المصاريف',
    Icons.receipt_long_outlined,
    title: 'مصاريف الرحلات',
    isAdminOnly: true,
  ),
  reports('التقارير', Icons.bar_chart_outlined, isAdminOnly: true),
  notifications(
    'الإشعارات',
    Icons.notifications_outlined,
    title: 'مركز الإشعارات',
  ),
  settings('الإعدادات', Icons.settings_outlined, title: 'إعدادات الحساب');

  const AdminDestination(
    this.label,
    this.icon, {
    String? title,
    this.isAdminOnly = false,
  }) : title = title ?? label;

  final String label;
  final IconData icon;

  /// Whether employees have no access to it.
  final bool isAdminOnly;

  /// The heading of the screen itself.
  final String title;

  String get path => '/$name';
}
