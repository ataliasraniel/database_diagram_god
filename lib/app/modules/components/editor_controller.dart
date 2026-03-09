import 'package:flutter/material.dart';

class EditorController extends TextEditingController {
  EditorController({super.text});

  @override
  set value(TextEditingValue newValue) {
    super.value = _processInput(value, newValue);
  }

  TextEditingValue _processInput(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (oldValue.text == newValue.text) return newValue;

    final int cursorPosition = newValue.selection.baseOffset;
    if (cursorPosition == -1) return newValue;

    // Detect if single char was added (a normal keystroke)
    if (newValue.text.length - oldValue.text.length == 1 &&
        cursorPosition > 0) {
      final charAdded = newValue.text[cursorPosition - 1];

      if (charAdded == '{') {
        final newText = newValue.text.replaceRange(
          cursorPosition,
          cursorPosition,
          '}',
        );
        return newValue.copyWith(
          text: newText,
          selection: TextSelection.collapsed(offset: cursorPosition),
        );
      } else if (charAdded == '(') {
        final newText = newValue.text.replaceRange(
          cursorPosition,
          cursorPosition,
          ')',
        );
        return newValue.copyWith(
          text: newText,
          selection: TextSelection.collapsed(offset: cursorPosition),
        );
      } else if (charAdded == '[') {
        final newText = newValue.text.replaceRange(
          cursorPosition,
          cursorPosition,
          ']',
        );
        return newValue.copyWith(
          text: newText,
          selection: TextSelection.collapsed(offset: cursorPosition),
        );
      } else if (charAdded == '"') {
        // Simple quote auto-close
        final newText = newValue.text.replaceRange(
          cursorPosition,
          cursorPosition,
          '"',
        );
        return newValue.copyWith(
          text: newText,
          selection: TextSelection.collapsed(offset: cursorPosition),
        );
      } else if (charAdded == '\n') {
        // Smart indent logic
        final textBeforeNewline = newValue.text.substring(
          0,
          cursorPosition - 1,
        );
        final lastLineStart = textBeforeNewline.lastIndexOf('\n') + 1;
        final lastLine = textBeforeNewline.substring(lastLineStart);

        int leadingSpaces = 0;
        for (int i = 0; i < lastLine.length; i++) {
          if (lastLine[i] == ' ') {
            leadingSpaces++;
          } else {
            break;
          }
        }

        String indent = ' ' * leadingSpaces;
        if (lastLine.trimRight().endsWith('{')) {
          indent += '  '; // Add indentation level
        }

        if (indent.isNotEmpty) {
          // If the user pressed enter between '{' and '}', format like standard IDEs
          if (cursorPosition < newValue.text.length &&
              newValue.text[cursorPosition] == '}') {
            final additionalNewlineAndIndent = '\n${' ' * leadingSpaces}';
            final newTextWithClose = newValue.text.replaceRange(
              cursorPosition,
              cursorPosition,
              indent + additionalNewlineAndIndent,
            );
            return newValue.copyWith(
              text: newTextWithClose,
              selection: TextSelection.collapsed(
                offset: cursorPosition + indent.length,
              ),
            );
          } else {
            final newText = newValue.text.replaceRange(
              cursorPosition,
              cursorPosition,
              indent,
            );
            return newValue.copyWith(
              text: newText,
              selection: TextSelection.collapsed(
                offset: cursorPosition + indent.length,
              ),
            );
          }
        }
      } else if (charAdded == ' ') {
        final textBeforeSpace = newValue.text.substring(0, cursorPosition - 1);
        final lastWordMatch = RegExp(
          r'([@a-zA-Z_>:-]+)$',
        ).firstMatch(textBeforeSpace);

        if (lastWordMatch != null) {
          final word = lastWordMatch.group(1)!.toLowerCase();
          final Map<String, String> snippets = {
            'str': 'varchar',
            'string': 'varchar',
            'txt': 'text',
            'num': 'int',
            'bool': 'boolean',
            'tstz': 'timestamptz',
            'ts': 'timestamp',
            'uid': 'uuid',
            'ref': 'Ref:',
            'fk': 'Ref:',
            '>': 'Ref:',
            '-r': 'Ref:',
            'pk': '@pk',
            '-p': '@pk',
            'nn': 'NOT NULL',
            'uq': 'UNIQUE',
            'ser': 'SERIAL',
            'ai': 'AUTO_INCREMENT',
            'def': 'DEFAULT',
            'chk': 'CHECK',
            'null': 'NULL',
            'tbl': 'Table name {\n  id int @pk\n}',
            'table': 'Table name {\n  id int @pk\n}',
          };

          bool insideTable = false;
          int lastOpenBracket = textBeforeSpace.lastIndexOf('{');
          int lastCloseBracket = textBeforeSpace.lastIndexOf('}');
          if (lastOpenBracket > lastCloseBracket) insideTable = true;

          bool isFirstWordInLine = false;
          final lineStart = textBeforeSpace.lastIndexOf('\n') + 1;
          final beforeWordInLine = textBeforeSpace
              .substring(
                lineStart,
                cursorPosition - 1 - lastWordMatch.group(1)!.length,
              )
              .trim();
          if (beforeWordInLine.isEmpty) isFirstWordInLine = true;

          // Context-aware snippet validation
          if (insideTable) {
            if (isFirstWordInLine) {
              return newValue; // First word in a table line is always a column name
            }
          } else {
            if (!isFirstWordInLine) {
              return newValue; // Outside a table, we only care about snippets at the start of a line (Table/Enum)
            }
          }

          if (snippets.containsKey(word)) {
            final expansion = snippets[word]!;

            // Further filter: don't allow column snippets outside and vice-versa
            bool isTableSnippet = word == 'tbl' || word == 'table';
            if (insideTable && isTableSnippet) {
              return newValue;
            }
            if (!insideTable && !isTableSnippet) {
              return newValue;
            }

            final startReplace =
                cursorPosition - 1 - lastWordMatch.group(1)!.length;

            // Check if it's a multiline snippet
            if (expansion.contains('\n')) {
              final newText = newValue.text.replaceRange(
                startReplace,
                cursorPosition,
                expansion,
              );
              // Set cursor inside the braces
              return newValue.copyWith(
                text: newText,
                selection: TextSelection.collapsed(
                  offset: startReplace + 11,
                ), // 'Table ' is 6 chars, 'name ' is 5.
              );
            } else {
              final newText = newValue.text.replaceRange(
                startReplace,
                cursorPosition,
                '$expansion ',
              );
              return newValue.copyWith(
                text: newText,
                selection: TextSelection.collapsed(
                  offset: startReplace + expansion.length + 1,
                ),
              );
            }
          }
        }
      }
    }

    return newValue;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    return _getSyntaxHighlighterSpan(text, style);
  }

