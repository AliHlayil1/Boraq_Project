import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

class BoraqTableColumn {
  const BoraqTableColumn(this.heading, {required this.flex});

  final String heading;
  final int flex;
}

class BoraqTableRow {
  const BoraqTableRow({required this.key, required this.cells});

  final LocalKey key;

  /// One widget per column, in column order.
  final List<Widget> cells;
}

/// Table with proportional columns that scrolls sideways below [minWidth].
class BoraqTable extends StatelessWidget {
  const BoraqTable({
    super.key,
    required this.columns,
    required this.rows,
    required this.minWidth,
  });

  final List<BoraqTableColumn> columns;
  final List<BoraqTableRow> rows;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: math.max(constraints.maxWidth, minWidth),
          child: Column(
            children: [
              ColoredBox(
                color: BoraqColors.surfaceContainerLow,
                child: _TableLine(
                  columns: columns,
                  verticalPadding: 12,
                  cells: [
                    for (final column in columns)
                      Text(
                        column.heading,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BoraqText.labelMd.on(
                          BoraqColors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              for (final row in rows) ...[
                const Divider(),
                _HoverRow(
                  key: row.key,
                  child: _TableLine(
                    columns: columns,
                    verticalPadding: 14,
                    cells: row.cells,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Lays out one table line so headings and values share column widths.
class _TableLine extends StatelessWidget {
  const _TableLine({
    required this.columns,
    required this.cells,
    required this.verticalPadding,
  });

  final List<BoraqTableColumn> columns;
  final List<Widget> cells;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: verticalPadding),
      child: Row(
        children: [
          for (final (index, cell) in cells.indexed)
            Expanded(
              flex: columns[index].flex,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: cell,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HoverRow extends StatefulWidget {
  const _HoverRow({super.key, required this.child});

  final Widget child;

  @override
  State<_HoverRow> createState() => _HoverRowState();
}

class _HoverRowState extends State<_HoverRow> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: BoraqMotion.stateChange,
        color: _isHovered
            ? BoraqColors.surfaceContainerLow
            : BoraqColors.surface,
        child: widget.child,
      ),
    );
  }
}
