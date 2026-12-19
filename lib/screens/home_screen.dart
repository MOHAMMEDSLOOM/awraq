import 'package:flutter/material.dart';

import '../data/awraq_store.dart';
import '../widgets/awraq_widgets.dart';
import 'section_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AwraqStore store = AwraqStore.instance;

  List<Map<String, dynamic>> sections = [];

  bool loading = true;
  int selectedTab = 0;

  @override
  void initState() {
    super.initState();
    loadSections();
  }

  Future<void> loadSections() async {
    final result = await store.getSections();

    if (!mounted) return;

    setState(() {
      sections = result;
      loading = false;
    });
  }

  Future<void> createSection() async {
    final controller = TextEditingController();

    String color = '#0B6B4F';
    String icon = 'folder';

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              title: const Text('قسم جديد'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'اسم القسم',
                    ),
                  ),
                  const SizedBox(height: 18),

                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text('اللون'),
                  ),

                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 10,
                    children: [
                      '#0B6B4F',
                      '#F2C94C',
                      '#27AE60',
                      '#9B51E0',
                      '#2D9CDB',
                      '#B7791F',
                      '#718096',
                    ].map((value) {
                      return GestureDetector(
                        onTap: () {
                          updateDialog(() => color = value);
                        },
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: AwraqColor.fromHex(value),
                          child: color == value
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 17,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 18),

                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text('الأيقونة'),
                  ),

                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 12,
                    children: [
                      'folder',
                      'lightbulb',
                      'check_circle',
                      'book',
                      'work',
                      'school',
                      'calendar',
                      'star',
                    ].map((value) {
                      return IconButton(
                        onPressed: () {
                          updateDialog(() => icon = value);
                        },
                        style: IconButton.styleFrom(
                          backgroundColor: icon == value
                              ? AwraqColors.primary.withValues(alpha: 0.12)
                              : Colors.transparent,
                        ),
                        icon: Icon(
                          AwraqIcon.fromName(value),
                          color: icon == value
                              ? AwraqColors.primary
                              : AwraqColors.muted,
                        ),
                      );
                    }).toList(),
                  ),
                ],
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
      },
    );

    if (result != true) return;

    await store.addSection(
      name: controller.text,
      color: color,
      icon: icon,
    );

    controller.dispose();

    await loadSections();
  }

  Future<void> renameSection(
    Map<String, dynamic> section,
  ) async {
    final controller = TextEditingController(
      text: section['name'] as String,
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('تعديل القسم'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'اسم القسم',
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
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await store.updateSection(
        section['id'] as String,
        name: controller.text,
      );

      await loadSections();
    }

    controller.dispose();
  }

  Future<void> openSection(
    Map<String, dynamic> section,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SectionScreen(section: section),
      ),
    );

    await loadSections();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),

            Expanded(
              child: _buildBody(),
            ),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: createSection,
        backgroundColor: AwraqColors.primary,
        foregroundColor: Colors.white,
        tooltip: 'قسم جديد',
        child: const Icon(Icons.add),
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          if (index == 0) {
            setState(() => selectedTab = 0);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('سيتم تفعيل هذا القسم في دفعات التنفيذ التالية.'),
              ),
            );
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            label: 'الأقسام',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            label: 'إضافة',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'بحث',
          ),
          NavigationDestination(
            icon: Icon(Icons.more_horiz),
            label: 'المزيد',
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'أوراق',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: AwraqColors.primary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'دوّن، نظّم، وتابع بهدوء',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            onPressed: loadSections,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'تحديث',
          ),

          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: AwraqColors.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.edit_note_rounded,
              color: AwraqColors.primary,
              size: 27,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return RefreshIndicator(
      onRefresh: loadSections,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 90),
        children: [
          _buildWelcomeCard(),

          const SizedBox(height: 26),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'أقسامك',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AwraqColors.text,
                ),
              ),

              TextButton.icon(
                onPressed: createSection,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('قسم جديد'),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (sections.isEmpty)
            const SizedBox(
              height: 260,
              child: AwraqEmptyState(
                icon: Icons.folder_open_outlined,
                title: 'لا توجد أقسام بعد',
                subtitle: 'أنشئ قسمك الأول وابدأ بتنظيم أفكارك وملاحظاتك.',
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sections.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.12,
              ),
              itemBuilder: (context, index) {
                final section = sections[index];

                return _buildSectionCard(section);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AwraqColors.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            color: Colors.white,
            size: 28,
          ),
          SizedBox(height: 15),
          Text(
            'مساحتك الخاصة للتنظيم',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'اجمع أفكارك وملاحظاتك ومهامك في مكان واحد، وارجع إليها وقتما تشاء.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
    Map<String, dynamic> section,
  ) {
    final color = AwraqColor.fromHex(
      section['color'] as String,
    );

    return InkWell(
      onTap: () => openSection(section),
      borderRadius: BorderRadius.circular(18),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      AwraqIcon.fromName(
                        section['icon'] as String,
                      ),
                      color: color,
                      size: 23,
                    ),
                  ),

                  const Spacer(),

                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'rename') {
                        renameSection(section);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'rename',
                        child: Text('تعديل الاسم'),
                      ),
                    ],
                  ),
                ],
              ),

              const Spacer(),

              Text(
                section['name'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AwraqColors.text,
                ),
              ),

              const SizedBox(height: 5),

              const Text(
                'افتح القسم لعرض محتوياته',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: AwraqColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
