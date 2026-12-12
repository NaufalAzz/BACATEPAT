import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../../app/learning_route_observer.dart';
import '../../core/api/learning_session.dart';
import '../../core/audio/audio_focus.dart';
import '../../core/audio/audio_preferences.dart';
import '../../core/components/audio_settings_button.dart';
import '../../core/components/theme_toggle.dart';
import '../student/learning_narration_button.dart';
import 'youtube_url.dart';
import 'youtube_embed_native.dart' if (dart.library.js_interop) 'youtube_embed_web.dart';
import 'private_document_native.dart' if (dart.library.js_interop) 'private_document_web.dart';
import 'material_animation.dart';

const libraryAspects = {'huruf':'Huruf','suku_kata':'Suku Kata','kata':'Kata','kalimat':'Kalimat'};
List<Map<String,dynamic>> materialBlocks(Map<String,dynamic> material) {
  final raw = material['content_blocks'];
  return raw == null ? [{'jenis':'text','teks':material['content'] ?? ''}] : List<Map<String,dynamic>>.from(raw is String ? jsonDecode(raw) as List : raw as List);
}
String materialWorkedExample(List<Map<String,dynamic>> blocks){
  for(final block in blocks){
    if(block['jenis']!='text')continue;
    final text='${block['teks']??''}',heading='${block['keterangan']??''}';
    if(RegExp(r'contoh|pola|bandingkan',caseSensitive:false).hasMatch(heading)||text.startsWith('Contoh dan pembahasan\n'))return text.replaceFirst(RegExp(r'^Contoh dan pembahasan\s*\n'),'');
  }
  return '';
}

class MaterialLibraryPage extends StatefulWidget {
  const MaterialLibraryPage({super.key, this.teacher=false});
  final bool teacher;
  @override State<MaterialLibraryPage> createState()=>_LibraryState();
}
class _LibraryState extends State<MaterialLibraryPage> {
  final query=TextEditingController();
  String aspect='',error='';int page=1,serial=0;bool busy=true,more=false;
  List<Map<String,dynamic>> items=[];
  @override void initState(){super.initState();unawaited(load());}
  @override void dispose(){serial++;query.dispose();super.dispose();}
  Future<void> load() async {
    final ticket=++serial;setState((){busy=true;error='';});
    try {final params=Uri(queryParameters:{'page':'$page',if(query.text.trim().isNotEmpty)'q':query.text.trim(),if(aspect.isNotEmpty)'aspek':aspect}).query;
      final data=await LearningSession.api.request('${widget.teacher?'guru':'siswa'}/materi?$params');
      if(!mounted||ticket!=serial)return;
      setState((){items=List<Map<String,dynamic>>.from(data['data'] as List);more=data['next_page_url']!=null;});
    }catch(e){if(mounted&&ticket==serial)setState(()=>error='$e');}
    finally{if(mounted&&ticket==serial)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(22),children:[
    Text(widget.teacher?'Materi Pembelajaran':'Materi Belajar',style:Theme.of(context).textTheme.headlineMedium),
    const SizedBox(height:8),const Text('Baca, dengarkan, lalu temukan hal baru. Materi dapat dipelajari tanpa memulai latihan.'),
    if(widget.teacher)Align(alignment:Alignment.centerLeft,child:FilledButton.icon(onPressed:()=>Navigator.pushNamed(context,'/guru/materi/tambah'),icon:const Icon(Icons.add),label:const Text('Materi baru'))),
    const SizedBox(height:20),TextField(controller:query,onSubmitted:(_){page=1;load();},decoration:InputDecoration(labelText:'Cari bacaan',suffixIcon:IconButton(onPressed:(){page=1;load();},icon:const Icon(Icons.search)))),
    const SizedBox(height:12),Wrap(spacing:8,runSpacing:8,children:[for(final entry in {'':'Semua',...libraryAspects}.entries)ChoiceChip(label:Text(entry.value),selected:aspect==entry.key,onSelected:(_){aspect=entry.key;page=1;load();})]),
    if(busy)const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()))
    else if(error.isNotEmpty)...[Text(error),TextButton(onPressed:load,child:const Text('Coba lagi'))]
    else if(items.isEmpty)const Padding(padding:EdgeInsets.symmetric(vertical:32),child:Text('Belum ada materi yang sesuai.'))
    else for(final m in items)...[const Divider(),ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.menu_book_rounded),title:Text('${m['title']}'),subtitle:Text('${libraryAspects[m['aspect_code']]} · Tingkat ${m['level']}\n${m['description']??''}'),trailing:const Icon(Icons.arrow_forward_rounded),onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>MaterialReadingPage(id:m['id'] as int,teacher:widget.teacher))))],
    Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,spacing:8,runSpacing:6,children:[TextButton(onPressed:page>1&&!busy?(){page--;load();}:null,child:const Text('Sebelumnya')),Text('Halaman $page'),TextButton(onPressed:more&&!busy?(){page++;load();}:null,child:const Text('Berikutnya'))]),
  ]);
}

