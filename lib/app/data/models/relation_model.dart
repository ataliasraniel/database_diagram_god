class RelationModel {
  String sourceTable;
  String sourceColumn;
  String targetTable;
  String targetColumn;
  String relationType;

  RelationModel({
    required this.sourceTable,
    required this.sourceColumn,
    required this.targetTable,
    required this.targetColumn,
    this.relationType = '1:N',
  });
}
