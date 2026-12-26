import 'package:flutter/material.dart';

/// Column specification for the shared high-density [AdminDataTable].
class AdminColumn<T> {
  AdminColumn({
    required this.label,
    required this.cell,
    this.flex = 1,
    this.align = TextAlign.start,
  });

  final String label;
  final String Function(T row) cell;
  final int flex;
  final TextAlign align;
}

/// Compact desktop data table with optional multi-select checkboxes.
///
/// Used by all admin list pages so column density, alignment and horizontal
/// scrolling stay consistent.
class AdminDataTable<T> extends StatelessWidget {
  const AdminDataTable({
    super.key,
    required this.rows,
    required this.columns,
    this.idOf,
    this.selectedIds,
    this.onSelectionChanged,
    this.emptyMessage = '暂无数据',
    this.onRowTap,
    this.selectedRowColor,
    this.rowActions,
  });

  final List<T> rows;
  final List<AdminColumn<T>> columns;
  final String Function(T row)? idOf;
  final Set<String>? selectedIds;
  final ValueChanged<Set<String>>? onSelectionChanged;
  final String emptyMessage;
  final ValueChanged<T>? onRowTap;
  final Color? selectedRowColor;
  final Widget Function(T row)? rowActions;

  bool get _selectable => selectedIds != null && idOf != null && onSelectionChanged != null;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    if (rows.isEmpty) return GxkEmptyAdminTable(message: emptyMessage);
    final int totalFlex = columns.fold<int>(0, (int sum, AdminColumn<T> c) => sum + c.flex);
    final bool allSelected = _selectable && rows.every((T r) => selectedIds!.contains(idOf!(r)));
    final List<DataColumn> dataColumns = <DataColumn>[
      if (_selectable)
        DataColumn(
          label: Checkbox(
            value: allSelected,
            tristate: true,
            onChanged: (_) {
              final Set<String> next = Set<String>.from(selectedIds!);
              if (allSelected) {
                for (final T row in rows) {
                  next.remove(idOf!(row));
                }
              } else {
                for (final T row in rows) {
                  next.add(idOf!(row));
                }
              }
              onSelectionChanged!(next);
            },
          ),
        ),
      for (final AdminColumn<T> column in columns)
        DataColumn(
          label: SizedBox(
            width: 90.0 * column.flex,
            child: Text(
              column.label,
              textAlign: column.align,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      if (rowActions != null) const DataColumn(label: SizedBox(width: 130, child: Text('操作'))),
    ];

    final List<DataRow> dataRows = rows
        .map((T row) {
          final String? id = _selectable ? idOf!(row) : null;
          final String rowId = id ?? '';
          final bool isSelected = id != null && selectedIds!.contains(id);
          return DataRow(
            selected: isSelected,
            color: isSelected
                ? WidgetStatePropertyAll<Color>(
                    selectedRowColor ?? theme.colorScheme.primaryContainer,
                  )
                : null,
            cells: <DataCell>[
              if (_selectable)
                DataCell(
                  Checkbox(
                    value: isSelected,
                    onChanged: (_) {
                      final Set<String> next = Set<String>.from(selectedIds!);
                      if (isSelected) {
                        next.remove(rowId);
                      } else {
                        next.add(rowId);
                      }
                      onSelectionChanged!(next);
                    },
                  ),
                ),
              for (final AdminColumn<T> column in columns)
                DataCell(
                  SizedBox(
                    width: 90.0 * column.flex,
                    child: Text(
                      column.cell(row),
                      textAlign: column.align,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  onTap: onRowTap == null ? null : () => onRowTap!(row),
                ),
              if (rowActions != null) DataCell(rowActions!(row)),
            ],
          );
        })
        .toList(growable: false);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double minTotal =
            (totalFlex + (_selectable ? 1 : 0)) * 90.0 + (rowActions == null ? 0 : 130.0);
        final double width = constraints.maxWidth > minTotal ? constraints.maxWidth : minTotal;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: DataTable(
              headingRowHeight: 38,
              dataRowMinHeight: 36,
              dataRowMaxHeight: 44,
              horizontalMargin: 12,
              columnSpacing: 8,
              showCheckboxColumn: false,
              border: TableBorder(
                horizontalInside: BorderSide(color: theme.dividerColor),
                bottom: BorderSide(color: theme.dividerColor),
              ),
              columns: dataColumns,
              rows: dataRows,
            ),
          ),
        );
      },
    );
  }
}

/// Empty-state placeholder used when a table has no rows.
class GxkEmptyAdminTable extends StatelessWidget {
  const GxkEmptyAdminTable({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      height: 160,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.table_rows_outlined, size: 32, color: theme.colorScheme.outline),
          const SizedBox(height: 8),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
          ),
        ],
      ),
    );
  }
}
