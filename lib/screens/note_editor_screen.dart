import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../data/awraq_store.dart';
import '../widgets/awraq_widgets.dart';

class NoteEditorScreen extends StatefulWidget {
  final String noteId;

  const NoteEditorScreen({
    super.key,
    required this.noteId,
  });

  @override
  State<NoteEditorScreen> createState() =>
      _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final AwraqStore store = AwraqStore.instance;

  final TextEditingController titleController =
      TextEditingController();

  final TextEditingController tagController =
      TextEditingController();

  late QuillController quillController;

  Timer? saveTimer;

  List<String> tags = [];

  String noteColor = '#FFFFFF';

  bool loading = true;
  bool saving = false;
  bool saved = true;

  DateTime? lastSaved;

  Future<void> saveQueue = Future.value();

  static const List<Map<String, String>> templates = [
    {
      'name': 'فكرة',
      'title': 'فكرة جديدة',
      'content': 'وصف الفكرة:\n\nأهمية الفكرة:\n\nطريقة التنفيذ:\n\nملاحظات:',
    },
    {
      'name': 'متابعة',
      'title': 'متابعة',
      'content': 'الموضوع:\n\nالمطلوب إنجازه:\n\nالإجراء المتخذ:\n\nالنتيجة:\n\nالمتابعة القادمة:',
    },
    {
      'name': 'يومية',
      'title': 'يومياتي',
      'content': 'أهم أحداث اليوم:\n\nما أنجزته:\n\nما تعلمته:\n\nأمور أريد تحسينها:',
    },
    {
      'name': 'اجتماع',
      'title': 'محضر اجتماع',
      'content': 'عنوان الاجتماع:\n\nالتاريخ:\n\nالحضور:\n\nالموضوعات:\n\nالقرارات:\n\nالمهام والمسؤوليات:',
    },
    {
      'name': 'درس وتدريب',
      'title': 'درس أو تدريب',
      'content': 'عنوان الدرس:\n\nالأهداف:\n\nالمحاور:\n\nالأمثلة والتطبيقات:\n\nالنتائج:',
    },
    {
      'name': 'قائمة مهام',
      'title': 'قائمة المهام',
      'content': 'المهام المطلوبة:\n\nالأولويات:\n\nالمهام المنجزة:\n\nالمهام المتبقية:',
    },
  ];

  @override
  void initState() {
    super.initState();
    loadNote();
  }

  Future<void> loadNote() async {
    final note = await store.getNote(widget.noteId);

    if (!mounted) return;

    if (note == null) {
      Navigator.pop(context);
      return;
    }

    titleController.text =
        note['title'] as String? ?? '';

    noteColor =
        note['color'] as String? ?? '#FFFFFF';

    try {
      final raw = note['content_json'] as String? ?? '';

      if (raw.isNotEmpty) {
        final decoded = jsonDecode(raw);

        quillController = QuillController(
          document: Document.fromJson(
            List<Map<String, dynamic>>.from(decoded),
          ),
          selection: const TextSelection.collapsed(offset: 0),
        );
      } else {
        quillController = QuillController.basic();
      }
    } catch (_) {
      quillController = QuillController.basic();

      final text =
          note['content_text'] as String? ?? '';

      if (text.isNotEmpty) {
        quillController.document.insert(0, text);
      }
    }

    try {
      final decodedTags =
          jsonDecode(note['tags_json'] as String? ?? '[]');

      tags = List<String>.from(decodedTags);
    } catch (_) {
      tags = [];
    }

    titleController.addListener(onChanged);
    quillController.addListener(onChanged);

    setState(() {
      loading = false;
    });
  }

  void onChanged() {
    if (!mounted || loading) return;

    setState(() {
      saved = false;
    });

    saveTimer?.cancel();

    saveTimer = Timer(
      const Duration(milliseconds: 900),
      saveNote,
    );
  }

