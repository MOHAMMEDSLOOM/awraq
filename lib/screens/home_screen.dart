import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../data/awraq_database.dart';
import 'note_editor.dart';

class HomeScreen extends StatefulWidget { const HomeScreen({super.key}); @override State<HomeScreen> createState()=>_HomeScreenState(); }
class _HomeScreenState extends State<HomeScreen> {
  int tab=0; String query=''; bool grid=true; List<Map<String,Object?>> notes=[]; List<Map<String,Object?>> sections=[]; bool loading=true;
  @override void initState(){super.initState(); refresh();}
  Future<void> refresh() async {final s=await AwraqDatabase.instance.sections(includeArchived:true); final n=await AwraqDatabase.instance.notes(query:query,archived:tab==3,deleted:tab==4); if(mounted)setState((){sections=s;notes=n;loading=false;});}
  Future<void> addNote() async {final s=sections.where((e)=>(e['archived']??0)==0).toList(); final id=s.isEmpty?null:s.first['id'] as String?; await Navigator.push(context,MaterialPageRoute(builder:(_)=>NoteEditor(note:{'section_id':id,'title':'','content':'','tags':'','color':0xFFFFF1CC}))); refresh();}
  Future<void> addSection() async {final c=TextEditingController(); final ok=await showDialog<bool>(context:context,builder:(_)=>AlertDialog(title:const Text('قسم جديد'),content:TextField(controller:c, autofocus:true,decoration:const InputDecoration(hintText:'اسم القسم')),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('إنشاء'))])); if(ok==true&&c.text.trim().isNotEmpty){await AwraqDatabase.instance.addSection(c.text.trim());refresh();}}
  Future<void> openNote(Map<String,Object?> note) async {await Navigator.push(context,MaterialPageRoute(builder:(_)=>NoteEditor(note:Map<String,Object?>.from(note))));refresh();}
  Future<void> backup() async {final data=await AwraqDatabase.instance.backupData(); final payload=const JsonEncoder.withIndent('  ').convert({'app':'awraq','version':1,'exportedAt':DateTime.now().toIso8601String(),'data':data}); await Share.share(payload,subject:'نسخة احتياطية - أوراق');}
  @override Widget build(BuildContext context){final titles=['الرئيسية','الأقسام والدفاتر','البحث','الأرشيف','سلة المحذوفات']; return Scaffold(appBar:AppBar(title:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('أوراق',style:TextStyle(fontWeight:FontWeight.bold)),Text('دوّن، نظّم، وتابع بهدوء',style:Theme.of(context).textTheme.labelSmall)]),actions:[IconButton(tooltip:'نسخة احتياطية نصية',onPressed:backup,icon:const Icon(Icons.backup_outlined)),IconButton(onPressed:()=>setState(()=>grid=!grid),icon:Icon(grid?Icons.view_list:Icons.grid_view))]),body:loading?const Center(child:CircularProgressIndicator()):tab==1?_sections():Column(children:[if(tab==2)Padding(padding:const EdgeInsets.all(12),child:TextField(onChanged:(v){query=v;refresh();},decoration:InputDecoration(hintText:'ابحث في العنوان والمحتوى والوسوم',prefixIcon:const Icon(Icons.search),filled:true,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)))),Expanded(child:notes.isEmpty?_empty():grid?GridView.builder(padding:const EdgeInsets.all(12),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:1.12,crossAxisSpacing:10,mainAxisSpacing:10),itemCount:notes.length,itemBuilder:(_,i)=>_noteCard(notes[i])):ListView.builder(itemCount:notes.length,itemBuilder:(_,i)=>_noteTile(notes[i]))) ]),floatingActionButton:tab==0||tab==2?FloatingActionButton.large(onPressed:addNote,child:const Icon(Icons.add)):null,bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v){setState((){tab=v;query='';loading=true;});refresh();},destinations:const [NavigationDestination(icon:Icon(Icons.home_outlined),label:'الرئيسية'),NavigationDestination(icon:Icon(Icons.folder_outlined),label:'الأقسام'),NavigationDestination(icon:Icon(Icons.search),label:'بحث'),NavigationDestination(icon:Icon(Icons.archive_outlined),label:'الأرشيف'),NavigationDestination(icon:Icon(Icons.delete_outline),label:'السلة')]));}
  Widget _noteCard(Map<String,Object?> n)=>InkWell(onTap:()=>openNote(n),child:Card(color:Color((n['color'] as int?)??0xFFFFF1CC),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18)),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[if((n['pinned']??0)==1)const Icon(Icons.push_pin,size:16),const Spacer(),if((n['favorite']??0)==1)const Icon(Icons.favorite,size:16,color:Colors.red)]),const SizedBox(height:8),Text('${n['title']}',maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),const SizedBox(height:8),Expanded(child:Text('${n['content']}',maxLines:4,overflow:TextOverflow.ellipsis)),Text('${n['updated_at']}'.substring(0,10),style:const TextStyle(fontSize:10))]))));
  Widget _noteTile(Map<String,Object?> n)=>ListTile(title:Text('${n['title']}'),subtitle:Text('${n['content']}',maxLines:1,overflow:TextOverflow.ellipsis),leading:const Icon(Icons.description_outlined),onTap:()=>openNote(n));
  Widget _empty()=>Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(tab==4?Icons.delete_outline:Icons.note_alt_outlined,size:54,color:Colors.grey),const SizedBox(height:12),Text(tab==4?'سلة المحذوفات فارغة':tab==3?'لا توجد أوراق مؤرشفة':'لا توجد أوراق بعد'),const SizedBox(height:8),if(tab==0)FilledButton.icon(onPressed:addNote,icon:const Icon(Icons.add),label:const Text('أنشئ ورقتك الأولى'))]));
  Widget _sections() {
  return ListView(
    padding: const EdgeInsets.all(12),
    children: [
      ...sections.map((s) {
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Color(s['color'] as int),
              child: const Icon(Icons.folder, color: Colors.white),
            ),
            title: Text('${s['name']}'),
            subtitle: const Text('قسم رئيسي'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () async {
              final all = await AwraqDatabase.instance.notes();
              final filtered = all
                  .where((n) => n['section_id'] == s['id'])
                  .toList();

              if (!mounted) return;

              showModalBottomSheet(
                context: context,
                builder: (_) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          '${s['name']}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      ...filtered.map(
                        (n) => ListTile(
                          title: Text('${n['title']}'),
                          onTap: () {
                            Navigator.pop(context);
                            openNote(n);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      }),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: addSection,
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('إضافة قسم'),
      ),
      OutlinedButton.icon(
        onPressed: backup,
        icon: const Icon(Icons.backup),
        label: const Text('تصدير بيانات التطبيق'),
      ),
    ],
  );
}
}