class MaterialReadingPage extends StatefulWidget {
  const MaterialReadingPage({super.key,required this.id,this.teacher=false});
  final int id;final bool teacher;
  @override State<MaterialReadingPage> createState()=>_ReadingState();
}
class _ReadingState extends State<MaterialReadingPage> {
  Map<String,dynamic>? material;String error='',audioStatus='checking';bool saving=false;
  @override void initState(){super.initState();load();}
  Future<void> load() async {try{final r=await LearningSession.api.request('${widget.teacher?'guru':'siswa'}/materi/${widget.id}');if(!mounted)return;setState((){material=Map<String,dynamic>.from(r['data'] as Map);error='';audioStatus='checking';});try{final audio=await LearningSession.api.request('learning-audio/material/${widget.id}/content');if(mounted)setState(()=>audioStatus='${(audio['data'] as Map)['status']}');}catch(_){if(mounted)setState(()=>audioStatus='unavailable');}}catch(e){if(mounted)setState(()=>error='$e');}}
  Future<void> finish() async {
    setState(()=>saving=true);
    try{await LearningSession.api.request('siswa/materi/${widget.id}/selesai',body:{});if(mounted)setState(()=>material!['completed_at']=DateTime.now().toIso8601String());}
    catch(e){if(mounted)setState(()=>error='$e');}finally{if(mounted)setState(()=>saving=false);}
  }
  @override Widget build(BuildContext context){
    final m=material;
    final blocks=m==null?<Map<String,dynamic>>[]:materialBlocks(m);
    return Scaffold(appBar:AppBar(title:const Text('Materi belajar'),actions:const[AudioSettingsButton(),ThemeToggle()]),body:SafeArea(child:m==null
      ?Center(child:error.isEmpty?const CircularProgressIndicator():TextButton(onPressed:load,child:Text('$error\nCoba lagi')))
      :ListView(padding:EdgeInsets.symmetric(horizontal:MediaQuery.sizeOf(context).width>1020?(MediaQuery.sizeOf(context).width-960)/2:22,vertical:22),children:[
        MaterialIntroduction(material:m),
        if(m['cover_attachment_id']!=null)MaterialContentBlock(block:{'jenis':'image','lampiran_id':m['cover_attachment_id']}),
        if(audioStatus=='ready')LearningNarrationButton(path:'learning-audio/material/${widget.id}/content')
        else if(audioStatus!='checking')Padding(padding:const EdgeInsets.symmetric(vertical:10),child:Text(audioStatus=='pending'?'Audio bacaan sedang disiapkan. Kamu tetap bisa membaca.':'Audio bacaan belum tersedia. Kamu tetap bisa membaca.',style:Theme.of(context).textTheme.bodySmall)),
        for(var i=0;i<blocks.length;i++)MaterialContentBlock(block:blocks[i],aspect:'${m['aspect_code']}',stageIndex:i,showSource:false,exampleText:materialWorkedExample(blocks)),
        MaterialSources(blocks:blocks),
        if(error.isNotEmpty)Text(error),
        const SizedBox(height:22),
        if(widget.teacher)FilledButton(onPressed:()=>Navigator.pushNamed(context,'/guru/materi/tambah',arguments:widget.id).then((_)=>load()),child:const Text('Ubah materi'))
        else LayoutBuilder(builder:(context,constraints){
          final hasPractice=m['practice_available']==true;
          final stacked=constraints.maxWidth<520;
          final buttonWidth=stacked||!hasPractice?constraints.maxWidth:(constraints.maxWidth-12)/2;
          return Wrap(spacing:12,runSpacing:12,children:[
            SizedBox(width:buttonWidth,child:FilledButton(onPressed:saving||m['completed_at']!=null?null:finish,child:Text(saving?'Menyimpan…':m['completed_at']!=null?'Sudah dipelajari':'Selesai belajar'))),
            if(hasPractice)SizedBox(width:buttonWidth,child:OutlinedButton(onPressed:()=>Navigator.pushNamed(context,'/siswa/latihan/materi',arguments:widget.id),child:const Text('Coba latihan terkait'))),
          ]);
        }),
      ])));
  }
}

class MaterialIntroduction extends StatelessWidget {
  const MaterialIntroduction({super.key,required this.material});
  final Map<String,dynamic> material;
  @override Widget build(BuildContext context){
    final m=material,colors=Theme.of(context).colorScheme;
    final description='${m['description']??''}'.trim(),objectives='${m['objectives']??''}'.trim();
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Container(padding:const EdgeInsets.fromLTRB(24,28,24,28),decoration:BoxDecoration(color:colors.surfaceContainerLow,borderRadius:const BorderRadius.only(topLeft:Radius.circular(28),topRight:Radius.circular(48),bottomLeft:Radius.circular(28),bottomRight:Radius.circular(30))),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('${libraryAspects[m['aspect_code']]} · Tingkat ${m['level']}',style:Theme.of(context).textTheme.labelLarge?.copyWith(color:colors.primary,fontWeight:FontWeight.w800)),
        const SizedBox(height:12),Text('${m['title']}',style:Theme.of(context).textTheme.headlineMedium),
        if(description.isNotEmpty)...[const SizedBox(height:12),Text(description,style:Theme.of(context).textTheme.bodyLarge)],
      ])),const SizedBox(width:12),_AspectMark(aspect:'${m['aspect_code']}',color:colors.primary)])),
      const SizedBox(height:16),
      if(m['estimated_minutes']!=null)Align(alignment:Alignment.centerLeft,child:Chip(avatar:const Icon(Icons.schedule_rounded,size:18),label:Text('Sekitar ${m['estimated_minutes']} menit'))),
      if(objectives.isNotEmpty)Container(margin:const EdgeInsets.symmetric(vertical:18),padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:const BorderRadius.only(topLeft:Radius.circular(16),topRight:Radius.circular(30),bottomLeft:Radius.circular(16),bottomRight:Radius.circular(30))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Yang akan kita pelajari',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),const SizedBox(height:8),Text(objectives)])),
    ]);
  }
}

