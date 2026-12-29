import 'package:boraq_project/app/boraq_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Steps shared by the screen tests.
extension BoraqTester on WidgetTester {
  /// Shows [app] at [size] and opens a screen by its name in the sidebar.
  Future<void> openScreen(
    BoraqApp app,
    String label, {
    Size size = const Size(1280, 1400),
  }) async {
    view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    await pumpWidget(app);
    await pumpAndSettle();
    await goTo(label);
  }

  Future<void> goTo(String label) async {
    final menu = find.byTooltip('فتح القائمة');
    if (menu.evaluate().isNotEmpty) {
      await tap(menu);
      await pumpAndSettle();
    }
    final item = find.text(label).first;
    await ensureVisible(item);
    await pumpAndSettle();
    await tap(item);
    await pumpAndSettle();
  }

  Future<void> tapOn(Finder target) async {
    await ensureVisible(target);
    await pumpAndSettle();
    await tap(target);
    await pumpAndSettle();
  }

  Future<void> tapKey(String key) => tapOn(find.byKey(ValueKey(key)));

  Future<void> enter(String key, String text) async {
    await enterText(find.byKey(ValueKey(key)), text);
    await pumpAndSettle();
  }

  /// Chooses [option] in the dropdown or menu opened by [key].
  Future<void> choose(String key, String option) async {
    await tapKey(key);
    await tap(find.textContaining(option).last);
    await pumpAndSettle();
  }
}

/// [text] inside the open dialog.
Finder inDialog(String text) => find.descendant(
  of: find.byType(Dialog).last,
  matching: find.textContaining(text),
);
