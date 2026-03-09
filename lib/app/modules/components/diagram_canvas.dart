import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../home/controller.dart';
import '../../data/models/relation_model.dart';
import '../../data/models/table_model.dart';
import 'table_node.dart';

class DiagramCanvas extends GetView<HomeController> {
  final GlobalKey _canvasKey = GlobalKey();
  DiagramCanvas({super.key});

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      key: _canvasKey,
      transformationController: controller.transformationController,
      boundaryMargin: const EdgeInsets.all(5000),
      minScale: 0.1,
      maxScale: 2.0,
      constrained: false,
      onInteractionUpdate: (details) {
        // This is for zooming/panning, but we use GlobalKey for our drag
      },
      child: Container(
        width: 10000,
        height: 10000,
        decoration: const BoxDecoration(color: Color(0xFF000000)),
        child: Obx(() {
          return CustomPaint(
            painter: GridAndLinesPainter(
              tables: controller.tables,
              relations: controller.relations,
              hoveredTable: controller.hoveredTable.value,
              isDragging: controller.isDraggingConnection.value,
              sourceTable: controller.connectionSourceTable.value,
              sourceCol: controller.connectionSourceColumn.value,
              cursorPos: controller.connectionCursorPos.value,
              transformationController: controller.transformationController,
              canvasKey: _canvasKey,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var table in controller.tables)
                  Positioned(
                    left: table.position.dx,
                    top: table.position.dy,
                    child: GestureDetector(
                      onPanStart: (_) {
                        controller.onTableDragStart(table);
                      },
                      onPanUpdate: (details) {
                        controller.updateTablePosition(table, details.delta);
                      },
                      onPanEnd: (details) {
                        controller.onTableDragEnd(table);
                      },
                      child: _buildNodeWrapper(table),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildNodeWrapper(TableModel table) {
    return TableNode(table: table);
  }
}

class GridAndLinesPainter extends CustomPainter {
  final List<TableModel> tables;
  final List<RelationModel> relations;
  final String? hoveredTable;
  final bool isDragging;
  final String? sourceTable;
  final String? sourceCol;
  final Offset cursorPos;
  final TransformationController transformationController;
  final GlobalKey canvasKey;

  GridAndLinesPainter({
    required this.tables,
    required this.relations,
    this.hoveredTable,
    required this.isDragging,
    this.sourceTable,
    this.sourceCol,
    required this.cursorPos,
    required this.transformationController,
    required this.canvasKey,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Grid
    const double gridSize = 20.0;
    final gridPaint = Paint()
      ..color = const Color(0xFF1C1C1E)
      ..strokeWidth = 1.0;

    for (double i = 0; i < size.width; i += gridSize) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), gridPaint);
    }
    for (double i = 0; i < size.height; i += gridSize) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), gridPaint);
    }

    // 2. Draw Relations
    final normalLinkPaint = Paint()
      ..color = const Color(0xFF38383A)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final hoveredLinkPaint = Paint()
      ..color = const Color(0xFF0A84FF)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    for (var rel in relations) {
      final sourceTable = tables.firstWhereOrNull(
        (t) => t.name == rel.sourceTable,
      );
      final targetTable = tables.firstWhereOrNull(
        (t) => t.name == rel.targetTable,
      );

      if (sourceTable != null && targetTable != null) {
        bool isLinkHovered =
            hoveredTable == rel.sourceTable || hoveredTable == rel.targetTable;
        Paint currentPaint = isLinkHovered ? hoveredLinkPaint : normalLinkPaint;

        // Approximate heights for connecting points (Center of the table width, and approximate header height)
        // Since we don't know the exact pixel height dynamically here, we approximate
        // Table Width = 200, Header = roughly 40. Each row is ~25.
        final sourceIndex = sourceTable.columns.indexWhere(
          (c) => c.name == rel.sourceColumn,
        );
        final targetIndex = targetTable.columns.indexWhere(
          (c) => c.name == rel.targetColumn,
        );

        // Calculate exact center of the column.
        // Header (46) + Divider (1) + Vertical Padding (8) + half row (21) = 76
        double sourceYOffset = sourceIndex >= 0
            ? 76.0 + (sourceIndex * 42.0)
            : 23.0;
        double targetYOffset = targetIndex >= 0
            ? 76.0 + (targetIndex * 42.0)
            : 23.0;

        // Center on left or right boundaries
        bool sourceIsLeft = sourceTable.position.dx < targetTable.position.dx;

        final pt1 = Offset(
          sourceTable.position.dx + (sourceIsLeft ? sourceTable.width : 0),
          sourceTable.position.dy + sourceYOffset,
        );
        final pt2 = Offset(
          targetTable.position.dx + (sourceIsLeft ? 0 : targetTable.width),
          targetTable.position.dy + targetYOffset,
        );

        // Draw a cubic bezier curve to make it look node-based
        final controlPt1 = Offset(pt1.dx + (sourceIsLeft ? 100 : -100), pt1.dy);
        final controlPt2 = Offset(pt2.dx + (sourceIsLeft ? -100 : 100), pt2.dy);

        final path = Path()
          ..moveTo(pt1.dx, pt1.dy)
          ..cubicTo(
            controlPt1.dx,
            controlPt1.dy,
            controlPt2.dx,
            controlPt2.dy,
            pt2.dx,
            pt2.dy,
          );

        canvas.drawPath(path, currentPaint);

        // Draw connection dots
        final dotPaint = Paint()
          ..color = isLinkHovered
              ? const Color(0xFF0A84FF)
              : const Color(0xFF636366);
        canvas.drawCircle(pt1, 4.0, dotPaint);
        canvas.drawCircle(pt2, 4.0, dotPaint);
      }
    }

    // 3. Draw dragging connection
    if (isDragging && sourceTable != null && sourceCol != null) {
      final sTable = tables.firstWhereOrNull((t) => t.name == sourceTable);
      if (sTable != null) {
        final sourceIndex = sTable.columns.indexWhere(
          (c) => c.name == sourceCol,
        );
        double sourceYOffset = sourceIndex >= 0
            ? 76.0 + (sourceIndex * 42.0)
            : 23.0;

        // Convert global cursor pos to canvas pos
        final RenderBox? box =
            canvasKey.currentContext?.findRenderObject() as RenderBox?;
        Offset localPos = Offset.zero;
        if (box != null) {
          final offsetInWidget = box.globalToLocal(cursorPos);
          localPos = transformationController.toScene(offsetInWidget);
        }

        final pt1 = Offset(
          sTable.position.dx + sTable.width,
          sTable.position.dy + sourceYOffset,
        );
        final pt2 = localPos;

        final draftPaint = Paint()
          ..color = const Color(0xFF0A84FF).withAlpha(150)
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke;

        final path = Path()
          ..moveTo(pt1.dx, pt1.dy)
          ..lineTo(pt2.dx, pt2.dy);

        canvas.drawPath(path, draftPaint);
        canvas.drawCircle(pt1, 4.0, draftPaint);
        canvas.drawCircle(pt2, 4.0, draftPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true; // Re-renders on table drag / hovers
}
