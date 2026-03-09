import 'package:collection/collection.dart';
import '../../data/models/table_model.dart';
import '../../data/models/column_model.dart';
import '../../data/models/relation_model.dart';

class ParseResult {
  final List<TableModel> tables;
  final List<RelationModel> relations;
  ParseResult(this.tables, this.relations);
}

class CodeGenerator {
  static String generate(
    List<TableModel> tables,
    List<RelationModel> relations,
  ) {
    final sb = StringBuffer();
    for (var t in tables) {
      sb.writeln('Table ${t.name} {');
      for (var c in t.columns) {
        String pk = c.isPrimaryKey ? ' @pk' : '';
        String constraints = c.constraints.isNotEmpty
            ? ' ${c.constraints.join(' ')}'
            : '';

        // Find relation for this column
        final rel = relations.firstWhereOrNull(
          (r) => r.sourceTable == t.name && r.sourceColumn == c.name,
        );
        String ref = rel != null
            ? ' Ref: ${rel.targetTable}.${rel.targetColumn}'
            : '';

        sb.writeln('  ${c.name} ${c.type}$pk$constraints$ref');
      }
      sb.writeln('}\n');
    }
    return sb.toString();
  }
}

class CodeParser {
  static final List<String> supportedConstraints = [
    'NOT NULL',
    'NULL',
    'PRIMARY KEY',
    'SERIAL',
    'AUTO_INCREMENT',
    'DEFAULT',
    'CHECK',
    'UNIQUE',
  ];

  static ParseResult parse(String code) {
    if (code.isEmpty) return ParseResult([], []);

    List<TableModel> tables = [];
    List<RelationModel> relations = [];
    final lines = code.split('\n');
    TableModel? currentTable;

    for (var line in lines) {
      line = line.trim();
      if (line.toLowerCase().startsWith('table ')) {
        final words = line.split(' ');
        if (words.length >= 2) {
          String tableName = words[1].replaceAll('{', '').trim();
          currentTable = TableModel(name: tableName, columns: []);
          tables.add(currentTable);
        }
      } else if (currentTable != null && line.isNotEmpty && line != '}') {
        final words = line.split(' ').where((w) => w.isNotEmpty).toList();
        if (words.length >= 2) {
          String colName = words[0].replaceAll(',', '');
          String colType = words[1].replaceAll(',', '');
          bool isPk =
              line.toLowerCase().contains('@pk') ||
              line.toLowerCase().contains('primary key');

          List<String> foundConstraints = [];
          String upperLine = line.toUpperCase();
          for (var constraint in supportedConstraints) {
            final regex = RegExp('\\b${RegExp.escape(constraint)}\\b');
            if (regex.hasMatch(upperLine)) {
              foundConstraints.add(constraint);
            }
          }

          currentTable.columns.add(
            ColumnModel(
              name: colName,
              type: colType,
              isPrimaryKey: isPk,
              constraints: foundConstraints,
            ),
          );

          // Check for Ref or REFERENCES
          final refIndex = words.indexWhere((w) => w.toLowerCase() == 'ref:');
          final sqlRefIndex = words.indexWhere(
            (w) => w.toLowerCase() == 'references',
          );

          if (refIndex != -1 && refIndex + 1 < words.length) {
            final parts = words[refIndex + 1].split('.');
            if (parts.length == 2) {
              relations.add(
                RelationModel(
                  sourceTable: currentTable.name,
                  sourceColumn: colName,
                  targetTable: parts[0],
                  targetColumn: parts[1],
                ),
              );
            }
          } else if (sqlRefIndex != -1 && sqlRefIndex + 1 < words.length) {
            // e.g. REFERENCES users(id) or REFERENCES users.id
            String target = words[sqlRefIndex + 1];
            if (target.contains('(')) {
              final parts = target.split('(');
              relations.add(
                RelationModel(
                  sourceTable: currentTable.name,
                  sourceColumn: colName,
                  targetTable: parts[0],
                  targetColumn: parts[1]
                      .replaceAll(')', '')
                      .replaceAll(',', ''),
                ),
              );
            } else if (target.contains('.')) {
              final parts = target.split('.');
              relations.add(
                RelationModel(
                  sourceTable: currentTable.name,
                  sourceColumn: colName,
                  targetTable: parts[0],
                  targetColumn: parts[1].replaceAll(',', ''),
                ),
              );
            }
          }
        } else if (line.toLowerCase().contains('primary key')) {
          final regex = RegExp(
            r'primary key\s*\(([^)]+)\)',
            caseSensitive: false,
          );
          final match = regex.firstMatch(line);
          if (match != null) {
            final cols = match
                .group(1)!
                .split(',')
                .map((c) => c.trim())
                .toList();
            for (var c in currentTable.columns) {
              if (cols.contains(c.name)) c.isPrimaryKey = true;
            }
          }
        } else if (line.toLowerCase().contains('foreign key') &&
            line.toLowerCase().contains('references')) {
          final fkRegex = RegExp(
            r'foreign key\s*\(([^)]+)\)\s*references\s*([^(.]+)(?:\.|\()([^)]+)\)?',
            caseSensitive: false,
          );
          final match = fkRegex.firstMatch(line);
          if (match != null) {
            final sCols = match
                .group(1)!
                .split(',')
                .map((s) => s.trim())
                .toList();
            final tTab = match.group(2)!.trim();
            final tCols = match
                .group(3)!
                .split(',')
                .map((t) => t.trim().replaceAll(')', ''))
                .toList();

            for (int i = 0; i < sCols.length && i < tCols.length; i++) {
              relations.add(
                RelationModel(
                  sourceTable: currentTable.name,
                  sourceColumn: sCols[i],
                  targetTable: tTab,
                  targetColumn: tCols[i],
                ),
              );
            }
          }
        }
      }
    }
    return ParseResult(tables, relations);
  }
}