  TextSpan _getSyntaxHighlighterSpan(String text, TextStyle? baseStyle) {
    if (text.isEmpty) return TextSpan(style: baseStyle, text: text);

    final List<TextSpan> spans = [];

    // Regex pattern for DDL / Code parsing highlighting
    // Matches comments, keywords, constraints, types, and generic identifiers in order of precedence.
    final pattern = RegExp(
      r'(?<comment>--.*)|(?<keyword>\b(?:Table|Enum|Ref)\b)|(?<constraint>(?:@pk|\b(?:UNIQUE|PRIMARY KEY|NOT NULL|FOREIGN KEY|REFERENCES|SERIAL|AUTO_INCREMENT|DEFAULT|CHECK|NULL)\b))|(?<type>\b(?:int|varchar|uuid|bool|boolean|text|timestamp|timestamptz|bigint|date|float|double)\b)|(?<identifier>\b[A-Za-z_][A-Za-z0-9_]*\b)',
      multiLine: false,
      caseSensitive: false,
    );

    int lastIndex = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > lastIndex) {
        spans.add(
          TextSpan(
            text: text.substring(lastIndex, match.start),
            style: baseStyle,
          ),
        );
      }

      TextStyle? spanStyle = baseStyle;

      if (match.namedGroup('comment') != null) {
        spanStyle = baseStyle?.copyWith(
          color: const Color(0xFF6272A4),
        ); // Azul Acinzentado/Fosco
      } else if (match.namedGroup('keyword') != null) {
        spanStyle = baseStyle?.copyWith(
          color: const Color(0xFFFF79C6),
          fontWeight: FontWeight.bold,
        ); // Rosa Vibrante
      } else if (match.namedGroup('constraint') != null) {
        spanStyle = baseStyle?.copyWith(
          color: const Color(0xFFFFB86C),
        ); // Laranja
      } else if (match.namedGroup('type') != null) {
        spanStyle = baseStyle?.copyWith(
          color: const Color(0xFF8BE9FD),
        ); // Ciano
      } else if (match.namedGroup('identifier') != null) {
        spanStyle = baseStyle?.copyWith(
          color: const Color(0xFF50FA7B),
        ); // Verde Lima
      }

      spans.add(TextSpan(text: match.group(0), style: spanStyle));
      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      spans.add(TextSpan(text: text.substring(lastIndex), style: baseStyle));
    }

    return TextSpan(children: spans, style: baseStyle);
  }
}
