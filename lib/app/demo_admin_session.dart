import '../core/session/admin_session.dart';

/// Stands in for the authenticated session until Supabase Auth is connected.
const demoAdminSession = AdminSession(
  companyName: 'شركة الشام للنقل البري',
  companyCity: 'دمشق',
  isCompanyActive: true,
  userName: 'أحمد المنصور',
  userInitials: 'أم',
  userRole: 'مدير الشركة',
  unreadNotifications: 4,
  latestNotifications: [
    AdminNotification(
      title: 'تم استلام حجز جديد #BRQ-9421',
      detail: 'منذ 5 دقائق • دمشق – حلب',
    ),
    AdminNotification(
      title: 'اكتمال مقاعد رحلة 14:30',
      detail: 'منذ 22 دقيقة • حمص – اللاذقية',
    ),
  ],
);
