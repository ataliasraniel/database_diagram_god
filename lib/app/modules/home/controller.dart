import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/table_model.dart';
import '../../data/models/relation_model.dart';
import '../../core/utils/parser.dart';
import '../components/editor_controller.dart';

class HomeController extends GetxController {
  final tables = <TableModel>[].obs;
  final relations = <RelationModel>[].obs;
  final codeController = EditorController();
  final editorFocusNode = FocusNode();
  final transformationController = TransformationController();

  final hoveredTable = Rx<String?>(null);
  final hoveredColumn = Rx<String?>(null);

  final isDraggingConnection = false.obs;
  final connectionSourceTable = Rx<String?>(null);
  final connectionSourceColumn = Rx<String?>(null);
  final connectionCursorPos = Rx<Offset>(Offset.zero);

  final showAutocomplete = false.obs;
  final autocompleteSuggestions = <String>[].obs;
  final autocompleteIndex = 0.obs;
  final autocompletePosition = Offset.zero.obs;
  final currentTypingWord = ''.obs;
  final autocompleteScrollController = ScrollController();

  void setHoverState({String? table, String? column}) {
    hoveredTable.value = table;
    hoveredColumn.value = column;
  }

  void startConnectionDrag(
    String tableName,
    String columnName,
    Offset startPos,
  ) {
    isDraggingConnection.value = true;
    connectionSourceTable.value = tableName;
    connectionSourceColumn.value = columnName;
    connectionCursorPos.value = startPos;
  }

  void updateConnectionDrag(Offset currentPos) {
    if (isDraggingConnection.value) {
      connectionCursorPos.value = currentPos;
    }
  }

  void endConnectionDrag(String? targetTable, String? targetColumn) {
    if (isDraggingConnection.value) {
      if (targetTable != null &&
          targetColumn != null &&
          connectionSourceTable.value != null &&
          connectionSourceColumn.value != null) {
        // Source should not be the same as target
        if (connectionSourceTable.value != targetTable ||
            connectionSourceColumn.value != targetColumn) {
          _addVisualRelation(
            connectionSourceTable.value!,
            connectionSourceColumn.value!,
            targetTable,
            targetColumn,
          );
        }
      }
      isDraggingConnection.value = false;
      connectionSourceTable.value = null;
      connectionSourceColumn.value = null;
    }
  }

  void _addVisualRelation(String sTab, String sCol, String tTab, String tCol) {
    // Check if relation already exists
    bool exists = relations.any(
      (r) =>
          r.sourceTable == sTab &&
          r.sourceColumn == sCol &&
          r.targetTable == tTab &&
          r.targetColumn == tCol,
    );
    if (exists) return;

    final text = codeController.text;
    final lines = text.split('\n');

    // Find the correct line to append Ref:
    bool tableFound = false;
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      final lowerLine = line.toLowerCase();
      if (lowerLine.startsWith('table $sTab') ||
          lowerLine.startsWith('table "$sTab"') ||
          lowerLine.startsWith('table ${sTab.toLowerCase()}')) {
        tableFound = true;
      }
      // Very simplistic check: line starts with column name
      if (tableFound) {
        final words = line.split(RegExp(r'\s+'));
        if (words.isNotEmpty &&
            words[0].replaceAll(',', '') == sCol &&
            !line.contains('Ref:')) {
          lines[i] = "${lines[i]} Ref: $tTab.$tCol";
          break;
        }
        if (line == '}') tableFound = false;
      }
    }

