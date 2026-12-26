import 'package:material_ui/material_ui.dart';

import '../../../core/theme/boraq_theme.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.initials, required this.size});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: BoraqColors.primary,
        shape: BoxShape.circle,
      ),
      child: ExcludeSemantics(
        child: Text(
          initials,
          style: BoraqText.titleMd.on(BoraqColors.onPrimary),
        ),
      ),
    );
  }
}
