import 'dart:ui';
import 'column_model.dart';

class TableModel {
  String name;
  List<ColumnModel> columns;
  Offset position;
  Offset velocity;
  bool isDragging;

  double width;

  TableModel({
    required this.name,
    required this.columns,
    this.position = Offset.zero,
    this.velocity = Offset.zero,
    this.isDragging = false,
    this.width = 200,
  });
}
