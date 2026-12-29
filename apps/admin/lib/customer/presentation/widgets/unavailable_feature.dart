import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_note.dart';

/// What the designs show and version 1 leaves out (SRS 1.5). The user asked on
/// 2026-12-27 that the app says so where people would look for it.
enum UnavailableFeature {
  liveTracking(
    'التتبع المباشر غير متاح حالياً',
    'لا يعرض التطبيق موقع الحافلة على الخريطة. تجد حالة الرحلة ومواعيدها في '
        'تفاصيل الحجز.',
  ),
  confirmedRefund(
    'استرداد المبلغ غير متاح عند إلغاء حجز مؤكد',
    'إذا وافقت الشركة على طلبك يُلغى الحجز دون إعادة المبلغ، كاملاً أو جزئياً.',
  ),
  realPayment(
    'الدفع الفعلي عبر ShamCash غير متاح حالياً',
    'هذه عملية دفع تجريبية: لن يُطلب رقم محفظتك ولن يُخصم أي مبلغ.',
  ),
  otherCurrencies(
    'الدفع بعملات أخرى غير متاح',
    'جميع الأسعار والمدفوعات بالليرة السورية فقط.',
  ),
  passengerTickets(
    'لا تتوفر تذكرة منفصلة لكل مسافر',
    'رمز واحد يشمل جميع مسافري الحجز، ويؤكد المساعد صعود كل مسافر على حدة.',
  ),
  passengerEditing(
    'تعديل بيانات المسافرين غير متاح بعد الحجز',
    'يمكنك تغيير المقعد فقط، إلى مقعد شاغر وقبل انطلاق الرحلة.',
  ),
  emailChange(
    'تغيير البريد الإلكتروني غير متاح حالياً',
    'يبقى حسابك مرتبطاً بالبريد الذي سجّلت به.',
  );

  const UnavailableFeature(this.title, this.message);

  final String title;
  final String message;
}

/// Says in place that [feature] is not available.
class UnavailableNote extends StatelessWidget {
  const UnavailableNote(this.feature, {super.key});

  final UnavailableFeature feature;

  @override
  Widget build(BuildContext context) => BoraqNote(
    title: feature.title,
    text: feature.message,
    tone: BoraqTone.warning,
  );
}

/// Answers a tap on something that is not available.
Future<void> showUnavailable(
  BuildContext context,
  UnavailableFeature feature,
) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.md,
        children: [
          const Icon(
            Icons.info_outline,
            size: 40,
            color: BoraqColors.secondary,
          ),
          Text(
            feature.title,
            textAlign: TextAlign.center,
            style: BoraqText.titleLg.on(BoraqColors.onSurface),
          ),
          Text(
            feature.message,
            textAlign: TextAlign.center,
            style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
          ),
          FilledButton(
            key: const ValueKey('close-unavailable'),
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    ),
  ),
);
