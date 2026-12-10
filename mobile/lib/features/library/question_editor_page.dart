import 'dart:convert';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import '../../core/api/learning_session.dart';
import '../../core/components/theme_toggle.dart';
import '../teacher/teacher_demo_store.dart';
import 'material_library_page.dart';

const structuredQuestionTypes={
  'multiple_choice':('pilihan_ganda','Pilihan ganda'),'oral_reading':('baca_lisan','Baca lisan'),
  'short_answer':('jawaban_singkat','Jawaban singkat'),'essay':('esai','Esai'),
  'audio_comprehension':('pemahaman_audio','Pemahaman audio'),'word_arrangement':('susun_kata','Susun kata'),
  'matching':('menjodohkan','Menjodohkan'),'true_false':('benar_salah','Benar atau salah'),
};
class QuestionEditorPage extends StatefulWidget {
  const QuestionEditorPage({super.key,this.id});final int? id;
  @override State<QuestionEditorPage> createState()=>_QuestionEditorState();
}
class _QuestionEditorState extends State<QuestionEditorPage> {
  final form=GlobalKey<FormState>();
  final fields={for(final k in ['pertanyaan','stimulus','petunjuk','umpan_balik','opsi','kunci_jawaban','teks_target','jawaban','pasangan','rubrik','contoh_jawaban','skor_maksimal'])k:TextEditingController()};
  String type='pilihan_ganda',aspect='huruf',usage='keduanya',error='';int level=1;int? material;String? audioId,imageId;bool loading=true,busy=false;
  @override void initState(){super.initState();fields['skor_maksimal']!.text='100';load();}
  @override void dispose(){for(final c in fields.values){c.dispose();}super.dispose();}
  bool loadFailed=false;
  Future<void> load() async{try{if(widget.id!=null){final q=(await LearningSession.api.request('guru/soal/${widget.id}'))['data'] as Map<String,dynamic>;final raw=q['assessment'];final a=raw is String?jsonDecode(raw) as Map<String,dynamic>:raw as Map<String,dynamic>? ?? {};
    type=structuredQuestionTypes[q['question_type']]!.$1;aspect=q['aspect_code'] as String;level=q['level'] as int;usage={'practice':'latihan','diagnostic':'diagnostik','both':'keduanya'}[q['usage_scope']]!;material=q['material_id'] as int?;audioId=a['audio_id'] as String?;imageId=a['gambar_id'] as String?;
    for(final e in {'pertanyaan':'prompt','stimulus':'stimulus_text','petunjuk':'hint','umpan_balik':'explanation','teks_target':'target_text'}.entries){fields[e.key]!.text=q[e.value] as String? ?? '';}
    final options=List<Map<String,dynamic>>.from(q['options'] as List);fields['opsi']!.text=options.map((o)=>o['option_text']).join('\n');fields['kunci_jawaban']!.text=options.where((o)=>o['is_correct']==1).firstOrNull?['option_text'] as String? ?? '';
    fields['jawaban']!.text=(a['jawaban'] as List? ?? []).join('\n');fields['pasangan']!.text=(a['pasangan'] as List? ?? []).map((p)=>'${p['kiri']} | ${p['kanan']}').join('\n');for(final k in ['rubrik','contoh_jawaban','skor_maksimal']){fields[k]!.text='${a[k]??(k=='skor_maksimal'?100:'')}';}
  }}catch(e){loadFailed=true;error='$e';}finally{if(mounted)setState(()=>loading=false);}}
  Future<void> upload(bool audio) async{final file=await openFile(acceptedTypeGroups:[XTypeGroup(label:audio?'Audio':'Gambar',extensions:audio?['mp3','m4a','wav']:['jpg','jpeg','png','webp'])]);if(file==null||!mounted)return;setState(()=>busy=true);try{if(await file.length()>20*1024*1024)throw StateError('Ukuran maksimal 20 MB.');final ext=file.name.split('.').last.toLowerCase();final mime={'jpg':'image/jpeg','jpeg':'image/jpeg','png':'image/png','webp':'image/webp','mp3':'audio/mpeg','m4a':'audio/mp4','wav':'audio/wav'}[ext]!;final id=await LearningSession.api.uploadLearningAttachment(await file.readAsBytes(),file.name,mime);if(mounted)setState((){if(audio){audioId=id;}else{imageId=id;}});}catch(e){if(mounted)setState(()=>error='$e');}finally{if(mounted)setState(()=>busy=false);}}
  Future<void> save() async{
    if(loadFailed||!form.currentState!.validate()||busy)return;setState((){busy=true;error='';});
    try{String value(String k)=>fields[k]!.text.trim();List<String> lines(String k)=>value(k).split('\n').map((s)=>s.trim()).where((s)=>s.isNotEmpty).toList();
      final assessment=<String,dynamic>{'skor_maksimal':num.tryParse(value('skor_maksimal')),if(imageId!=null)'gambar_id':imageId};
      if(type=='esai')assessment.addAll({'rubrik':value('rubrik'),'contoh_jawaban':value('contoh_jawaban')});if(['jawaban_singkat','susun_kata'].contains(type))assessment['jawaban']=lines('jawaban');if(type=='pemahaman_audio')assessment['audio_id']=audioId;if(type=='menjodohkan')assessment['pasangan']=lines('pasangan').map((line){final parts=line.split('|');return {'kiri':parts.first.trim(),'kanan':parts.length==2?parts.last.trim():''};}).toList();
      final data=<String,dynamic>{for(final k in ['pertanyaan','stimulus','petunjuk','umpan_balik'])k:value(k),'aspek':aspect,'tingkat_kesulitan':level,'tipe':type,'penggunaan':usage,'materi_id':material,'penilaian':assessment};
      if(['pilihan_ganda','pemahaman_audio'].contains(type))data['opsi_jawaban']=lines('opsi');if(['pilihan_ganda','pemahaman_audio','benar_salah'].contains(type))data['kunci_jawaban']=value('kunci_jawaban');if(type=='baca_lisan')data['teks_target']=value('teks_target');
      await LearningSession.api.request('guru/soal${widget.id==null?'':'/${widget.id}'}',method:widget.id==null?'POST':'PUT',body:data);await LearningSession.refresh();if(mounted)Navigator.pop(context);
    }catch(e){if(mounted)setState(()=>error='$e');}finally{if(mounted)setState(()=>busy=false);}
  }
  Widget input(String key,String label,{int lines=2,bool required=false})=>Padding(padding:const EdgeInsets.only(bottom:16),child:TextFormField(controller:fields[key],maxLines:lines,decoration:InputDecoration(labelText:label),validator:(v)=>required&&(v??'').trim().isEmpty?'Isi $label.':null));
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.id==null?'Soal baru':'Ubah soal'),actions:const[ThemeToggle()]),body:loading?const Center(child:CircularProgressIndicator()):loadFailed?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(error),TextButton(onPressed:(){setState((){loading=true;loadFailed=false;});load();},child:const Text('Coba lagi'))])):Form(key:form,child:ListView(padding:const EdgeInsets.all(22),children:[
    Text('Identitas soal',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:16),DropdownButtonFormField<String>(initialValue:type,isExpanded:true,decoration:const InputDecoration(labelText:'Jenis soal'),items:[for(final t in structuredQuestionTypes.values)DropdownMenuItem(value:t.$1,child:Text(t.$2))],onChanged:(v)=>setState(()=>type=v!)),const SizedBox(height:16),
    DropdownButtonFormField<String>(initialValue:aspect,decoration:const InputDecoration(labelText:'Aspek belajar'),items:[for(final e in libraryAspects.entries)DropdownMenuItem(value:e.key,child:Text(e.value))],onChanged:(v)=>aspect=v!),const SizedBox(height:16),DropdownButtonFormField<int>(initialValue:level,decoration:const InputDecoration(labelText:'Tingkat'),items:[for(final n in [1,2,3])DropdownMenuItem(value:n,child:Text('Tingkat $n'))],onChanged:(v)=>level=v!),const SizedBox(height:16),
    DropdownButtonFormField<int>(initialValue:material??0,isExpanded:true,decoration:const InputDecoration(labelText:'Materi terkait'),items:[const DropdownMenuItem(value:0,child:Text('Tanpa materi')),for(final m in TeacherDemoStore.instance.materials)DropdownMenuItem(value:m.id,child:Text(m.title,overflow:TextOverflow.ellipsis))],onChanged:(v)=>material=v==0?null:v),const SizedBox(height:16),
    DropdownButtonFormField<String>(initialValue:usage,decoration:const InputDecoration(labelText:'Penggunaan'),items:const[DropdownMenuItem(value:'keduanya',child:Text('Diagnostik dan latihan')),DropdownMenuItem(value:'latihan',child:Text('Latihan')),DropdownMenuItem(value:'diagnostik',child:Text('Diagnostik'))],onChanged:(v)=>usage=v!),const SizedBox(height:24),
    Text('Isi soal',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:16),input('pertanyaan','Pertanyaan',required:true),input('stimulus','Bacaan pendukung'),OutlinedButton.icon(onPressed:busy?null:()=>upload(false),icon:const Icon(Icons.image_outlined),label:Text(imageId==null?'Tambah gambar':'Ganti gambar tersimpan')),const SizedBox(height:16),input('petunjuk','Petunjuk'),
    if(['pilihan_ganda','pemahaman_audio'].contains(type))input('opsi','Opsi jawaban · satu per baris',lines:5,required:true),
    if(['pilihan_ganda','pemahaman_audio','benar_salah'].contains(type))input('kunci_jawaban',type=='benar_salah'?'Kunci: Benar atau Salah':'Kunci jawaban',lines:1,required:true),
    if(type=='baca_lisan')input('teks_target','Target bacaan',required:true),
    if(['jawaban_singkat','susun_kata'].contains(type))input('jawaban',type=='susun_kata'?'Satu kalimat dalam urutan benar':'Jawaban diterima · satu per baris',required:true),
    if(type=='menjodohkan')input('pasangan','Pasangan per baris: kiri | kanan',lines:5,required:true),
    if(type=='esai')...[input('contoh_jawaban','Contoh jawaban',lines:4,required:true),input('rubrik','Rubrik penilaian',lines:4,required:true),const Text('Jawaban esai menunggu penilaian guru.')],
    if(type=='pemahaman_audio')OutlinedButton.icon(onPressed:busy?null:()=>upload(true),icon:const Icon(Icons.audiotrack),label:Text(audioId==null?'Unggah audio pertanyaan':'Ganti audio tersimpan')),
    input('skor_maksimal','Skor maksimal',lines:1,required:true),input('umpan_balik','Penjelasan setelah penilaian'),const Text('Soal disimpan sebagai draf. Periksa kembali sebelum menyetujuinya.'),if(error.isNotEmpty)Text(error,style:TextStyle(color:Theme.of(context).colorScheme.error)),const SizedBox(height:24),FilledButton(onPressed:busy?null:save,child:Text(busy?'Menyimpan…':'Simpan soal')),
  ])));
}
