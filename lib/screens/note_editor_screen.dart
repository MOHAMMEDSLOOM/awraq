import 'dart:async';

import 'package:flutter/material.dart';

import '../data/awraq_store.dart';
import '../widgets/awraq_widgets.dart';

class NoteEditorScreen extends StatefulWidget {
  final String noteId;

  const NoteEditorScreen({
    super.key,
    required this.noteId,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final AwraqStore store = AwraqStore.instance;

  final TextEditingController titleController =
      TextEditingController();

  final TextEditingController contentController =
      TextEditingController();

  Timer? saveTimer;

  bool loading = true;
  bool saving = false;
  bool saved = true;

  DateTime? lastSaved;

  @override
  void initState() {
    super.initState();
    loadNote();
  }

  Future<void> loadNote() async {
    final note = await store.getNote(widget.noteId);

    if (!mounted) return;

    if (note != null) {
      titleController.text = note['title'] as String? ?? '';
      contentController.text =
          note['content_text'] as String? ?? '';
    }

    titleController.addListener(_onChanged);
    contentController.addListener(_onChanged);

    setState(() {
      loading = false;
    });
  }

  void _onChanged() {
    if (!mounted) return;

    setState(() {
      saved = false;
    });

    saveTimer?.cancel();

    saveTimer = Timer(
      const Duration(milliseconds: 700),
      saveNote,
    );
  }

  Future<void> saveNote() async {
    if (saving || loading) return;

    saveTimer?.cancel();

    setState(() {
      saving = true;
    });

    try {
      await store.updateNote(
        id: widget.noteId,
        title: titleController.text,
        contentText: contentController.text,
      );

      if (!mounted) return;

      setState(() {
        saving = false;
        saved = true;
        lastSaved = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        saving = false;
        saved = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر حفظ الورقة: $e'),
        ),
      );
    }
  }

  int get wordCount {
    final text = '${titleController.text} ${contentController.text}'
        .trim();

    if (text.isEmpty) return 0;

    return text
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;
  }

  @override
  void dispose() {
    saveTimer?.cancel();

    if (!saved) {
      saveNote();
    }

    titleController.removeListener(_onChanged);
    contentController.removeListener(_onChanged);

    titleController.dispose();
    contentController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تحرير الورقة'),
        actions: [
          IconButton(
            onPressed: saveNote,
            tooltip: 'حفظ',
            icon: const Icon(Icons.save_outlined),
          ),
        ],
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildSaveStatus(),

                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      20,
                      16,
                      20,
                      30,
                    ),
                    children: [
                      TextField(
                        controller: titleController,
                        maxLines: null,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: AwraqColors.text,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'عنوان الورقة',
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Divider(
                        color: AwraqColors.border,
                      ),

                      const SizedBox(height: 15),

                      TextField(
                        controller: contentController,
                        maxLines: null,
                        minLines: 15,
                        keyboardType: TextInputType.multiline,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.start,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.9,
                          color: AwraqColors.text,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'ابدأ الكتابة هنا...',
                          border: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ),

                _buildBottomInfo(),
              ],
            ),
    );
  }

  Widget _buildSaveStatus() {
    String text;

    if (saving) {
      text = 'جارٍ الحفظ...';
    } else if (saved) {
      text = 'تم الحفظ محليًا';
    } else {
      text = 'توجد تغييرات لم تحفظ بعد';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 10,
      ),
      color: Colors.white,
      child: Row(
        children: [
          Icon(
            saved
                ? Icons.cloud_done_outlined
                : Icons.edit_outlined,
            size: 17,
            color: saved
                ? AwraqColors.primary
                : Colors.orange,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: AwraqColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomInfo() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 12,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: AwraqColors.border,
          ),
        ),
      ),
      child: Row(
        children: [
          Text(
            '$wordCount كلمة',
            style: const TextStyle(
              color: AwraqColors.muted,
              fontSize: 12,
            ),
          ),
          const Spacer(),
          if (lastSaved != null)
            Text(
              'آخر حفظ ${lastSaved!.hour.toString().padLeft(2, '0')}:${lastSaved!.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(
                color: AwraqColors.muted,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}
