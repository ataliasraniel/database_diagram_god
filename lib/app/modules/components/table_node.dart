import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/models/table_model.dart';
import '../home/controller.dart';

class TableNode extends GetView<HomeController> {
  final TableModel table;

  const TableNode({super.key, required this.table});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isTableHovered = controller.hoveredTable.value == table.name;
      final isAnyTableHovered = controller.hoveredTable.value != null;

      final isRelatedTable =
          isAnyTableHovered &&
          controller.relations.any((rel) {
            if (rel.sourceTable == controller.hoveredTable.value &&
                rel.targetTable == table.name) {
              return true;
            }
            if (rel.targetTable == controller.hoveredTable.value &&
                rel.sourceTable == table.name) {
              return true;
            }
            return false;
          });

      // Se há hover na tela, mas a tabela NAO É a hoverada e NAO É uma tabela parent/child = Dim it.
      final double opacity =
          isAnyTableHovered && !isTableHovered && !isRelatedTable ? 0.4 : 1.0;

      return Opacity(
        opacity: opacity,
        child: MouseRegion(
          onEnter: (_) => controller.setHoverState(table: table.name),
          onExit: (_) => controller.setHoverState(table: null),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: table.width,
            decoration: BoxDecoration(
              color: isTableHovered
                  ? const Color(0xFF2C2C2E)
                  : (isRelatedTable
                        ? const Color(0xFF1C1C1E).withAlpha(255)
                        : const Color(0xFF1C1C1E).withAlpha(230)),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isTableHovered
                    ? const Color(0xFF0A84FF)
                    : (isRelatedTable
                          ? const Color(0xFF0A84FF).withAlpha(160)
                          : const Color(0xFF38383A)),
                width: isTableHovered ? 2.0 : (isRelatedTable ? 1.5 : 1.0),
              ),
              boxShadow: [
                if (isTableHovered || isRelatedTable)
                  BoxShadow(
                    color: isTableHovered
                        ? const Color(0x330A84FF)
                        : const Color(0x1A0A84FF),
                    blurRadius: isTableHovered ? 16 : 8,
                    spreadRadius: isTableHovered ? 4 : 2,
                  ),
                const BoxShadow(
                  color: Colors.black45,
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.table_chart_rounded,
                        size: 18,
                        color: isTableHovered
                            ? const Color(0xFF0A84FF)
                            : const Color(0xFFE5E5EA),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          table.name,
                          style: TextStyle(
                            color: isTableHovered
                                ? const Color(0xFF0A84FF)
                                : const Color(0xFFFFFFFF),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFF38383A)),
                if (table.columns.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Column(
                      children: table.columns.map((c) {
                        final isColHovered =
                            controller.hoveredColumn.value == c.name &&
                            isTableHovered;

                        final isRelatedField =
                            isAnyTableHovered &&
                            controller.relations.any((rel) {
                              bool isSourceHovered =
                                  rel.sourceTable ==
                                  controller.hoveredTable.value;
                              bool isTargetHovered =
                                  rel.targetTable ==
                                  controller.hoveredTable.value;
                              if (!isSourceHovered && !isTargetHovered) {
                                return false;
                              }

                              if (table.name == rel.sourceTable &&
                                  c.name == rel.sourceColumn) {
                                return true;
                              }
                              if (table.name == rel.targetTable &&
                                  c.name == rel.targetColumn) {
                                return true;
                              }
                              return false;
                            });

                        return MouseRegion(
                          onEnter: (_) => controller.setHoverState(
                            table: table.name,
                            column: c.name,
                          ),
                          onExit: (_) => controller.setHoverState(
                            table: table.name,
                            column: null,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            height: 42,
                            color: isColHovered
                                ? const Color(0xFF3A3A3C)
                                : (isRelatedField
                                      ? const Color(0x330A84FF)
                                      : Colors.transparent),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Row(
                                    children: [
                                      if (c.isPrimaryKey)
                                        const Padding(
                                          padding: EdgeInsets.only(right: 6),
                                          child: Icon(
                                            Icons.key_rounded,
                                            size: 14,
                                            color: Color(0xFFF2A33A),
                                          ),
                                        ),
                                      if (isRelatedField && !c.isPrimaryKey)
                                        const Padding(
                                          padding: EdgeInsets.only(right: 6),
                                          child: Icon(
                                            Icons.link_rounded,
                                            size: 14,
                                            color: Color(0xFF0A84FF),
                                          ),
                                        ),
                                      Flexible(
                                        // Prevents name overflow
                                        child: Text(
                                          c.name,
                                          style: TextStyle(
                                            color: isColHovered
                                                ? const Color(0xFFFFFFFF)
                                                : (isRelatedField
                                                      ? const Color(0xFF0A84FF)
                                                      : (c.isPrimaryKey
                                                            ? const Color(
                                                                0xFFFFFFFF,
                                                              )
                                                            : const Color(
                                                                0xFFAEAEC0,
                                                              ))),
                                            fontSize: 13,
                                            fontWeight:
                                                (c.isPrimaryKey ||
                                                    isRelatedField)
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            c.type.toUpperCase(),
                                            textAlign: TextAlign.right,
                                            style: TextStyle(
                                              color: isColHovered
                                                  ? const Color(0xFF8BE9FD)
                                                  : (isRelatedField
                                                        ? const Color(
                                                            0xFF64D2FF,
                                                          )
                                                        : const Color(
                                                            0xFF636366,
                                                          )),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (c.constraints.isNotEmpty)
                                            Text(
                                              c.constraints
                                                  .join(' ')
                                                  .toUpperCase(),
                                              textAlign: TextAlign.right,
                                              style: const TextStyle(
                                                color: Color(0xFF8E8E93),
                                                fontSize: 9,
                                                fontWeight: FontWeight.w400,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(width: 4),
                                      GestureDetector(
                                        onPanStart: (details) {
                                          controller.startConnectionDrag(
                                            table.name,
                                            c.name,
                                            details.globalPosition,
                                          );
                                        },
                                        onPanUpdate: (details) {
                                          controller.updateConnectionDrag(
                                            details.globalPosition,
                                          );
                                        },
                                        onPanEnd: (details) {
                                          controller.endConnectionDrag(
                                            controller.hoveredTable.value,
                                            controller.hoveredColumn.value,
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.radio_button_checked,
                                            size: 14,
                                            color: isColHovered
                                                ? const Color(0xFF0A84FF)
                                                : const Color(0xFF38383A),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                if (table.columns.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'No columns',
                      style: TextStyle(color: Color(0xFF636366), fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
