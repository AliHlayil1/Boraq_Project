import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_form_actions.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/presentation/booking_labels.dart';

/// Asks why [booking] is rejected. Closes with true once saved.
class RejectBookingDialog extends StatefulWidget {
  const RejectBookingDialog({
    super.key,
    required this.booking,
    required this.onSubmit,
  });

  final Booking booking;
  final Future<void> Function(String reason) onSubmit;

  @override
  State<RejectBookingDialog> createState() => _RejectBookingDialogState();
}

class _RejectBookingDialogState extends State<RejectBookingDialog>
    with FormSubmission<RejectBookingDialog> {
  final _form = FormGroup({
    'reason': FormControl<String>(validators: [Validators.required]),
  });

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => describeBookingFailure(error);

  Future<void> _submit() async {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    final reason = _form.control('reason').value as String;
    final isSaved = await submit(() => widget.onSubmit(reason));
    if (isSaved && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    return ReactiveForm(
      formGroup: _form,
      child: BoraqDialog(
        title: 'رفض الحجز ${BoraqFormat.ltr(booking.reference)}',
        onClose: isBusy ? null : () => Navigator.pop(context),
        maxWidth: 480,
        children: [
          Text(
            booking.isPaid
                ? 'تُحرَّر المقاعد ويُعاد المبلغ كاملاً: '
                      '${BoraqFormat.syp(booking.totalSyp)}.'
                : 'تُحرَّر مقاعد الحجز. لم يُدفع أي مبلغ.',
            style: BoraqText.bodyMd.on(BoraqColors.onSurface),
          ),
          BoraqLabelled(
            label: 'سبب الرفض (يظهر للعميل)',
            child: BoraqTextField<String>(
              key: const ValueKey('rejection-reason'),
              formControlName: 'reason',
              autofocus: true,
            ),
          ),
          BoraqFormActions(
            submitKey: const ValueKey('submit-rejection'),
            submitLabel: 'رفض الحجز',
            isBusy: isBusy,
            failure: failure,
            onSubmit: _submit,
            isDestructive: true,
          ),
        ],
      ),
    );
  }
}
