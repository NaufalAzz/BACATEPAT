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
import 'private_document_native.dart' if (dart.library.js_interop) 'private_document_web.dart';

const libraryAspects = {'huruf':'Huruf','suku_kata':'Suku Kata','kata':'Kata','kalimat':'Kalimat'};
List<Map<String,dynamic>> materialBlocks(Map<String,dynamic> material) {
  final raw = material['content_blocks'];
  return raw == null ? [{'jenis':'text','teks':material['content'] ?? ''}] : List<Map<String,dynamic>>.from(raw is String ? jsonDecode(raw) as List : raw as List);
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
    const SizedBox(height:12),Wrap(spacing:8,children:[for(final entry in {'':'Semua',...libraryAspects}.entries)ChoiceChip(label:Text(entry.value),selected:aspect==entry.key,onSelected:(_){aspect=entry.key;page=1;load();})]),
    if(busy)const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()))
    else if(error.isNotEmpty)...[Text(error),TextButton(onPressed:load,child:const Text('Coba lagi'))]
    else if(items.isEmpty)const Padding(padding:EdgeInsets.symmetric(vertical:32),child:Text('Belum ada materi yang sesuai.'))
    else for(final m in items)...[const Divider(),ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.menu_book_rounded),title:Text('${m['title']}'),subtitle:Text('${libraryAspects[m['aspect_code']]} · Tingkat ${m['level']}\n${m['description']??''}'),trailing:const Icon(Icons.arrow_forward_rounded),onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>MaterialReadingPage(id:m['id'] as int,teacher:widget.teacher))))],
    Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[TextButton(onPressed:page>1&&!busy?(){page--;load();}:null,child:const Text('Sebelumnya')),Text('Halaman $page'),TextButton(onPressed:more&&!busy?(){page++;load();}:null,child:const Text('Berikutnya'))]),
  ]);
}

