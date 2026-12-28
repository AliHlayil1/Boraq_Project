import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';
import '../widgets/boraq_form_fields.dart';
import 'boraq_form_field.dart';

/// A labelled list to choose from. It is locked while its control is disabled.
class BoraqDropdownField<T> extends BoraqFormField<T, T> {
  BoraqDropdownField({
    super.key,
    required super.formControlName,
    super.formErrors,
    required String label,
    required List<T> options,
    required String Function(T option) labelOf,
  }) : super(
         builder: (field) {
           final value = field.value;
           return BoraqLabelled(
             label: label,
             child: DropdownButtonFormField<T>(
               initialValue: value,
               isExpanded: true,
               isDense: true,
               borderRadius: BoraqRadius.control,
               dropdownColor: BoraqColors.surface,
               icon: const Icon(Icons.expand_more, size: 18),
               style: BoraqText.bodyMd.on(BoraqColors.onSurface),
               hint: Text(
                 options.isEmpty ? 'لا توجد خيارات متاحة' : 'اختر من القائمة',
               ),
               decoration: InputDecoration(
                 errorText: field.errorText,
                 errorMaxLines: 2,
               ),
               items: [
                 // The saved value stays shown even when it can no longer be
                 // chosen.
                 for (final option in {?value, ...options})
                   DropdownMenuItem(
                     value: option,
                     child: Text(
                       labelOf(option),
                       maxLines: 1,
                       overflow: TextOverflow.ellipsis,
                     ),
                   ),
               ],
               onChanged: field.control.enabled ? field.didChange : null,
             ),
           );
         },
       );
}