  Future<void> saveNote() async {
    if (loading) return;

    saveTimer?.cancel();

    final title = titleController.text;
    final document = quillController.document;

    final contentJson = jsonEncode(
      document.toDelta().toJson(),
    );

    final contentText = document.toPlainText();

    final currentTags = List<String>.from(tags);
    final currentColor = noteColor;

    saveQueue = saveQueue.then((_) async {
      if (!mounted) return;

      setState(() {
        saving = true;
      });

      try {
        await store.updateNote(
          id: widget.noteId,
          title: title,
          contentJson: contentJson,
          contentText: contentText,
          tags: currentTags,
          color: currentColor,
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
    });

    await saveQueue;
  }

  int get wordCount {
    final text = quillController.document.toPlainText();
    final all = '${titleController.text} $text'.trim();

    if (all.isEmpty) return 0;

    return all
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;
  }

  Future<void> addTag() async {
    final value = tagController.text.trim();

    if (value.isEmpty || tags.contains(value)) {
      tagController.clear();
      return;
    }

    setState(() {
      tags.add(value);
    });

    tagController.clear();

    onChanged();
  }

  void removeTag(String value) {
    setState(() {
      tags.remove(value);
    });

    onChanged();
  }

  Future<void> selectTemplate() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'اختر قالبًا',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              for (int i = 0; i < templates.length; i++)
                ListTile(
                  leading: const Icon(
                    Icons.description_outlined,
                    color: AwraqColors.primary,
                  ),
                  title: Text(templates[i]['name']!),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.pop(context, i),
                ),
            ],
          ),
        );
      },
    );

    if (selected == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('تطبيق القالب'),
          content: const Text(
            'سيحل القالب محل محتوى الورقة الحالي. هل تريد المتابعة؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('تطبيق'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    final template = templates[selected]!;

    titleController.text = template['title']!;

    quillController.document = Document()
      ..insert(0, template['content']!);

    setState(() {
      saved = false;
    });

    onChanged();
  }

  Future<void> selectColor() async {
    const colors = [
      '#FFFFFF',
      '#FFF4CC',
      '#E4F5EA',
      '#E8F1FF',
      '#F3E8FF',
      '#FCE4EC',
      '#F1F3F5',
      '#FCEBD7',
    ];

    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Wrap(
              spacing: 18,
              runSpacing: 18,
              children: colors.map((value) {
                final color = AwraqColor.fromHex(value);

                return GestureDetector(
                  onTap: () => Navigator.pop(context, value),
                  child: CircleAvatar(
                    radius: 25,
                    backgroundColor: color,
                    child: noteColor == value
                        ? const Icon(
                            Icons.check,
                            color: AwraqColors.primary,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );

    if (selected == null) return;

    setState(() {
      noteColor = selected;
    });

    onChanged();
  }

  Future<void> confirmClose() async {
    await saveNote();

    if (!mounted) return;

    Navigator.pop(context);
  }

  @override
  void dispose() {
    saveTimer?.cancel();

    titleController.removeListener(onChanged);
    titleController.dispose();

    tagController.dispose();

    if (!loading) {
      quillController.removeListener(onChanged);
      quillController.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await confirmClose();
      },
      child: Scaffold(
        backgroundColor: AwraqColor.fromHex(noteColor),
        appBar: AppBar(
          backgroundColor: AwraqColor.fromHex(noteColor),
          title: const Text('تحرير الورقة'),
          actions: [
            IconButton(
              onPressed: selectTemplate,
              tooltip: 'القوالب',
              icon: const Icon(Icons.dashboard_customize_outlined),
            ),
            IconButton(
              onPressed: selectColor,
              tooltip: 'لون الورقة',
              icon: const Icon(Icons.palette_outlined),
            ),
            IconButton(
              onPressed: saveNote,
              tooltip: 'حفظ',
              icon: const Icon(Icons.save_outlined),
            ),
          ],
        ),
        body: Column(
          children: [
            _buildStatus(),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  TextField(
                    controller: titleController,
                    maxLines: null,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: AwraqColors.text,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'عنوان الورقة',
                      border: InputBorder.none,
                      filled: false,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Divider(),

                  const SizedBox(height: 8),

                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: QuillSimpleToolbar(
                      controller: quillController,
                      config: const QuillSimpleToolbarConfig(
                        multiRowsDisplay: true,
                        showAlignmentButtons: true,
                        showBackgroundColorButton: true,
                        showColorButton: true,
                        showBoldButton: true,
                        showItalicButton: true,
                        showUnderLineButton: true,
                        showStrikeThrough: true,
                        showListBullets: true,
                        showListNumbers: true,
                        showCodeBlock: true,
                        showQuote: true,
                        showLink: true,
                        showUndo: true,
                        showRedo: true,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    constraints: const BoxConstraints(
                      minHeight: 320,
                    ),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: QuillEditor.basic(
                        controller: quillController,
                        config: const QuillEditorConfig(
                          padding: EdgeInsets.all(12),
                          expands: false,
                          autoFocus: false,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    'الوسوم',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...tags.map((tag) {
                        return Chip(
                          label: Text(tag),
                          onDeleted: () => removeTag(tag),
                        );
                      }),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: tagController,
                          decoration: const InputDecoration(
                            hintText: 'أضف وسمًا...',
                          ),
                          onSubmitted: (_) => addTag(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: addTag,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),

            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatus() {
    final message = saving
        ? 'جارٍ الحفظ...'
        : saved
            ? 'تم الحفظ محليًا'
            : 'توجد تغييرات لم تحفظ بعد';

    return Container(
      width: double.infinity,
      color: Colors.white.withValues(alpha: 0.7),
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 10,
      ),
      child: Row(
        children: [
          Icon(
            saved
                ? Icons.check_circle_outline
                : Icons.edit_outlined,
            color: saved
                ? AwraqColors.primary
                : Colors.orange,
            size: 17,
          ),
          const SizedBox(width: 8),
          Text(
            message,
            style: const TextStyle(
              fontSize: 12,
              color: AwraqColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      color: Colors.white,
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
                fontSize: 12,
                color: AwraqColors.muted,
              ),
            ),
        ],
      ),
    );
  }
}