class _AspectMark extends StatelessWidget {
  const _AspectMark({required this.aspect,required this.color});
  final String aspect;final Color color;
  @override Widget build(BuildContext context)=>Container(constraints:const BoxConstraints(minWidth:68,minHeight:68),padding:const EdgeInsets.all(9),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surface,borderRadius:const BorderRadius.only(topLeft:Radius.circular(32),topRight:Radius.circular(26),bottomLeft:Radius.circular(18),bottomRight:Radius.circular(32))),child:Center(child:Text(const {'huruf':'Aa','suku_kata':'a·ba','kata':'baca','kalimat':'Baca.'}[aspect]??'Aa',style:TextStyle(color:color,fontSize:aspect=='huruf'?28:17,fontWeight:FontWeight.w800))));
}
class MaterialSources extends StatelessWidget {
  const MaterialSources({super.key,required this.blocks});final List<Map<String,dynamic>> blocks;
  @override Widget build(BuildContext context){
    final sources=<String>{};
    for(final block in blocks){final source='${block['sumber']??''} ${block['atribusi']??''}'.trim();if(source.isNotEmpty)sources.add(source);}
    if(sources.isEmpty)return const SizedBox.shrink();
    return Padding(padding:const EdgeInsets.only(top:18),child:Material(type:MaterialType.transparency,child:ExpansionTile(tilePadding:EdgeInsets.zero,title:const Text('Sumber dan atribusi bacaan'),children:[for(final source in sources)Padding(padding:const EdgeInsets.only(bottom:12),child:Align(alignment:Alignment.centerLeft,child:SelectableText(source,style:Theme.of(context).textTheme.bodySmall)))])));
  }
}
Widget? _lessonDemo(String body,String? aspect,ColorScheme colors){
  final textStyle=TextStyle(color:colors.primary,fontWeight:FontWeight.w800,fontSize:30);
  Widget frame(Widget child)=>Container(margin:const EdgeInsets.only(bottom:16),padding:const EdgeInsets.symmetric(horizontal:18,vertical:16),decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:const BorderRadius.only(topLeft:Radius.circular(20),topRight:Radius.circular(30),bottomLeft:Radius.circular(12),bottomRight:Radius.circular(20))),child:child);
  Widget? art(String word){final icon={'buku':Icons.menu_book_rounded,'ikan':Icons.set_meal_rounded,'bola':Icons.sports_soccer_rounded,'pensil':Icons.edit_rounded,'sapu':Icons.cleaning_services_rounded,'mata':Icons.visibility_rounded,'pintu':Icons.door_front_door_rounded}[word.toLowerCase()];return icon==null?null:Container(width:62,height:62,alignment:Alignment.center,decoration:BoxDecoration(color:colors.surface,borderRadius:const BorderRadius.only(topLeft:Radius.circular(23),topRight:Radius.circular(28),bottomLeft:Radius.circular(28),bottomRight:Radius.circular(22))),child:Icon(icon,color:colors.primary,size:36));}
  if(aspect=='huruf'){
    final word=RegExp(r'(?:^|[.!?]\s+)(?:Pada\s+)?kata\s+([a-z]{2,})\b',caseSensitive:false).firstMatch(body)?.group(1)??RegExp(r'^Pada\s+([a-z]{2,}),\s+huruf\b',caseSensitive:false).firstMatch(body)?.group(1);
    if(word!=null){final direction=RegExp(r'\bhuruf\s+(pertama|awal|terakhir|akhir)\b',caseSensitive:false).firstMatch(body)?.group(1)??'';final last=direction.toLowerCase()=='terakhir'||direction.toLowerCase()=='akhir';final letter=RegExp(r'\b(?:huruf\s+(?:pertama|terakhir|awal|akhir)\s+(?:adalah\s+)?|dimulai\s+dengan\s+)([a-z])\b',caseSensitive:false).firstMatch(body)?.group(1);return frame(Wrap(crossAxisAlignment:WrapCrossAlignment.center,spacing:16,runSpacing:10,children:[if(art(word)!=null)art(word)!,Text.rich(TextSpan(children:[for(var i=0;i<word.length;i++)TextSpan(text:word[i],style:textStyle.copyWith(decoration:(last?i==word.length-1:i==0)?TextDecoration.underline:null))])),if(letter!=null)Text('${letter.toUpperCase()}  ${letter.toLowerCase()}',style:textStyle.copyWith(fontSize:23))]));}
  }
  if(aspect=='suku_kata'){
    final match=RegExp(r'\b([a-z]{1,5})\s+dan\s+([a-z]{1,5})\s+membentuk\s+([a-z]{2,})\b',caseSensitive:false).firstMatch(body)??RegExp(r'\b([a-z]{1,5})-([a-z]{1,5})\s+menjadi\s+([a-z]{2,})\b',caseSensitive:false).firstMatch(body);
    if(match!=null&&'${match.group(1)}${match.group(2)}'.toLowerCase()==match.group(3)!.toLowerCase())return frame(Wrap(crossAxisAlignment:WrapCrossAlignment.center,spacing:10,runSpacing:8,children:[for(final part in [match.group(1)!,'+',match.group(2)!,'=',match.group(3)!])Text(part,style:textStyle.copyWith(fontSize:part.length>1?29:20))]));
  }
  if(aspect=='kata'){
    final sentence=RegExp(r'^[^.!?]+[.!?]').firstMatch(body)?.group(0)??body;
    final direct=RegExp(r'^(?:Pada\s+)?kata\s+([a-z]{2,})\b',caseSensitive:false).firstMatch(sentence)?.group(1);
    final initial=RegExp(r'^([A-Z][a-z]{2,})\b').firstMatch(sentence)?.group(1);
    final word=direct??(initial!=null&&!['Pada','Kata','Contoh','Daftar','Lihat','Baca','Amati','Perhatikan','Tunjuk','Bandingkan','Coba','Sebutkan'].contains(initial)?initial:null);
    if(word!=null)return frame(Wrap(crossAxisAlignment:WrapCrossAlignment.center,spacing:14,runSpacing:8,children:[if(art(word)!=null)art(word)!,Text(word,style:textStyle)]));
    if(sentence.length<=130)return frame(Text(sentence,style:textStyle.copyWith(fontSize:23,height:1.45)));
  }
  if(aspect=='kalimat'){
    final actor=RegExp(r'^Pada\s+([A-Z][a-z]+)\s+([^,!?]+),\s+pelakunya\s+\1\b',caseSensitive:false).firstMatch(body);
    if(actor!=null)return frame(Text.rich(TextSpan(children:[TextSpan(text:'${actor.group(1)} ',style:textStyle.copyWith(fontSize:23,decoration:TextDecoration.underline)),TextSpan(text:actor.group(2),style:textStyle.copyWith(fontSize:23))])));
    final sentence=RegExp(r'^[^.!?]+[.!?]').firstMatch(body)?.group(0);
    if(sentence!=null&&sentence.length<=110)return frame(Text(sentence,style:textStyle.copyWith(fontSize:23,height:1.45)));
  }
  return null;
}
Widget? _letterPatternBoard(String example,ColorScheme colors){
  final pair=RegExp(r'^([A-Z])\s+dan\s+([a-z])\s+adalah\s+pasangan').firstMatch(example);
  final name=RegExp(r'\bNama\s+([A-Z][a-z]+)\s+diawali\s+([A-Z])\b').firstMatch(example);
  final compare=RegExp(r'\b([A-Z][a-z]+)\s+dan\s+([a-z]+)\s+memiliki\s+huruf',caseSensitive:false).firstMatch(example)??RegExp(r'\bBandingkan\s+kata\s+([a-z]+)\s+dan\s+([a-z]+)',caseSensitive:false).firstMatch(example);
  if(pair==null&&name==null&&compare==null)return null;
  Widget letter(String value,{bool marked=false})=>Container(constraints:const BoxConstraints(minWidth:43),height:56,alignment:Alignment.center,padding:const EdgeInsets.symmetric(horizontal:8),decoration:BoxDecoration(color:colors.surface,borderRadius:const BorderRadius.only(topLeft:Radius.circular(10),topRight:Radius.circular(17),bottomLeft:Radius.circular(10),bottomRight:Radius.circular(15))),child:Text(value,style:TextStyle(color:marked?colors.primary:colors.onSurface,fontWeight:FontWeight.w800,fontSize:30,decoration:marked?TextDecoration.underline:null)));
  String title='',caption='';List<Widget> lines=[];
  if(pair!=null&&pair.group(1)!.toLowerCase()==pair.group(2)){
    title='Satu huruf, dua bentuk';caption='Keduanya adalah huruf yang sama.';lines=[Wrap(spacing:12,crossAxisAlignment:WrapCrossAlignment.center,children:[Column(children:[letter(pair.group(1)!,marked:true),const Text('Kapital')]),const Icon(Icons.swap_horiz_rounded),Column(children:[letter(pair.group(2)!,marked:true),const Text('Kecil')])])];
  }else if(name!=null&&name.group(1)![0]==name.group(2)){
    title='Nama diawali huruf kapital';caption='Huruf pertama ${name.group(1)} adalah ${name.group(2)}.';lines=[Wrap(spacing:5,runSpacing:5,children:[for(var i=0;i<name.group(1)!.length;i++)letter(name.group(1)![i],marked:i==0)])];
  }else if(compare!=null&&compare.group(1)!.length==compare.group(2)!.length&&compare.group(1)!.length<=10){
    final a=compare.group(1)!,b=compare.group(2)!;title='Bandingkan bentuk kedua kata';caption='Perhatikan posisi huruf yang berbeda.';lines=[for(final word in [a,b])Padding(padding:const EdgeInsets.only(bottom:7),child:Wrap(spacing:5,runSpacing:5,children:[for(var i=0;i<word.length;i++)letter(word[i],marked:a[i].toLowerCase()!=b[i].toLowerCase())]))];
  }else{return null;}
  return Container(margin:const EdgeInsets.only(bottom:22),padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:const BorderRadius.only(topLeft:Radius.circular(28),topRight:Radius.circular(48),bottomLeft:Radius.circular(25),bottomRight:Radius.circular(34))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:TextStyle(color:colors.onPrimaryContainer,fontSize:20,fontWeight:FontWeight.w800)),const SizedBox(height:16),...lines,const SizedBox(height:12),Text(caption,style:TextStyle(color:colors.onPrimaryContainer))]));
}
class MaterialStudyBoard extends StatefulWidget {
  const MaterialStudyBoard({super.key,required this.aspect,required this.example});
  final String? aspect;final String example;
  @override State<MaterialStudyBoard> createState()=>_MaterialStudyBoardState();
}
class _MaterialStudyBoardState extends State<MaterialStudyBoard>{
  int? selected;int step=0;String feedback='';
  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme,example=widget.example,aspect=widget.aspect;
    String title='',prompt='',hint='',success='',detail='';
    List<String> choices=[];int? answer;
    IconData? illustration;
    if(aspect=='huruf'){
      final word=RegExp(r'(?:^|[.!?]\s+)(?:Pada\s+)?kata\s+([a-z]{2,})\b',caseSensitive:false).firstMatch(example)?.group(1)??RegExp(r'^Pada\s+([a-z]{2,}),\s+huruf\b',caseSensitive:false).firstMatch(example)?.group(1)??RegExp(r'^([A-Z][a-z]+)\s+dimulai\s+dengan\s+[a-z]\b').firstMatch(example)?.group(1);
      if(word==null)return _letterPatternBoard(example,colors)??const SizedBox.shrink();
      final last=step>0;
      title='Amati kata $word';prompt=last?'Sekarang ketuk huruf akhir.':'Ketuk huruf awal pada kata ini.';choices=word.split('');answer=last?word.length-1:0;success='Benar, ${choices[answer]} adalah huruf ${last?'akhir':'awal'} $word.';hint='Coba lihat sisi ${last?'kanan':'kiri'} kata $word.';
    }else if(aspect=='suku_kata'){
      final match=RegExp(r'\b([a-z]{1,5})\s+dan\s+([a-z]{1,5})\s+membentuk\s+([a-z]{2,})\b',caseSensitive:false).firstMatch(example)??RegExp(r'\b([a-z]{1,5})-([a-z]{1,5})\s+(?:menjadi|dibaca)\s+([a-z]{2,})\b',caseSensitive:false).firstMatch(example);
      if(match==null||'${match.group(1)}${match.group(2)}'.toLowerCase()!=match.group(3)!.toLowerCase())return const SizedBox.shrink();
      title='Bangun kata ${match.group(3)}';prompt='Ketuk suku kata pertama.';choices=[match.group(1)!,match.group(2)!];answer=0;success='Benar, ${choices.first} adalah suku kata pertama ${match.group(3)}.';hint='Baca bagian di sebelah kiri lebih dulu.';detail='${choices[0]} + ${choices[1]} = ${match.group(3)}';
    }else if(aspect=='kata'){
      final sentence=RegExp(r'^[^.!?]+[.!?]').firstMatch(example)?.group(0)??'';
      final word=RegExp(r'^(?:Pada\s+)?kata\s+([a-z]{2,})\b',caseSensitive:false).firstMatch(sentence)?.group(1)??RegExp(r'^([A-Z][a-z]{2,})\b').firstMatch(sentence)?.group(1);
      if(word==null||['Pada','Kata','Contoh','Daftar','Baca','Lihat'].contains(word))return const SizedBox.shrink();
      title='Kenali kata dalam bacaan';detail=word;prompt=sentence;illustration={'buku':Icons.menu_book_rounded,'ikan':Icons.set_meal_rounded,'bola':Icons.sports_soccer_rounded,'pensil':Icons.edit_rounded,'sapu':Icons.cleaning_services_rounded,'mata':Icons.visibility_rounded,'pintu':Icons.door_front_door_rounded}[word.toLowerCase()];
    }else if(aspect=='kalimat'){
      final actor=RegExp(r'^Pada\s+([A-Z][a-z]+)\s+([^,!?]+),\s+pelakunya\s+\1\b',caseSensitive:false).firstMatch(example);
      final sentence=actor!=null?'${actor.group(1)} ${actor.group(2)}':RegExp(r'^[^.!?]+[.!?]').firstMatch(example)?.group(0);
      if(sentence==null||sentence.length>100)return const SizedBox.shrink();
      title='Baca menurut urutan';choices=sentence.split(RegExp(r'\s+'));if(actor!=null){answer=0;prompt='Siapa yang melakukan kegiatan? Ketuk namanya.';success='Benar, ${actor.group(1)} adalah pelakunya.';hint='Cari nama orang yang melakukan kegiatan.';}
    }else{return const SizedBox.shrink();}
    Widget tile(String label,int index){final active=selected==index,correct=active&&answer==index,foundFirst=aspect=='huruf'&&step>0&&index==0;final shape=const RoundedRectangleBorder(borderRadius:BorderRadius.only(topLeft:Radius.circular(15),topRight:Radius.circular(22),bottomLeft:Radius.circular(15),bottomRight:Radius.circular(20)));if(answer==null)return Container(constraints:const BoxConstraints(minWidth:58,minHeight:62),alignment:Alignment.center,padding:const EdgeInsets.symmetric(horizontal:15,vertical:12),decoration:ShapeDecoration(color:colors.surface,shape:shape),child:Text(label,style:TextStyle(color:colors.onSurface,fontSize:aspect=='kalimat'?20:30,fontWeight:FontWeight.w800)));return ConstrainedBox(constraints:const BoxConstraints(minWidth:58,minHeight:62),child:OutlinedButton(onPressed:()=>setState((){selected=index;feedback=index==answer?success:hint;if(index==answer&&aspect=='huruf'&&step==0)step=1;}),style:OutlinedButton.styleFrom(backgroundColor:correct?colors.primary:colors.surface,foregroundColor:correct?colors.onPrimary:colors.onSurface,side:BorderSide(color:active||foundFirst?colors.primary:colors.outlineVariant,width:active||foundFirst?2:1),padding:const EdgeInsets.symmetric(horizontal:15,vertical:12),shape:shape),child:Text(label,style:TextStyle(fontSize:aspect=='kalimat'?20:30,fontWeight:FontWeight.w800,decoration:foundFirst?TextDecoration.underline:null))));}
    return Container(margin:const EdgeInsets.only(bottom:22),padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:const BorderRadius.only(topLeft:Radius.circular(28),topRight:Radius.circular(48),bottomLeft:Radius.circular(25),bottomRight:Radius.circular(34))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800,color:colors.onPrimaryContainer)),const SizedBox(height:12),
      if(aspect=='kata')Row(children:[if(illustration!=null)...[Container(width:72,height:72,alignment:Alignment.center,decoration:BoxDecoration(color:colors.surface,borderRadius:BorderRadius.circular(28)),child:Icon(illustration,color:colors.primary,size:40)),const SizedBox(width:16)],Flexible(child:Text(detail,style:Theme.of(context).textTheme.headlineMedium?.copyWith(color:colors.primary,fontWeight:FontWeight.w800)))])
      else Wrap(spacing:8,runSpacing:8,crossAxisAlignment:WrapCrossAlignment.center,children:[for(var i=0;i<choices.length;i++)...[tile(choices[i],i),if(aspect=='kalimat'&&i<choices.length-1)Icon(Icons.arrow_forward_rounded,color:colors.primary,size:20)]]),
      if(aspect=='suku_kata')Padding(padding:const EdgeInsets.only(top:12),child:Text(detail,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800,color:colors.primary))),
      if(prompt.isNotEmpty)Padding(padding:const EdgeInsets.only(top:14),child:Text(prompt,style:Theme.of(context).textTheme.bodyLarge?.copyWith(color:colors.onPrimaryContainer))),
      if(feedback.isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),child:Text(feedback,style:Theme.of(context).textTheme.bodyMedium?.copyWith(color:colors.onPrimaryContainer,fontWeight:FontWeight.w800))),
    ]));
  }
}
class MaterialPracticeBoard extends StatefulWidget {
  const MaterialPracticeBoard({super.key,required this.aspect,required this.body});
  final String? aspect;final String body;
  @override State<MaterialPracticeBoard> createState()=>_MaterialPracticeBoardState();
}
class _MaterialPracticeBoardState extends State<MaterialPracticeBoard>{
  String? selected;
  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme,body=widget.body,aspect=widget.aspect;
    String title='',instruction='';List<String> words=[];
    if(aspect=='huruf'){
      final phrase=RegExp(r'\bBaca(?:lah)?\s+kata\s+([^.!?]+)',caseSensitive:false).firstMatch(body)?.group(1);
      if(phrase==null)return const SizedBox.shrink();
      words=RegExp(r'[a-z]{2,}',caseSensitive:false).allMatches(phrase).map((m)=>m.group(0)!).where((w)=>!['dan','atau','lalu','dengan','kata'].contains(w.toLowerCase())).take(5).toList();
      if(words.length<2)return const SizedBox.shrink();
      title='Jelajahi huruf dalam kata';instruction='Ketuk satu kata, lalu perhatikan kedua ujungnya.';
    }else if(aspect=='suku_kata'){
      final match=RegExp(r'\b(?:Baca|Satukan)\s+([a-z]{1,5})\s+(?:dan|dengan)\s+([a-z]{1,5})\b',caseSensitive:false).firstMatch(body)??RegExp(r'\b([a-z]{1,5})-([a-z]{1,5})\b',caseSensitive:false).firstMatch(body);
      if(match==null)return const SizedBox.shrink();
      title='Baca satu bagian demi satu';instruction='Ucapkan tiap bagian, lalu baca bersama sebagai satu kata.';words=[match.group(1)!,match.group(2)!];
    }else if(aspect=='kata'){
      final word=RegExp(r'^Baca(?:lah)?\s+(?:kata\s+)?([a-z]{2,})\b',caseSensitive:false).firstMatch(body)?.group(1);
      if(word==null||['itu','ini','yang','tersebut','lagi','kembali'].contains(word.toLowerCase()))return const SizedBox.shrink();
      title='Kata yang kamu baca';instruction='Baca kata ini, lalu lakukan petunjuk di bawahnya.';words=[word];
    }else if(aspect=='kalimat'){
      final sentence=RegExp(r'\bBaca\s+([^.!?]+[.!?])',caseSensitive:false).firstMatch(body)?.group(1);
      if(sentence==null||sentence.length>100)return const SizedBox.shrink();
      title='Baca kalimat ini';instruction='Ikuti urutan kata, lalu jawab petunjuk di bawahnya.';words=sentence.split(RegExp(r'\s+'));
    }else{return const SizedBox.shrink();}
    return Container(margin:const EdgeInsets.only(bottom:18),padding:const EdgeInsets.all(19),decoration:BoxDecoration(color:colors.primaryContainer,border:Border(left:BorderSide(color:colors.primary,width:3)),borderRadius:const BorderRadius.only(topLeft:Radius.circular(7),topRight:Radius.circular(27),bottomLeft:Radius.circular(22),bottomRight:Radius.circular(7))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:Theme.of(context).textTheme.titleMedium?.copyWith(color:colors.onPrimaryContainer,fontWeight:FontWeight.w800)),const SizedBox(height:12),Wrap(crossAxisAlignment:WrapCrossAlignment.center,spacing:8,runSpacing:8,children:[for(var i=0;i<words.length;i++)...[if(aspect=='huruf')OutlinedButton(onPressed:()=>setState(()=>selected=words[i]),style:OutlinedButton.styleFrom(backgroundColor:colors.surface,foregroundColor:colors.onSurface,side:BorderSide(color:selected==words[i]?colors.primary:colors.outlineVariant),minimumSize:const Size(48,48)),child:Text(words[i],style:const TextStyle(fontSize:20,fontWeight:FontWeight.w800)))else Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),decoration:BoxDecoration(color:colors.surface,borderRadius:BorderRadius.circular(17)),child:Text(words[i],style:TextStyle(color:colors.onSurface,fontSize:aspect=='kalimat'?19:24,fontWeight:FontWeight.w800))),if(aspect=='suku_kata'&&i==0)Text('+',style:TextStyle(color:colors.primary,fontSize:24,fontWeight:FontWeight.w800)),if(aspect=='kalimat'&&i<words.length-1)Icon(Icons.arrow_forward_rounded,color:colors.primary,size:18)]]),const SizedBox(height:12),Text(instruction,style:Theme.of(context).textTheme.bodyMedium?.copyWith(color:colors.onPrimaryContainer)),if(selected!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text('$selected: huruf awal ${selected![0]}, huruf akhir ${selected![selected!.length-1]}.',style:Theme.of(context).textTheme.bodyMedium?.copyWith(color:colors.onPrimaryContainer,fontWeight:FontWeight.w800)))]));
  }
}
List<String> _readingParagraphs(String text){
  final sentences=text.trim().split(RegExp(r'(?<=[.!?])\s+')).where((part)=>part.isNotEmpty).toList();
  if(sentences.length<4)return [text];
  return [for(var i=0;i<sentences.length;i+=2)sentences.skip(i).take(2).join(' ')];
}
class MaterialContentBlock extends StatefulWidget {
  const MaterialContentBlock({super.key,required this.block,this.aspect,this.stageIndex=0,this.showSource=true,this.exampleText=''});final Map<String,dynamic> block;final String? aspect;final int stageIndex;final bool showSource;final String exampleText;
  @override State<MaterialContentBlock> createState()=>_ContentBlockState();
}
class _ContentBlockState extends State<MaterialContentBlock> with RouteAware,WidgetsBindingObserver {
  Uint8List? bytes;String error='',checkFeedback='';bool busy=false,playing=false,showYoutube=true;final player=AudioPlayer();VideoPlayerController? video;ModalRoute<void>? route;
  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);LearningAudioFocus.register(this,stop);AudioPreferences.instance.addListener(preferences);player.onPlayerComplete.listen((_){if(mounted)setState(()=>playing=false);});
    if(widget.block['jenis']=='image')load();
  }
  @override void didChangeDependencies(){super.didChangeDependencies();final next=ModalRoute.of(context);if(route!=next){learningRouteObserver.unsubscribe(this);route=next;if(next!=null)learningRouteObserver.subscribe(this,next);}}
  @override void didPushNext(){stop();if(mounted)setState(()=>showYoutube=false);}
  @override void didPopNext(){if(mounted)setState(()=>showYoutube=true);}
  @override void didChangeAppLifecycleState(AppLifecycleState state){if(state!=AppLifecycleState.resumed)stop();}
  Future<void> stop() async {await player.pause();await video?.pause();if(mounted)setState(()=>playing=false);}
  void preferences(){unawaited(player.setVolume(AudioPreferences.instance.effectiveVolume));unawaited(player.setPlaybackRate(AudioPreferences.instance.speed));video?.setVolume(AudioPreferences.instance.effectiveVolume);video?.setPlaybackSpeed(AudioPreferences.instance.speed);}
  Future<void> load() async {
    if(busy)return;setState((){busy=true;error='';});
    try{final id=widget.block['lampiran_id'];if(id!=null)bytes??=await LearningSession.api.download('lampiran/$id');
      if(!mounted)return;
      final kind=widget.block['jenis'];
      if(kind=='pdf')await openPrivatePdf(bytes!);
      if(kind=='audio'){if(playing){await stop();}else{await LearningAudioFocus.claim(this);await player.setSource(BytesSource(bytes!));preferences();await player.resume();if(mounted)setState(()=>playing=true);}}
      if(kind=='video'){if(video==null){video=VideoPlayerController.networkUrl(Uri.parse(widget.block['url'] as String));await video!.initialize();}if(!mounted)return;if(playing){await stop();}else{await LearningAudioFocus.claim(this);preferences();await video!.play();setState(()=>playing=true);}}
      if(kind=='youtube'){final id=youtubeId(widget.block['url'] as String);if(id==null)throw StateError('Tautan video tidak valid.');final uri=Uri.https('www.youtube.com','/watch',{'v':id});await stop();if(!await launchUrl(uri,mode:LaunchMode.externalApplication))throw StateError('Video belum dapat dibuka.');}
    }catch(e){if(mounted)setState(()=>error='Media belum dapat dibuka: $e');}finally{if(mounted)setState(()=>busy=false);}
  }
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);learningRouteObserver.unsubscribe(this);LearningAudioFocus.unregister(this);AudioPreferences.instance.removeListener(preferences);player.dispose();video?.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final b=widget.block,kind=b['jenis'];
    final colors=Theme.of(context).colorScheme;
    if(kind=='animation')return MaterialAnimation(block:b);
    if(kind=='text'){
      final original='${b['teks']??''}';
      final prefix=RegExp(r'^(Contoh dan pembahasan|Coba bersama pendamping|Periksa setelah mencoba)\s*\n').firstMatch(original)?.group(1)??'';
      final heading='${b['keterangan']??prefix}';
      final raw=prefix.isEmpty?original:original.substring(original.indexOf('\n')+1);
      final lower=heading.toLowerCase();
      final stage=lower.contains('pahami')||lower.contains('kenali')?'understand':lower.contains('contoh')||lower.contains('bandingkan')||lower.contains('pola')?'example':lower.contains('rangkuman')||lower.contains('ingat')?'summary':lower.contains('coba')||lower.contains('latih')||lower.contains('periksa')?'try':widget.stageIndex==0?'understand':'read';
      final stageLabel={'understand':'Pahami Dulu','example':'Lihat Contoh','try':'Coba Sendiri','summary':'Rangkuman'}[stage]??heading;
      final example=stage=='example';
      final match=example?RegExp(r'^([^.!?]+[.!?])(?:\s+|$)').firstMatch(raw):null;
      final lead=match?.group(1);
      final demo=example?_lessonDemo(raw,widget.aspect,colors):null;
      final rest=match==null||demo!=null?raw:raw.substring(match.end);
      final summaryLines=rest.split(RegExp(r'\r?\n')).map((line)=>line.trim()).where((line)=>line.isNotEmpty).toList();
      final summaryPoints=summaryLines.where((line)=>line.startsWith('• ')).map((line)=>line.substring(2)).toList();
      final summaryExample=summaryLines.where((line)=>line.startsWith('Contoh: ')).firstOrNull;
      final summaryTip=summaryLines.where((line)=>line.startsWith('Tips: ')).firstOrNull;
      return Container(margin:const EdgeInsets.symmetric(vertical:9),padding:EdgeInsets.all(example?22:8),decoration:BoxDecoration(color:example?colors.surfaceContainerLow:null,border:example?Border.all(color:colors.outlineVariant):Border(bottom:BorderSide(color:colors.outlineVariant)),borderRadius:example?const BorderRadius.only(topLeft:Radius.circular(26),topRight:Radius.circular(30),bottomLeft:Radius.circular(18),bottomRight:Radius.circular(30)):null),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        if(stageLabel.isNotEmpty)...[Container(padding:const EdgeInsets.symmetric(horizontal:13,vertical:7),decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:const BorderRadius.only(topLeft:Radius.circular(10),topRight:Radius.circular(18),bottomLeft:Radius.circular(10),bottomRight:Radius.circular(10))),child:Semantics(header:true,child:Text(stageLabel,style:Theme.of(context).textTheme.labelLarge?.copyWith(color:colors.onPrimaryContainer,fontWeight:FontWeight.w800)))),const SizedBox(height:14)],
        if(heading.isNotEmpty&&heading!=prefix&&heading.toLowerCase()!=stageLabel.toLowerCase())...[Text(heading,style:Theme.of(context).textTheme.titleLarge?.copyWith(color:colors.primary,fontWeight:FontWeight.w800)),const SizedBox(height:14)],
        if(stage=='try'&&lower.contains('periksa'))Material(type:MaterialType.transparency,child:ExpansionTile(tilePadding:EdgeInsets.zero,title:Text('Cocokkan bacaanmu',style:Theme.of(context).textTheme.titleSmall?.copyWith(color:colors.primary,fontWeight:FontWeight.w800)),children:[Align(alignment:Alignment.centerLeft,child:SelectableText(rest,style:Theme.of(context).textTheme.bodyLarge?.copyWith(height:1.65,fontSize:18))),const SizedBox(height:10),Wrap(spacing:8,runSpacing:8,children:[OutlinedButton(onPressed:()=>setState(()=>checkFeedback='Bagus! Lanjutkan membaca bagian berikutnya.'),child:const Text('Sudah sesuai')),OutlinedButton(onPressed:()=>setState(()=>checkFeedback='Tidak apa-apa. Baca contoh sekali lagi, lalu coba kembali.'),child:const Text('Coba baca lagi'))]),if(checkFeedback.isNotEmpty)Padding(padding:const EdgeInsets.only(top:10),child:Text(checkFeedback,style:Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w700))),const SizedBox(height:10),Align(alignment:Alignment.centerLeft,child:Text('Latihan ini tidak memengaruhi nilai.',style:Theme.of(context).textTheme.bodySmall))]))
        else if(stage=='summary'&&summaryPoints.isNotEmpty)...[
          for(final point in summaryPoints)Padding(padding:const EdgeInsets.only(bottom:12),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Padding(padding:const EdgeInsets.only(top:10,right:12),child:Icon(Icons.circle,size:9,color:colors.primary)),Expanded(child:SelectableText(point,style:Theme.of(context).textTheme.bodyLarge?.copyWith(height:1.55,fontSize:18)))])),
          if(summaryExample!=null)Container(margin:const EdgeInsets.only(top:6),padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:colors.surfaceContainerLow,borderRadius:const BorderRadius.only(topLeft:Radius.circular(16),topRight:Radius.circular(24),bottomLeft:Radius.circular(12),bottomRight:Radius.circular(16))),child:SelectableText(summaryExample,style:Theme.of(context).textTheme.bodyLarge?.copyWith(height:1.5))),
          if(summaryTip!=null)Padding(padding:const EdgeInsets.only(top:14),child:SelectableText(summaryTip,style:Theme.of(context).textTheme.bodyMedium?.copyWith(color:colors.onSurfaceVariant,height:1.5))),
        ]
        else ...[for(final visual in [demo].whereType<Widget>())visual,
          if(stage=='understand'&&widget.exampleText.isNotEmpty)MaterialStudyBoard(aspect:widget.aspect,example:widget.exampleText),
          if(stage=='try')MaterialPracticeBoard(aspect:widget.aspect,body:raw),
          if(lead!=null&&demo==null)...[Container(padding:const EdgeInsets.symmetric(horizontal:18,vertical:12),decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:const BorderRadius.only(topLeft:Radius.circular(16),topRight:Radius.circular(22),bottomLeft:Radius.circular(8),bottomRight:Radius.circular(16))),child:SelectableText(lead,style:Theme.of(context).textTheme.titleLarge?.copyWith(height:1.4,fontWeight:FontWeight.w700))),const SizedBox(height:12)],
          for(final paragraph in _readingParagraphs(rest))Padding(padding:const EdgeInsets.only(bottom:12),child:SelectableText(paragraph,style:Theme.of(context).textTheme.bodyLarge?.copyWith(height:1.65,fontSize:18)))],
        if(widget.showSource&&(b['sumber']!=null||b['atribusi']!=null))...[const SizedBox(height:10),Material(type:MaterialType.transparency,child:ExpansionTile(tilePadding:EdgeInsets.zero,childrenPadding:EdgeInsets.zero,title:Text('Lihat sumber bacaan',style:Theme.of(context).textTheme.bodySmall?.copyWith(decoration:TextDecoration.underline)),children:[Align(alignment:Alignment.centerLeft,child:Text('${b['sumber']??''} ${b['atribusi']??''}',style:Theme.of(context).textTheme.bodySmall))]))],
      ]));
    }
    return Padding(padding:const EdgeInsets.symmetric(vertical:16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      if(kind=='youtube'||kind=='video')Padding(padding:const EdgeInsets.only(bottom:12),child:Text('Video Pembelajaran',style:Theme.of(context).textTheme.titleSmall?.copyWith(color:colors.primary,fontWeight:FontWeight.w800))),
      if(kind=='image'&&bytes!=null)Image.memory(bytes!,fit:BoxFit.contain,errorBuilder:(_,_,_)=>const Text('Gambar tidak dapat dibaca.'))
      else ...[if(showYoutube && kind=='youtube' && youtubeId('${b['url']}')!=null) youtubeEmbed(youtubeId('${b['url']}')!),if(video?.value.isInitialized==true)AspectRatio(aspectRatio:video!.value.aspectRatio,child:VideoPlayer(video!)),OutlinedButton.icon(onPressed:busy?null:load,icon:Icon(kind=='pdf'?Icons.picture_as_pdf_outlined:playing?Icons.pause_rounded:Icons.play_arrow_rounded),label:Text(busy?'Memuat…':kind=='pdf'?'Buka PDF':playing?'Jeda':kind=='youtube'?'Tonton di YouTube':kind=='image'?'Muat gambar':'Putar'))],
      if(error.isNotEmpty)Text(error),if(b['keterangan']!=null)Text('${b['keterangan']}',style:Theme.of(context).textTheme.titleSmall),
      if(widget.showSource&&(b['sumber']!=null||b['atribusi']!=null))Text('Sumber: ${b['sumber']??''} ${b['atribusi']??''}',style:Theme.of(context).textTheme.bodySmall),
    ]));
  }
}
