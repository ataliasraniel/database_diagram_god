class ColumnModel {
  String name;
  String type;
  bool isPrimaryKey;
  List<String> constraints;

  ColumnModel({
    required this.name,
    required this.type,
    this.isPrimaryKey = false,
    this.constraints = const [],
  });
}
