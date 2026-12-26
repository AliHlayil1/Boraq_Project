import 'package:material_ui/material_ui.dart';

import '../../../core/theme/boraq_theme.dart';

/// A phone page: a title bar over scrolling sections, refreshed by pulling.
class AssistantPage extends StatelessWidget {
  const AssistantPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.badge,
    this.onRefresh,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final Widget? badge;
  final RefreshCallback? onRefresh;

  /// Stays in reach under the scrolling sections.
  final Widget? bottom;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final list = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(BoraqSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.md,
        children: children,
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (subtitle case final subtitle?)
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
              ),
          ],
        ),
        actions: [
          if (badge case final badge?)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: BoraqSpacing.md),
              child: badge,
            ),
        ],
      ),
      body: switch (onRefresh) {
        null => list,
        final onRefresh => RefreshIndicator(onRefresh: onRefresh, child: list),
      },
      bottomNavigationBar: switch (bottom) {
        null => null,
        final bottom => DecoratedBox(
          decoration: const BoxDecoration(
            color: BoraqColors.surface,
            border: Border(top: BorderSide(color: BoraqColors.outlineVariant)),
          ),
          child: SafeArea(
            minimum: const EdgeInsets.all(BoraqSpacing.md),
            child: bottom,
          ),
        ),
      },
    );
  }
}
