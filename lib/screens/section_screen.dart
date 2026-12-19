import 'package:flutter/material.dart';

import '../data/awraq_store.dart';
import '../widgets/awraq_widgets.dart';
import 'note_editor_screen.dart';

class SectionScreen extends StatefulWidget {
  final Map<String, dynamic> section;

  const SectionScreen({
    super.key,
    required this.section,
  });

  @override
  State<SectionScreen> createState() => _SectionScreenState();
}

class _SectionScreenState extends State<SectionScreen> {
  final AwraqStore store = AwraqStore.instance;

  List<Map<String, dynamic>> childSections = [];
  List<Map<String, dynamic>> notebooks = [];
  List<Map<String, dynamic>> notes = [];

  bool loading = true;

  String get sectionId => widget.section['id'] as String;

  @override
  void initState() {
    super.initState();
    loadContent();
  }

  Future<void> loadContent() async {
    final results = await Future.wait([
      store.getSections(parentId: sectionId),
      store.getNotebooks(sectionId),
      store.getNotes(sectionId: sectionId),
    ]);

    if (!mounted) return;

    setState(() {
      childSections = results[0];
      notebooks = results[1];
      notes = results[2];
      loading = false;
    });
  }

  Future<void> createChildSection() async {
    final controller = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('قسم فرعي جديد'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'اسم القسم الفرعي',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().isEmpty) return;
                Navigator.pop(context, true);
              },
              child: const Text('إنشاء'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await store.addSection(
        name: controller.text,
        parentId: sectionId,
        color: widget.section['color'] as String,
      );

      await loadContent();
    }

    controller.dispose();
  }

  Future<void> createNotebook() async {
    final controller = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('دفتر جديد'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'اسم الدفتر',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().isEmpty) return;
                Navigator.pop(context, true);
              },
              child: const Text('إنشاء'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await store.addNotebook(
        sectionId: sectionId,
        name: controller.text,
        color: widget.section['color'] as String,
      );

      await loadContent();
    }

    controller.dispose();
  }

  Future<void> createNote({
    String? notebookId,
  }) async {
    final id = await store.addNote(
      sectionId: sectionId,
      notebookId: notebookId,
    );

    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(noteId: id),
      ),
    );

    await loadContent();
  }

  Future<void> openNote(
    Map<String, dynamic> note,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          noteId: note['id'] as String,
        ),
      ),
    );

    await loadContent();
  }

  @override
  Widget build(BuildContext context) {
    final color = AwraqColor.fromHex(
      widget.section['color'] as String,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.section['name'] as String),
        actions: [
          IconButton(
            onPressed: loadContent,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () => createNote(),
        backgroundColor: AwraqColors.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.edit_note_rounded),
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadContent,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          AwraqIcon.fromName(
                            widget.section['icon'] as String,
                          ),
                          size: 34,
                          color: color,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            widget.section['name'] as String,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  _sectionHeading(
                    'الأقسام الفرعية',
                    'إضافة قسم',
                    createChildSection,
                  ),

                  const SizedBox(height: 12),

                  if (childSections.isEmpty)
                    _emptyHint('لا توجد أقسام فرعية')
                  else
                    ...childSections.map(_buildChildSection),

                  const SizedBox(height: 25),

                  _sectionHeading(
                    'الدفاتر',
                    'دفتر جديد',
                    createNotebook,
                  ),

                  const SizedBox(height: 12),

                  if (notebooks.isEmpty)
                    _emptyHint('لا توجد دفاتر في هذا القسم')
                  else
                    ...notebooks.map(_buildNotebook),

                  const SizedBox(height: 25),

                  _sectionHeading(
                    'الأوراق',
                    'ورقة جديدة',
                    () => createNote(),
                  ),

                  const SizedBox(height: 12),

                  if (notes.isEmpty)
                    _emptyHint('لا توجد أوراق في هذا القسم')
                  else
                    ...notes.map(_buildNote),
                ],
              ),
            ),
    );
  }

  Widget _sectionHeading(
    String title,
    String button,
    VoidCallback onPressed,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.add, size: 18),
          label: Text(button),
        ),
      ],
    );
  }

  Widget _emptyHint(String text) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AwraqColors.border),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AwraqColors.muted,
        ),
      ),
    );
  }

  Widget _buildChildSection(
    Map<String, dynamic> item,
  ) {
    return Card(
      child: ListTile(
        leading: const Icon(
          Icons.folder_outlined,
          color: AwraqColors.primary,
        ),
        title: Text(item['name'] as String),
        trailing: const Icon(Icons.chevron_left),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SectionScreen(section: item),
            ),
          ).then((_) => loadContent());
        },
      ),
    );
  }

  Widget _buildNotebook(
    Map<String, dynamic> item,
  ) {
    return Card(
      child: ListTile(
        leading: const Icon(
          Icons.menu_book_outlined,
          color: AwraqColors.primary,
        ),
        title: Text(item['name'] as String),
        trailing: IconButton(
          icon: const Icon(Icons.add),
          tooltip: 'إضافة ورقة',
          onPressed: () {
            createNote(notebookId: item['id'] as String);
          },
        ),
      ),
    );
  }

  Widget _buildNote(
    Map<String, dynamic> item,
  ) {
    final title = (item['title'] as String?)?.trim() ?? '';

    return Card(
      child: ListTile(
        leading: const Icon(
          Icons.description_outlined,
          color: AwraqColors.primary,
        ),
        title: Text(
          title.isEmpty ? 'ورقة جديدة' : title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          item['content_text'] as String? ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => openNote(item),
      ),
    );
  }
}
