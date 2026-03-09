import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'controller.dart';
import '../components/diagram_canvas.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  void _showImportDialog(BuildContext context) {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: const Text(
          'Import Postgres DDL',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: textController,
          maxLines: 10,
          style: const TextStyle(color: Colors.white, fontFamily: 'Courier'),
          decoration: const InputDecoration(
            hintText: 'CREATE TABLE ...',
            hintStyle: TextStyle(color: Color(0xFF636366)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF0A84FF)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0A84FF),
            ),
            onPressed: () {
              controller.importPostgresDDL(textController.text);
              Get.back();
            },
            child: const Text('Import', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Db Diagram God'),
        actions: [
          TextButton.icon(
            onPressed: () => controller.loadLastDDL(),
            icon: const Icon(Icons.history_rounded, color: Color(0xFF8BE9FD)),
            label: const Text(
              'Load Last Used',
              style: TextStyle(color: Color(0xFF8BE9FD)),
            ),
          ),
          TextButton.icon(
            onPressed: () => _showImportDialog(context),
            icon: const Icon(Icons.download_rounded, color: Color(0xFF0A84FF)),
            label: const Text(
              'Import DDL',
              style: TextStyle(color: Color(0xFF0A84FF)),
            ),
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: const Color(0xFF2C2C2E), height: 1.0),
        ),
      ),
      body: Row(
        children: [
          Expanded(
            flex: 1,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF000000),
                border: Border(
                  right: BorderSide(color: Color(0xFF2C2C2E), width: 1.0),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Stack(
                children: [
                  TextField(
                    focusNode: controller.editorFocusNode,
                    controller: controller.codeController,
                    maxLines: null,
                    expands: true,
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 14,
                      color: Color(0xFFE5E5EA),
                      height: 1.5,
                    ),
                    decoration: const InputDecoration(
                      hintText:
                          'Table users {\n  id int @pk\n  name varchar\n}',
                      hintStyle: TextStyle(color: Color(0xFF636366)),
                    ),
                    onChanged: controller.onCodeChanged,
                  ),
                  Obx(() {
                    if (!controller.showAutocomplete.value) {
                      return const SizedBox.shrink();
                    }

                    return Positioned(
                      left: controller.autocompletePosition.value.dx,
                      top:
                          controller.autocompletePosition.value.dy +
                          24, // below the cursor
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          constraints: const BoxConstraints(
                            maxHeight: 200,
                            maxWidth: 250,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2C2C2E),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF38383A)),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black45,
                                blurRadius: 8,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ListView.builder(
                            controller: controller.autocompleteScrollController,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            shrinkWrap: true,
                            itemCount:
                                controller.autocompleteSuggestions.length,
                            itemBuilder: (context, index) {
                              final suggestion =
                                  controller.autocompleteSuggestions[index];
                              final isSelected =
                                  index == controller.autocompleteIndex.value;

                              return InkWell(
                                onTap: () {
                                  controller.autocompleteIndex.value = index;
                                  controller.onAutocompleteAccept();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  color: isSelected
                                      ? const Color(0xFF0A84FF).withAlpha(80)
                                      : Colors.transparent,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          suggestion,
                                          style: TextStyle(
                                            color: isSelected
                                                ? Colors.white
                                                : const Color(0xFF8BE9FD),
                                            fontFamily: 'Courier',
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          Expanded(flex: 2, child: DiagramCanvas()),
        ],
      ),
    );
  }
}