    codeController.text = lines.join('\n');
    onCodeChanged(codeController.text);
  }

  @override
  void onInit() {
    super.onInit();
    _focusOnOffset(const Offset(5000, 5000));
    codeController.addListener(_onCodeSelectionChanged);

    editorFocusNode.onKeyEvent = (node, event) {
      if (event is KeyDownEvent || event is KeyRepeatEvent) {
        if (event.logicalKey == LogicalKeyboardKey.space &&
            (HardwareKeyboard.instance.isControlPressed ||
                HardwareKeyboard.instance.isMetaPressed)) {
          _forceShowAllSuggestions();
          return KeyEventResult.handled;
        }

        if (showAutocomplete.value) {
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            if (autocompleteSuggestions.isNotEmpty) {
              autocompleteIndex.value =
                  (autocompleteIndex.value + 1) %
                  autocompleteSuggestions.length;
              _scrollToSelectedAutocomplete();
            }
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            if (autocompleteSuggestions.isNotEmpty) {
              autocompleteIndex.value =
                  (autocompleteIndex.value -
                      1 +
                      autocompleteSuggestions.length) %
                  autocompleteSuggestions.length;
              _scrollToSelectedAutocomplete();
            }
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.tab ||
              event.logicalKey == LogicalKeyboardKey.enter) {
            onAutocompleteAccept();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            showAutocomplete.value = false;
            return KeyEventResult.handled;
          }
        }
      }
      return KeyEventResult.ignored;
    };
  }

  void _scrollToSelectedAutocomplete() {
    if (autocompleteScrollController.hasClients) {
      double targetOffset = autocompleteIndex.value * 34.0;
      double currentPos = autocompleteScrollController.position.pixels;
      double viewport = autocompleteScrollController.position.viewportDimension;

      if (targetOffset < currentPos) {
        autocompleteScrollController.jumpTo(targetOffset);
      } else if (targetOffset + 34.0 > currentPos + viewport) {
        autocompleteScrollController.jumpTo(targetOffset + 34.0 - viewport);
      }
    }
  }

  void _forceShowAllSuggestions() {
    final text = codeController.text;
    final selection = codeController.selection;
    if (!selection.isValid || selection.baseOffset == -1) return;

    final cursor = selection.baseOffset;
    final textBeforeCursor = text.substring(0, cursor);

    bool insideTable = false;
    int lastOpenBracket = textBeforeCursor.lastIndexOf('{');
    int lastCloseBracket = textBeforeCursor.lastIndexOf('}');
    if (lastOpenBracket > lastCloseBracket) insideTable = true;

    List<String> pool = [];
    if (insideTable) {
      pool = [
        'int',
        'varchar',
        'boolean',
        'uuid',
        'text',
        'timestamp',
        'timestamptz',
        'bigint',
        'float',
        'double',
        'UNIQUE',
        'NOT NULL',
        'NULL',
        'PRIMARY KEY',
        'SERIAL',
        'AUTO_INCREMENT',
        'DEFAULT',
        'CHECK',
        '@pk',
        'Ref:',
      ];
      pool.addAll(tables.map((t) => 'Ref:${t.name}.'));
      for (var t in tables) {
        pool.addAll(t.columns.map((c) => 'Ref:${t.name}.${c.name}'));
      }
    } else {
      pool = ['Table', 'Enum'];
    }

    currentTypingWord.value = '';
    final lastWordMatch = RegExp(
      r'([@a-zA-Z_>:-]+)$',
    ).firstMatch(textBeforeCursor);
    if (lastWordMatch != null) {
      currentTypingWord.value = lastWordMatch.group(1)!;
    }

    bool isFirstWordInLine = false;
    final lineStart = textBeforeCursor.lastIndexOf('\n') + 1;
    final beforeWordInLine = textBeforeCursor
        .substring(lineStart, cursor - currentTypingWord.value.length)
        .trim();
    if (beforeWordInLine.isEmpty) isFirstWordInLine = true;

    if (insideTable) {
      if (isFirstWordInLine) {
        showAutocomplete.value = false;
        return;
      }
    } else {
      if (!isFirstWordInLine) {
        showAutocomplete.value = false;
        return;
      }
    }

    autocompleteSuggestions.value = pool;
    autocompleteIndex.value = 0;
    showAutocomplete.value = true;

    List<String> lines = textBeforeCursor.split('\n');
    int row = lines.length;
    int col = lines.last.length;
    autocompletePosition.value = Offset(
      (col - currentTypingWord.value.length) * 8.4,
      row * 21.0,
    );
  }

  void _onCodeSelectionChanged() {
    final text = codeController.text;
    final selection = codeController.selection;
    if (!selection.isValid || selection.baseOffset == -1) {
      showAutocomplete.value = false;
      return;
    }

    final cursor = selection.baseOffset;
    final textBeforeCursor = text.substring(0, cursor);
    final lastWordMatch = RegExp(
      r'([@a-zA-Z_>:-]+)$',
    ).firstMatch(textBeforeCursor);

    if (lastWordMatch != null) {
      final word = lastWordMatch.group(1)!;
      currentTypingWord.value = word;

      bool insideTable = false;
      int lastOpenBracket = textBeforeCursor.lastIndexOf('{');
      int lastCloseBracket = textBeforeCursor.lastIndexOf('}');
      if (lastOpenBracket > lastCloseBracket) {
        insideTable = true;
      }

      bool isFirstWordInLine = false;
      final lineStart = textBeforeCursor.lastIndexOf('\n') + 1;
      final beforeWordInLine = textBeforeCursor
          .substring(lineStart, cursor - word.length)
          .trim();
      if (beforeWordInLine.isEmpty) isFirstWordInLine = true;

      if (insideTable) {
        if (isFirstWordInLine) {
          showAutocomplete.value = false;
          return;
        }
      } else {
        if (!isFirstWordInLine) {
          showAutocomplete.value = false;
          return;
        }
      }

      List<String> pool = [];
      if (insideTable) {
        if (word.startsWith('Ref:')) {
          String relationPath = word.substring(4); // e.g. "users." or "users"
          if (relationPath.contains('.')) {
            // The user typed 'Ref:users.', let's suggest the columns of 'users'
            final parts = relationPath.split('.');
            final targetTableName = parts[0];
            final table = tables.firstWhereOrNull(
              (t) => t.name == targetTableName,
            );
            if (table != null) {
              pool = table.columns
                  .map((c) => 'Ref:$targetTableName.${c.name}')
                  .toList();
            }
          } else {
            // Suggest simply the table names to append the dot
            pool = tables.map((t) => 'Ref:${t.name}.').toList();
          }
        } else {
          pool = [
            'int',
            'varchar',
            'boolean',
            'uuid',
            'text',
            'timestamp',
            'timestamptz',
            'bigint',
            'float',
            'double',
            'UNIQUE',
            'NOT NULL',
            'NULL',
            'PRIMARY KEY',
            'SERIAL',
            'AUTO_INCREMENT',
            'DEFAULT',
            'CHECK',
            '@pk',
            'Ref:',
          ];
        }
      } else {
        pool = ['Table', 'Enum'];
      }

      final query = word.toLowerCase();

      var matches = pool.where((p) {
        String pLower = p.toLowerCase();
        int j = 0;
        for (int i = 0; i < query.length && j < pLower.length; i++) {
          int index = pLower.indexOf(query[i], j);
          if (index != -1) {
            j = index + 1;
          } else {
            return false;
          }
        }
        return true;
      }).toList();

      if (matches.isNotEmpty && matches.first.toLowerCase() != query) {
        autocompleteSuggestions.value = matches;
        autocompleteIndex.value = 0;
        showAutocomplete.value = true;

        List<String> lines = textBeforeCursor.split('\n');
        int row = lines.length;
        int col = lines.last.length;
        autocompletePosition.value = Offset(
          (col - word.length) * 8.4,
          row * 21.0,
        );
      } else {
        showAutocomplete.value = false;
      }
    } else {
      showAutocomplete.value = false;
    }
  }

  void onAutocompleteAccept() {
    if (!showAutocomplete.value || autocompleteSuggestions.isEmpty) return;

    final wordToReplace = currentTypingWord.value;
    final suggestion = autocompleteSuggestions[autocompleteIndex.value];

    final text = codeController.text;
    final cursor = codeController.selection.baseOffset;
    final startReplace = cursor - wordToReplace.length;

    String expansion = suggestion;
    if (suggestion == 'Table') {
      expansion = 'Table name {\n  id int @pk\n}';
    } else if (suggestion == 'Enum') {
      expansion = 'Enum name {\n  value1\n  value2\n}';
    }

    String newText;
    int newCursor;

    if (expansion.contains('\n')) {
      newText = text.replaceRange(startReplace, cursor, expansion);
      newCursor = startReplace + 6;
    } else {
      newText = text.replaceRange(startReplace, cursor, '$expansion ');
      newCursor = startReplace + expansion.length + 1;
    }

    codeController.text = newText;
    codeController.selection = TextSelection.collapsed(offset: newCursor);
    showAutocomplete.value = false;
  }

  @override
  void onClose() {
    codeController.dispose();
    editorFocusNode.dispose();
    autocompleteScrollController.dispose();
    transformationController.dispose();
    super.onClose();
  }

  void onCodeChanged(String code) {
    if (code.startsWith("import 'package:")) return;
    try {
      final parsed = CodeParser.parse(code);
      _mergeTables(parsed.tables);
      relations.value = parsed.relations;
    } catch (_) {}
  }

  void importPostgresDDL(String ddl) async {
    try {
      final parsed = PostgresParser.parse(ddl);
      _mergeTables(parsed.tables);
      relations.value = parsed.relations;

      codeController.text = CodeGenerator.generate(tables, relations);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_ddl', ddl);

      _calculateLayeredLayout();

      if (tables.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _focusOnOffset(tables.first.position);
        });
      }
    } catch (e) {
      debugPrint('Error parsing DDL: $e');
    }
  }

  Future<void> loadLastDDL() async {
    final prefs = await SharedPreferences.getInstance();
    final ddl = prefs.getString('last_ddl');
    if (ddl != null && ddl.isNotEmpty) {
      importPostgresDDL(ddl);
    } else {
      Get.snackbar(
        'Not Found',
        'No previously saved DDL found in local storage.',
        colorText: Colors.white,
      );
    }
  }

  void _focusOnOffset(Offset offset) {
    final matrix = Matrix4.translationValues(
      -(offset.dx - 100.0),
      -(offset.dy - 100.0),
      0.0,
    );
    transformationController.value = matrix;
  }

  void _mergeTables(List<TableModel> newTables) {
    for (int i = 0; i < newTables.length; i++) {
      final newTable = newTables[i];
      final existing = tables.firstWhereOrNull((t) => t.name == newTable.name);
      if (existing != null) {
        newTable.position = existing.position;
        newTable.width = existing.width;
      } else {
        newTable.position = const Offset(5000.0, 5000.0);
      }
    }
    _calculateTableWidths(newTables);
    tables.value = newTables;
    _calculateLayeredLayout();
  }

  void _calculateTableWidths(List<TableModel> tableList) {
    for (var table in tableList) {
      double minTotalWidth = 220.0;

      // Header: Padding(16) + Icon(24) + Space(8) + Text + Padding(16)
      // Bold title text usually takes ~11px per char
      double headerWidth =
          16.0 + 24.0 + 8.0 + (table.name.length * 11.0) + 16.0;
      if (headerWidth > minTotalWidth) minTotalWidth = headerWidth;

      // Columns
      // Content width = TotalWidth - paddingLeft(16) - middleGap(8) - paddingRight(16) = TotalWidth - 40
      for (var col in table.columns) {
        // Left part (Flex 3): 60% of content width
        // Icon(18) + Space(4) + Text
        double nameWidth =
            (col.isPrimaryKey ? 22.0 : 0) + (col.name.length * 9.0);
        double rowByLeft = (nameWidth / 0.6) + 40.0;

        // Right part (Flex 2): 40% of content width
        // ColumnText + Space(4) + SocketIconContainer(22)
        double typeTextWidth = (col.type.length * 8.5);
        double constTextWidth = 0;
        if (col.constraints.isNotEmpty) {
          constTextWidth = (col.constraints.join(' ').length * 7.0);
        }
        double rightTextMax = typeTextMax(typeTextWidth, constTextWidth);
        double rowByRight = ((rightTextMax + 4.0 + 22.0) / 0.4) + 40.0;

        if (rowByLeft > minTotalWidth) minTotalWidth = rowByLeft;
        if (rowByRight > minTotalWidth) minTotalWidth = rowByRight;
      }

      // Allow tables to grow up to 800px
      table.width = minTotalWidth.clamp(220.0, 800.0);
    }
  }

  double typeTextMax(double a, double b) => a > b ? a : b;

  void _calculateLayeredLayout() {
    if (tables.isEmpty) return;

    // Simulation parameters
    const int iterations = 100;
    const double attractionForce = 0.08;
    const double damping = 0.85;
    const double minPadding = 60.0;

    // Initial positions if not set
    for (var t in tables) {
      if (t.position == const Offset(5000.0, 5000.0)) {
        t.position = Offset(
          4500.0 + (tables.indexOf(t) % 6) * 400.0,
          4500.0 + (tables.indexOf(t) ~/ 6) * 500.0,
        );
      }
    }

    for (int i = 0; i < iterations; i++) {
      Map<String, Offset> forces = {for (var t in tables) t.name: Offset.zero};

      // 1. Box-based Repulsion (Collision Avoidance)
      for (int j = 0; j < tables.length; j++) {
        for (int k = j + 1; k < tables.length; k++) {
          final t1 = tables[j];
          final t2 = tables[k];

          double h1 = 60.0 + (t1.columns.length * 42.0);
          double h2 = 60.0 + (t2.columns.length * 42.0);

          final rect1 = Rect.fromLTWH(
            t1.position.dx,
            t1.position.dy,
            t1.width,
            h1,
          );
          final rect2 = Rect.fromLTWH(
            t2.position.dx,
            t2.position.dy,
            t2.width,
            h2,
          );

          // Inflate rects by padding to keep distance
          final paddedRect1 = rect1.inflate(minPadding);
          final paddedRect2 = rect2.inflate(minPadding);

          if (paddedRect1.overlaps(paddedRect2)) {
            final intersection = paddedRect1.intersect(paddedRect2);
            Offset diff = rect1.center - rect2.center;
            if (diff == Offset.zero) diff = const Offset(1, 1);

            // Push away based on overlap area/depth
            double forceMag =
                (intersection.width * intersection.height) / 500.0;
            Offset force = (diff / diff.distance) * forceMag.clamp(10.0, 150.0);

            forces[t1.name] = forces[t1.name]! + force;
            forces[t2.name] = forces[t2.name]! - force;
          }
        }
      }

      // 2. Attraction (Related nodes pull each other)
      for (var rel in relations) {
        final t1 = tables.firstWhereOrNull((t) => t.name == rel.sourceTable);
        final t2 = tables.firstWhereOrNull((t) => t.name == rel.targetTable);

        if (t1 != null && t2 != null && t1 != t2) {
          Offset diff = t1.position - t2.position;
          double dist = diff.distance;

          // Ideal distance based on widths
          double idealDist = (t1.width + t2.width) / 2 + 150.0;

          if (dist > idealDist) {
            Offset force = diff * attractionForce;
            // Limit max attraction to avoid erratic jumps
            if (force.distance > 80.0) force = (force / force.distance) * 80.0;

            forces[t1.name] = forces[t1.name]! - force;
            forces[t2.name] = forces[t2.name]! + force;
          }
        }
      }

      // 3. Apply forces
      for (var t in tables) {
        Offset f = forces[t.name]!;
        double maxMove = 60.0;
        if (f.distance > maxMove) f = (f / f.distance) * maxMove;

        t.position += f * damping;
      }
    }

    // 4. Hard Overlap Resolution Pass (Non-overlapping Guarantee)
    _resolveOverlaps();

    // Centering after simulation
    if (tables.isNotEmpty) {
      Offset avg = Offset.zero;
      for (var t in tables) avg += t.position;
      avg /= tables.length.toDouble();

      Offset offset = const Offset(5000, 5000) - avg;
      for (var t in tables) t.position += offset;
    }

    tables.refresh();
  }

  void _resolveOverlaps() {
    const int maxRounds = 5; // Multiple rounds to resolve chain collisions
    const double padding = 40.0;

    for (int round = 0; round < maxRounds; round++) {
      bool anyOverlap = false;

      for (int i = 0; i < tables.length; i++) {
        for (int j = i + 1; j < tables.length; j++) {
          final t1 = tables[i];
          final t2 = tables[j];

          double h1 = 60.0 + (t1.columns.length * 42.0);
          double h2 = 60.0 + (t2.columns.length * 42.0);

          final r1 = Rect.fromLTWH(
            t1.position.dx,
            t1.position.dy,
            t1.width,
            h1,
          ).inflate(padding);
          final r2 = Rect.fromLTWH(
            t2.position.dx,
            t2.position.dy,
            t2.width,
            h2,
          ).inflate(padding);

          if (r1.overlaps(r2)) {
            anyOverlap = true;
            final intersection = r1.intersect(r2);

            // Resolve along the axis of shallowest penetration
            if (intersection.width < intersection.height) {
              double dx = intersection.width / 2;
              if (t1.position.dx < t2.position.dx) {
                t1.position -= Offset(dx, 0);
                t2.position += Offset(dx, 0);
              } else {
                t1.position += Offset(dx, 0);
                t2.position -= Offset(dx, 0);
              }
            } else {
              double dy = intersection.height / 2;
              if (t1.position.dy < t2.position.dy) {
                t1.position -= Offset(0, dy);
                t2.position += Offset(0, dy);
              } else {
                t1.position += Offset(0, dy);
                t2.position -= Offset(0, dy);
              }
            }
          }
        }
      }
      if (!anyOverlap) break;
    }
  }

  void onTableDragStart(TableModel table) {
    // Kept to not break signature
  }

  void updateTablePosition(TableModel table, Offset delta) {
    table.position += delta;
    tables.refresh();
  }

  void onTableDragEnd(TableModel table) {
    // Snap optional
  }
}
