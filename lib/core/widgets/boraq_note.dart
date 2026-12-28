import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';
import 'boraq_badge.dart';

/// A tinted box with something the user should know, read out when it appears.
class BoraqNote extends StatelessWidget {
  const BoraqNote({
    super.key,
    required this.text,
    this.title,
    this.tone = BoraqTone.info,
    this.icon = Icons.info_outline,
  });

  final String? title;
  final String text;
  final BoraqTone tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: BoraqRadius.control,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: BoraqSpacing.sm,
          children: [
            Icon(icon, size: 20, color: tone.dot),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title case final title?)
                    Text(title, style: BoraqText.labelLg.on(tone.foreground)),
                  Text(text, style: BoraqText.bodySm.on(tone.foreground)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
