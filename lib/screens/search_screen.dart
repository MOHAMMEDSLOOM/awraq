import 'dart:convert';

import 'package:flutter/material.dart';

import '../data/awraq_store.dart';

class SearchScreen extends StatefulWidget {
  final ValueChanged<Map<String, dynamic>> onOpenNote;

  const SearchScreen({
    super.key,
    required this.onOpenNote,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final AwraqStore store = AwraqStore.instance;

  final TextEditingController searchController =
      TextEditingController();

  List<Map<String, dynamic>> results = [];
  List<Map<String, dynamic>> sections = [];

  String? selectedSection;
  String? selectedColor;
  String? selectedTag;

  bool? pinnedFilter;
  bool? favoriteFilter;

  DateTime? fromDate;
  DateTime? toDate;

  bool loading = false;

  final List<String> colors = [
    '#FFFFFF',
    '#FFF2CC',
    '#FCE4D6',
    '#E2F0D9',
    '#DDEBF7',
    '#E4DFEC',
    '#F4CCCC',
    '#D9EAD3',
    '#CFE2F3',
  ];

  @override
  void initState() {
    super.initState();

    _loadSections();

    searchController.addListener(_search);

    _search();
  }

  @override
  void dispose() {
    searchController.removeListener(_search);
    searchController.dispose();

    super.dispose();
  }

  Future<void> _loadSections() async {
    final data = await store.getSearchSections();

    if (!mounted) return;

    setState(() {
      sections = data;
    });
  }

  Future<void> _search() async {
    if (loading) return;

    loading = true;

    try {
      final data = await store.searchNotes(
        searchController.text,
        sectionId: selectedSection,
        color: selectedColor,
        pinned: pinnedFilter,
        favorite: favoriteFilter,
        tag: selectedTag,
        fromDate: fromDate,
        toDate: toDate,
      );

      if (!mounted) return;

      setState(() {
        results = data;
      });
    } catch (e) {
      debugPrint('Search error: $e');
    } finally {
      loading = false;
    }
  }

  Future<void> _selectDate(bool isStart) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart
          ? fromDate ?? DateTime.now()
          : toDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isStart ? 'من تاريخ' : 'إلى تاريخ',
      cancelText: 'إلغاء',
      confirmText: 'اختيار',
    );

    if (selected == null) return;

    setState(() {
      if (isStart) {
        fromDate = selected;
      } else {
        toDate = selected;
      }
    });

    await _search();
  }

  Future<void> _resetFilters() async {
    setState(() {
      selectedSection = null;
      selectedColor = null;
      selectedTag = null;
      pinnedFilter = null;
      favoriteFilter = null;
      fromDate = null;
      toDate = null;
    });

    await _search();
  }