class MaterialReadingPage extends StatefulWidget {
  const MaterialReadingPage({super.key,required this.id,this.teacher=false});
  final int id;final bool teacher;
  @override State<MaterialReadingPage> createState()=>_ReadingState();
}
class _ReadingState extends State<MaterialReadingPage> {
  Map<String,dynamic>? material;String error='';bool saving=false;
  @override void initState(){super.initState();load();}
  Future<void> load() async {try{final r=await LearningSession.api.request('${widget.teacher?'guru':'siswa'}/materi/${widget.id}');if(mounted)setState((){material=Map<String,dynamic>.from(r['data'] as Map);error='';});}catch(e){if(mounted)setState(()=>error='$e');}}
  Future<void> finish() async {
    setState(()=>saving=true);
    try{await LearningSession.api.request('siswa/materi/${widget.id}/selesai',body:{});if(mounted)setState(()=>material!['completed_at']=DateTime.now().toIso8601String());}
    catch(e){if(mounted)setState(()=>error='$e');}finally{if(mounted)setState(()=>saving=false);}
  }
  @override Widget build(BuildContext context){final m=material;return Scaffold(appBar:AppBar(title:const Text('Materi belajar'),actions:const[AudioSettingsButton(),ThemeToggle()]),body:SafeArea(child:m==null?Center(child:error.isEmpty?const CircularProgressIndicator():TextButton(onPressed:load,child:Text('$error\nCoba lagi'))):ListView(padding:const EdgeInsets.all(22),children:[
    Text('${libraryAspects[m['aspect_code']]} · Tingkat ${m['level']}',style:Theme.of(context).textTheme.labelLarge),const SizedBox(height:12),Text('${m['title']}',style:Theme.of(context).textTheme.headlineMedium),
    if(m['cover_attachment_id']!=null)MaterialContentBlock(block:{'jenis':'image','lampiran_id':m['cover_attachment_id']}),
    if(m['description']!=null)Padding(padding:const EdgeInsets.symmetric(vertical:14),child:Text('${m['description']}')),
    if(m['estimated_minutes']!=null)Text('Sekitar ${m['estimated_minutes']} menit'),
    if(m['objectives']!=null)Padding(padding:const EdgeInsets.symmetric(vertical:20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Yang akan kita pelajari',style:Theme.of(context).textTheme.titleMedium),const SizedBox(height:8),Text('${m['objectives']}')])),
    LearningNarrationButton(path:'learning-audio/material/${widget.id}/content'),
    for(final block in materialBlocks(m))MaterialContentBlock(block:block),
    if(error.isNotEmpty)Text(error),
    if(widget.teacher)FilledButton(onPressed:()=>Navigator.pushNamed(context,'/guru/materi/tambah',arguments:widget.id).then((_)=>load()),child:const Text('Ubah materi'))
    else ...[FilledButton(onPressed:saving||m['completed_at']!=null?null:finish,child:Text(saving?'Menyimpan…':m['completed_at']!=null?'Sudah dipelajari':'Selesai belajar')),
      if(m['practice_available']==true)OutlinedButton(onPressed:()=>Navigator.pushNamed(context,'/siswa/latihan/materi',arguments:widget.id),child:const Text('Coba latihan terkait'))],
  ])));}
}

class MaterialContentBlock extends StatefulWidget {
  const MaterialContentBlock({super.key,required this.block});final Map<String,dynamic> block;
  @override State<MaterialContentBlock> createState()=>_ContentBlockState();
}
class _ContentBlockState extends State<MaterialContentBlock> with RouteAware,WidgetsBindingObserver {
  Uint8List? bytes;String error='';bool busy=false,playing=false;final player=AudioPlayer();VideoPlayerController? video;ModalRoute<void>? route;
  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);LearningAudioFocus.register(this,stop);AudioPreferences.instance.addListener(preferences);player.onPlayerComplete.listen((_){if(mounted)setState(()=>playing=false);});
    if(widget.block['jenis']=='image')load();
  }
  @override void didChangeDependencies(){super.didChangeDependencies();final next=ModalRoute.of(context);if(route!=next){learningRouteObserver.unsubscribe(this);route=next;if(next!=null)learningRouteObserver.subscribe(this,next);}}
  @override void didPushNext(){stop();}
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
      if(kind=='youtube'){final uri=Uri.parse(widget.block['url'] as String);if(uri.scheme!='https'||!['www.youtube-nocookie.com','youtube.com','www.youtube.com','youtu.be'].contains(uri.host))throw StateError('Tautan video tidak valid.');await stop();if(!await launchUrl(uri,mode:LaunchMode.externalApplication))throw StateError('Video belum dapat dibuka.');}
    }catch(e){if(mounted)setState(()=>error='Media belum dapat dibuka: $e');}finally{if(mounted)setState(()=>busy=false);}
  }
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);learningRouteObserver.unsubscribe(this);LearningAudioFocus.unregister(this);AudioPreferences.instance.removeListener(preferences);player.dispose();video?.dispose();super.dispose();}
  @override Widget build(BuildContext context){final b=widget.block,kind=b['jenis'];return Padding(padding:const EdgeInsets.symmetric(vertical:16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    if(kind=='text')SelectableText('${b['teks']??''}',style:const TextStyle(fontSize:18,height:1.75))
    else if(kind=='image'&&bytes!=null)Image.memory(bytes!,fit:BoxFit.contain,errorBuilder:(_,_,_)=>const Text('Gambar tidak dapat dibaca.'))
    else ...[if(video?.value.isInitialized==true)AspectRatio(aspectRatio:video!.value.aspectRatio,child:VideoPlayer(video!)),OutlinedButton.icon(onPressed:busy?null:load,icon:Icon(kind=='pdf'?Icons.picture_as_pdf_outlined:playing?Icons.pause_rounded:Icons.play_arrow_rounded),label:Text(busy?'Memuat…':kind=='pdf'?'Buka PDF':playing?'Jeda':kind=='youtube'?'Tonton di YouTube':kind=='image'?'Muat gambar':'Putar'))],
    if(error.isNotEmpty)Text(error),if(b['keterangan']!=null)Text('${b['keterangan']}'),
    if(b['sumber']!=null||b['atribusi']!=null)Text('Sumber: ${b['sumber']??''} ${b['atribusi']??''}',style:Theme.of(context).textTheme.bodySmall),
  ]));}
}
