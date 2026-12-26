import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';
import 'boraq_card.dart';
import 'boraq_day_button.dart';
import 'boraq_empty_state.dart';
import 'boraq_table.dart';

/// Card with a title, filters and a table, or a message when it is empty.
class BoraqListCard extends StatelessWidget {
  const BoraqListCard({
    super.key,
    required this.title,
    this.subtitle,
    this.day,
    this.filters = const [],
    required this.empty,
    required this.columns,
    required this.minWidth,
    required this.rows,
  });

  final String title;
  final String? subtitle;

  /// Shown under the title when the list covers one day.
  final BoraqDayButton? day;
  final List<Widget> filters;

  /// Shown when there are no [rows].
  final BoraqEmptyState empty;
  final List<BoraqTableColumn> columns;

  /// Below this the table scrolls sideways.
  final double minWidth;
  final List<BoraqTableRow> rows;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(11)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: BoraqSpacing.md,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BoraqSectionTitle(title: title, subtitle: subtitle),
                      ?day,
                    ],
                  ),
                  if (filters.isNotEmpty)
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: BoraqSpacing.sm,
                      runSpacing: BoraqSpacing.sm,
                      children: filters,
                    ),
                ],
              ),
            ),
            const Divider(),
            if (rows.isEmpty)
              empty
            else
              BoraqTable(minWidth: minWidth, columns: columns, rows: rows),
          ],
        ),
      ),
    );
  }
}

/// One line of text in a table cell, with an optional quieter line below.
class BoraqCell extends StatelessWidget {
  const BoraqCell(this.text, {super.key, this.detail, this.style});

  final String text;
  final String? detail;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style ?? BoraqText.labelLg.on(BoraqColors.onSurface),
        ),
        if (detail != null)
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
          ),
      ],
    );
  }
}
