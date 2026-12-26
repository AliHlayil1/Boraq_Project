import 'package:material_ui/material_ui.dart';

import '../formatting/boraq_formatters.dart';
import '../theme/boraq_theme.dart';

/// The day a list shows; pressing it is meant to choose another one.
class BoraqDayButton extends StatelessWidget {
  const BoraqDayButton({super.key, required this.day, required this.onPressed});

  final DateTime day;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'اختيار يوم آخر',
      child: InkWell(
        onTap: onPressed,
        borderRadius: BoraqRadius.control,
        child: Text.rich(
          TextSpan(
            text: '${BoraqFormat.longDate(day)} • توقيت 24 ساعة ',
            children: const [
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(
                  Icons.edit_calendar_outlined,
                  size: 14,
                  color: BoraqColors.secondary,
                ),
              ),
            ],
          ),
          style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
        ),
      ),
    );
  }
}
