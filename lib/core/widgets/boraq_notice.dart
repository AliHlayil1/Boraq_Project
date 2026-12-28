import 'package:material_ui/material_ui.dart';

/// Replaces any message at the bottom of the screen with [text].
void showBoraqNotice(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
