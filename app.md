# ⚡ Db Diagram God

**Db Diagram God** é uma ferramenta de modelagem e visualização de banco de dados focada em performance e agilidade para desenvolvedores. Diferente de ferramentas legadas, o foco aqui é a simbiose entre o **código (DDL/Prisma Style)** e a **renderização visual via Grafos**.

## 🚀 O Conceito

O app resolve o problema do "espaguete de tabelas" usando algoritmos de posicionamento dinâmico (Force-Directed Graphs) para organizar estruturas complexas automaticamente enquanto você digita.

---

## 🛠️ Funcionalidades Principais

### 1. Engine de Importação DDL
- **Parser Inteligente:** Capaz de ler arquivos `.sql` (Data Definition Language) e converter em uma estrutura de dados JSON padronizada.
- **Multi-Dialeto:** Suporte inicial para PostgreSQL, com planos para MySQL e SQL Server.

### 2. Editor "Code-First" (Estilo Prisma)
- Escrita de blocos de tabelas via texto com atualização em tempo real (*Hot Reloading* do diagrama).
- Syntax highlighting para tipos de dados e chaves estrangeiras.

### 3. Visualização baseada em Grafos
- **Conexões Inteligentes:** Uso de lógica de grafos para evitar cruzamento excessivo de linhas.
- **Detecção de Ciclos:** Identifica e alerta sobre relações circulares no banco de dados.
- **Física de Nós:** Tabelas relacionadas tendem a se aproximar, facilitando a leitura de módulos específicos (ex: Financeiro, Estoque).

### 4. Database Type Awareness
- Tradução automática de tipos entre diferentes SGBDs.
- Validação de integridade referencial antes mesmo de você rodar o SQL no banco real.

---

## 🏗️ Arquitetura Proposta

lib/
├── app/
│   ├── data/
│   │   ├── models/          # Classes de Dados (Table, Column, Relation)
│   │   ├── providers/       # Leitura de arquivos ou conexão com banco
│   │   └── services/        # Lógica persistente (ex: Storage, Auth)
│   ├── modules/
│   │   ├── home/            # Tela principal (Canvas + Editor)
│   │   │   ├── bindings.dart
│   │   │   ├── controller.dart
│   │   │   └── view.dart
│   │   └── components/      # Widgets reutilizáveis (TableNode, Line, etc)
│   ├── core/
│   │   ├── theme/           # Cores e estilos (Dark Mode é obrigatório!)
│   │   └── utils/           # Algoritmos de Grafos e Parsers DDL
└── main.dart

---

## 🎯 Roadmap "God Mode"

- [ ] Importação de arquivos `schema.prisma`.
- [ ] Exportação de diagramas para imagens vetoriais (SVG/PDF).
- [ ] Geração de dados "Faker" baseada na modelagem visual.
- [ ] Modo de Simulação: visualize o fluxo de um `JOIN` entre as tabelas.