  void _showFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, updateSheet) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'تصفية نتائج البحث',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 18),

                      DropdownButtonFormField<String?>(
                        value: selectedSection,
                        decoration: const InputDecoration(
                          labelText: 'القسم',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('كل الأقسام'),
                          ),
                          ...sections.map((section) {
                            return DropdownMenuItem<String?>(
                              value: section['id'] as String,
                              child: Text(
                                section['name'].toString(),
                              ),
                            );
                          }),
                        ],
                        onChanged: (value) {
                          updateSheet(() {
                            selectedSection = value;
                          });
                        },
                      ),

                      const SizedBox(height: 14),

                      DropdownButtonFormField<String?>(
                        value: selectedColor,
                        decoration: const InputDecoration(
                          labelText: 'لون الورقة',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('كل الألوان'),
                          ),
                          ...colors.map((color) {
                            return DropdownMenuItem<String?>(
                              value: color,
                              child: Row(
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: _parseColor(color),
                                      borderRadius:
                                          BorderRadius.circular(5),
                                      border: Border.all(
                                        color: Colors.black12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(color),
                                ],
                              ),
                            );
                          }),
                        ],
                        onChanged: (value) {
                          updateSheet(() {
                            selectedColor = value;
                          });
                        },
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'وسم محدد',
                          hintText: 'اكتب الوسم',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          selectedTag = value.trim().isEmpty
                              ? null
                              : value.trim();
                        },
                      ),

                      const SizedBox(height: 14),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'الأوراق المثبتة فقط',
                        ),
                        value: pinnedFilter == true,
                        onChanged: (value) {
                          updateSheet(() {
                            pinnedFilter =
                                value ? true : null;
                          });
                        },
                      ),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'الأوراق المفضلة فقط',
                        ),
                        value: favoriteFilter == true,
                        onChanged: (value) {
                          updateSheet(() {
                            favoriteFilter =
                                value ? true : null;
                          });
                        },
                      ),

                      const Divider(height: 25),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('تاريخ البداية'),
                        subtitle: Text(
                          fromDate == null
                              ? 'غير محدد'
                              : _formatDate(fromDate!),
                        ),
                        trailing: const Icon(
                          Icons.calendar_month,
                        ),
                        onTap: () async {
                          await _selectDate(true);
                          updateSheet(() {});
                        },
                      ),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('تاريخ النهاية'),
                        subtitle: Text(
                          toDate == null
                              ? 'غير محدد'
                              : _formatDate(toDate!),
                        ),
                        trailing: const Icon(
                          Icons.calendar_month,
                        ),
                        onTap: () async {
                          await _selectDate(false);
                          updateSheet(() {});
                        },
                      ),

                      const SizedBox(height: 18),

                      FilledButton(
                        onPressed: () async {
                          Navigator.pop(sheetContext);
                          await _search();
                        },
                        child: const Text('تطبيق الفلاتر'),
                      ),

                      TextButton(
                        onPressed: () async {
                          await _resetFilters();
                          updateSheet(() {});
                        },
                        child: const Text(
                          'إزالة جميع الفلاتر',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Color _parseColor(String value) {
    try {
      final hex = value.replaceFirst('#', '');

      return Color(
        int.parse('FF$hex', radix: 16),
      );
    } catch (_) {
      return Colors.white;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}/${date.month}/${date.day}';
  }

  String _preview(String value) {
    final text = value.trim();

    if (text.length <= 120) return text;

    return '${text.substring(0, 120)}...';
  }

  // فك الوسوم المحفوظة بصيغة JSON.
  List<dynamic> __decodeTags(String value) {
    return jsonDecode(value) as List<dynamic>;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('البحث'),
        actions: [
          IconButton(
            tooltip: 'الفلاتر',
            onPressed: _showFilters,
            icon: const Icon(Icons.tune),
          ),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(
                hintText: 'ابحث في أوراقك ووسومك...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    searchController.clear();
                  },
                  icon: const Icon(Icons.close),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
            ),
            child: Row(
              children: [
                Text(
                  'النتائج: ${results.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const Spacer(),

                if (selectedSection != null ||
                    selectedColor != null ||
                    pinnedFilter == true ||
                    favoriteFilter == true ||
                    selectedTag != null ||
                    fromDate != null ||
                    toDate != null)
                  TextButton(
                    onPressed: _resetFilters,
                    child: const Text('مسح الفلاتر'),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 55,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'لا توجد أوراق مطابقة',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      12,
                      4,
                      12,
                      20,
                    ),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final note = results[index];

                      final title =
                          note['title']?.toString().trim() ?? '';

                      final content =
                          note['content_text']?.toString() ?? '';

                      final tagsJson =
                          note['tags_json']?.toString() ?? '[]';

                      List<dynamic> tags = [];

                      try {
                        tags = tagsJson.isEmpty
                            ? []
                            : __decodeTags(tagsJson);
                      } catch (_) {
                        tags = [];
                      }

                      return Card(
                        margin: const EdgeInsets.only(
                          bottom: 10,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            widget.onOpenNote(note);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        title.isEmpty
                                            ? 'بدون عنوان'
                                            : title,
                                        style: const TextStyle(
                                          fontWeight:
                                              FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),

                                    if (note['pinned'] == 1)
                                      const Icon(
                                        Icons.push_pin,
                                        size: 18,
                                      ),

                                    if (note['favorite'] == 1)
                                      const Icon(
                                        Icons.favorite,
                                        size: 18,
                                      ),
                                  ],
                                ),

                                if (content.trim().isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    _preview(content),
                                    maxLines: 3,
                                    overflow:
                                        TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],

                                if (tags.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 5,
                                    children: tags.map((tag) {
                                      return Chip(
                                        label: Text(
                                          tag.toString(),
                                          style: const TextStyle(
                                            fontSize: 11,
                                          ),
                                        ),
                                        visualDensity:
                                            VisualDensity.compact,
                                      );
                                    }).toList(),
                                  ),
                                ],

                                const SizedBox(height: 5),

                                Text(
                                  'آخر تعديل: ${note['updated_at'].toString().substring(0, 10)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
