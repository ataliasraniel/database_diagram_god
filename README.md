# ⚡️ Database Diagram God

A high-performance, code-driven database modeling tool built with Flutter. Transform your DDL into beautiful, interactive diagrams and model your schema visually with real-time code synchronization.

---

## ✨ Key Features

### 🛠 Code-Driven Modeling
*   **Intelligent DDL Parser**: Support for specialized `Table` syntax and standard Postgres DDL.
*   **Advanced Editor**: Built-in editor with syntax highlighting, smart autocomplete (Ctrl+Space), and productivity snippets.
*   **Real-time Sync**: Change the code, see the diagram. Drag a connection, see the code update.

### 📐 Smart Visualization
*   **Force-Directed Layout**: High-level algorithm that groups related tables by "attraction" and prevents overlaps using geometric collision detection.
*   **Dynamic Sizing**: Blocks automatically scale based on table name length and column constraints. Support for up to 800px width.
*   **Node-Based Interface**: Smooth zoom and pan with `InteractiveViewer`.

### 🔗 Interaction & Relations
*   **Visual Drag & Drop**: Create relationships by dragging from a column's socket to another table.
*   **Smart Highlighting**: Hover over a column or table to see all related fields and connected lines highlighted.
*   **Bezier Connections**: High-precision line rendering with exact anchor points calculated for each table field.

---

## 🚀 Getting Started

1.  **Clone the Repo**:
    ```bash
    git clone https://github.com/ataliasraniel/database_diagram_god.git
    ```
2.  **Install Dependencies**:
    ```bash
    flutter pub get
    ```
3.  **Run the App**:
    ```bash
    flutter run -d chrome # Or your preferred platform
    ```

---

## ⌨️ Shortcuts & Editor Tips

*   **`Ctrl + Space`**: Force show autocomplete for Types, Constraints, and Table references.
*   **Snippets**:
    *   `tbl` or `table` -> Generates a new table block.
    *   `pk` -> Adds `@pk` (Primary Key).
    *   `nn` -> Adds `NOT NULL`.
    *   `ref` or `>` -> Starts a `Ref:` relation.
    *   `str`, `num`, `bool`, `uid` -> Shortcuts for common data types.

---

## 🏗 Tech Stack

*   **Framework**: [Flutter](https://flutter.dev)
*   **State Management**: [GetX](https://pub.dev/packages/get)
*   **Storage**: [SharedPreferences](https://pub.dev/packages/shared_preferences) for DDL persistence.
*   **Layout Engine**: Custom Force-Directed Algorithm with Box-Overlap Resolution.

---

## 📝 Syntax Example

```sql
Table Users {
  id uuid @pk
  name varchar NOT NULL
  email varchar UNIQUE
}

Table Orders {
  id uuid @pk
  user_id uuid Ref: Users.id
  total decimal
}
```

---
*Built with ❤️ for Database Architects.*