class PostgresParser {
  static ParseResult parse(String ddl) {
    if (ddl.isEmpty) return ParseResult([], []);
    List<TableModel> tables = [];
    List<RelationModel> relations = [];
    final lines = ddl.split('\n');
    TableModel? currentTable;

    for (var line in lines) {
      line = line.trim();
      String lowerLine = line.toLowerCase();
      if (lowerLine.startsWith('create table')) {
        final words = line.split(RegExp(r'\s+'));
        if (words.length >= 3) {
          String tableName = words[2]
              .replaceAll('(', '')
              .replaceAll('public.', '')
              .replaceAll('"', '');
          currentTable = TableModel(name: tableName, columns: []);
          tables.add(currentTable);
        }
      } else if (currentTable != null &&
          line.isNotEmpty &&
          !line.startsWith(');')) {
        final words = line
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .toList();
        if (words.length >= 2) {
          String colName = words[0].replaceAll('"', '');
          String colType = words[1]
              .replaceAll(',', '')
              .replaceAll('public.', '')
              .replaceAll('"', '');

          if (!colName.toLowerCase().startsWith('constraint') &&
              !colName.toLowerCase().startsWith('primary') &&
              !colName.toLowerCase().startsWith('foreign')) {
            bool isPk = lowerLine.contains('primary key');
            List<String> foundConstraints = [];
            String upperLine = line.toUpperCase();
            for (var constraint in CodeParser.supportedConstraints) {
              final regex = RegExp('\\b${RegExp.escape(constraint)}\\b');
              if (regex.hasMatch(upperLine)) {
                foundConstraints.add(constraint);
              }
            }

            currentTable.columns.add(
              ColumnModel(
                name: colName,
                type: colType,
                isPrimaryKey: isPk,
                constraints: foundConstraints,
              ),
            );

            // Check inline foreign key e.g.: user_id INT REFERENCES users(id)
            int refIdx = words.indexWhere(
              (w) => w.toLowerCase() == 'references',
            );
            if (refIdx != -1 && refIdx + 1 < words.length) {
              String refTarget = words[refIdx + 1]
                  .replaceAll('public.', '')
                  .replaceAll('"', '');
              final refParts = refTarget.split('(');
              if (refParts.length == 2) {
                relations.add(
                  RelationModel(
                    sourceTable: currentTable.name,
                    sourceColumn: colName,
                    targetTable: refParts[0],
                    targetColumn: refParts[1]
                        .replaceAll(')', '')
                        .replaceAll(',', ''),
                  ),
                );
              }
            }
          } else if (lowerLine.contains('primary key')) {
            // Check for PRIMARY KEY (col1, col2)
            final pkRegex = RegExp(
              r'primary key\s*\(([^)]+)\)',
              caseSensitive: false,
            );
            final match = pkRegex.firstMatch(lowerLine);
            if (match != null) {
              final pkCols = match
                  .group(1)!
                  .split(',')
                  .map((c) => c.trim().replaceAll('"', ''))
                  .toList();
              for (var col in currentTable.columns) {
                if (pkCols.contains(col.name)) {
                  col.isPrimaryKey = true;
                }
              }
            } else if (currentTable.columns.isNotEmpty) {
              // Fallback for trailing comma primary key or other styles
              currentTable.columns.last.isPrimaryKey = true;
            }
          } else if (lowerLine.contains('foreign key') &&
              lowerLine.contains('references')) {
            // Check for block level foreign key e.g.: CONSTRAINT fk_name FOREIGN KEY (user_id) REFERENCES users(id)
            final fkRegex = RegExp(
              r'foreign key\s*\(([^)]+)\)\s*references\s*([^(]+)\(([^)]+)\)',
              caseSensitive: false,
            );
            final match = fkRegex.firstMatch(lowerLine);
            if (match != null) {
              String sourceColStr = match.group(1)!.trim().replaceAll('"', '');
              String targetTable = match
                  .group(2)!
                  .trim()
                  .replaceAll('"', '')
                  .replaceAll('public.', '');
              String targetColStr = match.group(3)!.trim().replaceAll('"', '');

              final sCols = sourceColStr
                  .split(',')
                  .map((s) => s.trim())
                  .toList();
              final tCols = targetColStr
                  .split(',')
                  .map((t) => t.trim())
                  .toList();

              for (int i = 0; i < sCols.length && i < tCols.length; i++) {
                relations.add(
                  RelationModel(
                    sourceTable: currentTable.name,
                    sourceColumn: sCols[i],
                    targetTable: targetTable,
                    targetColumn: tCols[i],
                  ),
                );
              }
            }
          }
        }
      }
    }
    return ParseResult(tables, relations);
  }
}
