import 'dart:async';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import '../../core/api/learning_session.dart';
import '../teacher/teacher_demo_store.dart';
import 'material_library_page.dart';

class MaterialEditorPage extends StatefulWidget {
  const MaterialEditorPage({super.key,this.id});final int? id;
  @override State<MaterialEditorPage> createState()=>_EditorState();
}
class _EditorState extends State<MaterialEditorPage> {
  final form=GlobalKey<FormState>();final title=TextEditingController(),description=TextEditingController(),objectives=TextEditingController(),duration=TextEditingController();
  String aspect='huruf',status='draft',error='';int level=1;bool busy=false,loading=true;final selectedClasses=<int>{};
  final cover=<String,dynamic>{'jenis':'image'};
  List<Map<String,dynamic>> blocks=[{'jenis':'text','teks':''}];
  @override void initState(){super.initState();load();}
  bool loadFailed=false;
  Future<void> load() async {try{if(widget.id!=null){final m=(await LearningSession.api.request('guru/materi/${widget.id}'))['data'] as Map<String,dynamic>;cover['lampiran_id']=m['cover_attachment_id'];title.text=m['title'] as String;description.text=m['description'] as String? ?? '';objectives.text=m['objectives'] as String? ?? '';duration.text=m['estimated_minutes']?.toString()??'';aspect=m['aspect_code'] as String;level=m['level'] as int;status={'active':'aktif','archived':'arsip'}[m['status']]??'draft';blocks=materialBlocks(m);selectedClasses.addAll(List<int>.from(m['kelas'] as List));}}catch(e){loadFailed=true;error='$e';}finally{if(mounted)setState(()=>loading=false);}}
  @override void dispose(){for(final c in [title,description,objectives,duration]){c.dispose();}super.dispose();}
  Future<void> upload(Map<String,dynamic> block) async {
    final kind=block['jenis'];final extensions=kind=='image'?['jpg','jpeg','png','webp']:kind=='pdf'?['pdf']:['mp3','m4a','wav'];
    final file=await openFile(acceptedTypeGroups:[XTypeGroup(label:'Lampiran',extensions:extensions)]);if(file==null||!mounted)return;
    setState(()=>busy=true);
    try {if(await file.length()>20*1024*1024)throw StateError('Ukuran lampiran maksimal 20 MB.');final ext=file.name.split('.').last.toLowerCase();final mime={'jpg':'image/jpeg','jpeg':'image/jpeg','png':'image/png','webp':'image/webp','mp3':'audio/mpeg','m4a':'audio/mp4','wav':'audio/wav','pdf':'application/pdf'}[ext]!;
      final id=await LearningSession.api.uploadLearningAttachment(await file.readAsBytes(),file.name,mime);if(mounted)setState((){block['lampiran_id']=id;error='';});
    }catch(e){if(mounted)setState(()=>error='$e');}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> save() async {
    if(loadFailed||!form.currentState!.validate()||busy)return;setState((){busy=true;error='';});
    try{final data={'sampul_id':cover['lampiran_id'],'judul':title.text.trim(),'deskripsi':description.text,'tujuan':objectives.text,'aspek':aspect,'tingkat_kesulitan':level,'status':status,'durasi_menit':int.tryParse(duration.text),'kelas':selectedClasses.toList(),'blok':blocks};
      await LearningSession.api.request('guru/materi${widget.id==null?'':'/${widget.id}'}',body:data,method:widget.id==null?'POST':'PUT');await LearningSession.refresh();if(mounted)Navigator.pop(context);
    }catch(e){if(mounted)setState(()=>error='$e');}finally{if(mounted)setState(()=>busy=false);}
  }
  Widget input(String label,TextEditingController controller,{int lines=1,bool required=false})=>Padding(padding:const EdgeInsets.only(bottom:16),child:TextFormField(controller:controller,maxLines:lines,decoration:InputDecoration(labelText:label),validator:(v)=>required&&(v??'').trim().isEmpty?'Isi $label.':null));
  @override Widget build(BuildContext context){if(loading)return const Center(child:CircularProgressIndicator());if(loadFailed)return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(error),TextButton(onPressed:(){setState((){loading=true;loadFailed=false;});load();},child:const Text('Coba lagi'))]));return Form(key:form,child:ListView(padding:const EdgeInsets.all(22),children:[
    Text(widget.id==null?'Materi baru':'Ubah materi',style:Theme.of(context).textTheme.headlineMedium),const SizedBox(height:8),const Text('Susun bacaan secara bertahap. Simpan sebagai draf atau terbitkan untuk kelas.'),const SizedBox(height:24),
    Text('Identitas bacaan',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:16),input('Judul',title,required:true),OutlinedButton.icon(onPressed:busy?null:()=>upload(cover),icon:const Icon(Icons.image_outlined),label:Text(cover['lampiran_id']==null?'Tambahkan sampul':'Ganti sampul')),const SizedBox(height:16),input('Deskripsi singkat',description,lines:2),input('Tujuan pembelajaran',objectives,lines:3),
    DropdownButtonFormField<String>(initialValue:aspect,decoration:const InputDecoration(labelText:'Aspek belajar'),items:[for(final e in libraryAspects.entries)DropdownMenuItem(value:e.key,child:Text(e.value))],onChanged:(v)=>aspect=v!),const SizedBox(height:16),
    DropdownButtonFormField<int>(initialValue:level,decoration:const InputDecoration(labelText:'Tingkat'),items:[for(final n in [1,2,3])DropdownMenuItem(value:n,child:Text('Tingkat $n'))],onChanged:(v)=>level=v!),const SizedBox(height:16),input('Perkiraan menit',duration),
    Text('Ketersediaan kelas',style:Theme.of(context).textTheme.titleMedium),const Text('Tanpa pilihan: semua kelas Anda.'),
    for(final c in TeacherDemoStore.instance.classes)CheckboxListTile(contentPadding:EdgeInsets.zero,title:Text(c.name),value:selectedClasses.contains(c.id),onChanged:busy?null:(v)=>setState((){if(v==true){selectedClasses.add(c.id);}else{selectedClasses.remove(c.id);}})),
    const SizedBox(height:24),Text('Isi pembelajaran',style:Theme.of(context).textTheme.titleLarge),
    for(var i=0;i<blocks.length;i++)_block(i),
    if(blocks.length<50)PopupMenuButton<String>(enabled:!busy,onSelected:(kind)=>setState(()=>blocks.add(kind=='animation'?{'jenis':kind,'animation_type':aspect,'steps':[{'parts':['ba','ju'],'focus':0,'caption':'Baca bagian yang disorot.'}]}:{'jenis':kind})),itemBuilder:(_)=>[for(final e in _kinds.entries)PopupMenuItem(value:e.key,child:Text(e.value))],child:const Padding(padding:EdgeInsets.symmetric(vertical:16),child:Row(children:[Icon(Icons.add),SizedBox(width:8),Text('Tambah blok')]))),
    OutlinedButton(onPressed:()=>showDialog<void>(context:context,builder:(_)=>AlertDialog(title:const Text('Pratinjau bacaan'),content:SizedBox(width:600,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[MaterialIntroduction(material:{'title':title.text.trim(),'description':description.text.trim(),'objectives':objectives.text.trim(),'aspect_code':aspect,'level':level,'estimated_minutes':int.tryParse(duration.text)}),if(cover['lampiran_id']!=null)MaterialContentBlock(block:cover),for(var i=0;i<blocks.length;i++)MaterialContentBlock(block:blocks[i],aspect:aspect,stageIndex:i,showSource:false,exampleText:materialWorkedExample(blocks)),MaterialSources(blocks:blocks)]))),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Tutup'))])),child:const Text('Pratinjau')),
    const SizedBox(height:16),DropdownButtonFormField<String>(initialValue:status,decoration:const InputDecoration(labelText:'Status'),items:const[DropdownMenuItem(value:'draft',child:Text('Draf')),DropdownMenuItem(value:'aktif',child:Text('Terbitkan')),DropdownMenuItem(value:'arsip',child:Text('Arsip'))],onChanged:(v)=>status=v!),
    if(error.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(vertical:16),child:Text(error,style:TextStyle(color:Theme.of(context).colorScheme.error))),const SizedBox(height:24),FilledButton(onPressed:busy?null:save,child:Text(busy?'Menyimpan…':'Simpan materi')),
  ]));}
  static const _kinds={'text':'Teks bacaan','animation':'Animasi Pembelajaran','image':'Gambar','video':'Video','youtube':'YouTube','audio':'Audio','pdf':'Dokumen PDF'};
  Widget _block(int i){final b=blocks[i],kind=b['jenis'];return Padding(key:ObjectKey(b),padding:const EdgeInsets.symmetric(vertical:16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Divider(),Text('${i+1}. ${_kinds[kind]}',style:Theme.of(context).textTheme.titleMedium),const SizedBox(height:12),
    if(kind=='text')TextFormField(initialValue:b['teks'] as String? ?? '',minLines:4,maxLines:10,decoration:const InputDecoration(labelText:'Bacaan'),onChanged:(v)=>b['teks']=v,validator:(v)=>(v??'').trim().isEmpty?'Isi bacaan.':null)
    else if(kind=='animation')...[
      DropdownButtonFormField<String>(initialValue:b['animation_type'] as String? ?? aspect,decoration:const InputDecoration(labelText:'Jenis animasi'),items:[for(final e in libraryAspects.entries)DropdownMenuItem(value:e.key,child:Text(e.value))],onChanged:(v)=>b['animation_type']=v),
      const Padding(padding:EdgeInsets.symmetric(vertical:10),child:Text('Pisahkan bagian tulisan dengan |. Sorotan dimulai dari nomor 1.')),
      for(var j=0;j<(b['steps'] as List).length;j++)_animationStep(b,j),
      if((b['steps'] as List).length<12)TextButton.icon(onPressed:()=>setState(()=>(b['steps'] as List).add({'parts':['ba','ju'],'focus':0,'caption':'Baca bagian yang disorot.'})),icon:const Icon(Icons.add),label:const Text('Tambah langkah')),
    ]
    else if(kind=='video'||kind=='youtube')TextFormField(initialValue:b['url'] as String? ?? '',decoration:const InputDecoration(labelText:'Tautan HTTPS'),onChanged:(v)=>b['url']=v,validator:(v)=>Uri.tryParse(v??'')?.scheme!='https'?'Gunakan tautan HTTPS.':null)
    else OutlinedButton.icon(onPressed:busy?null:()=>upload(b),icon:const Icon(Icons.attach_file),label:Text(b['lampiran_id']==null?'Unggah lampiran':'Ganti lampiran tersimpan')),
    for(final e in {'keterangan':'Keterangan','sumber':'Sumber','atribusi':'Atribusi / pemilik karya'}.entries)Padding(padding:const EdgeInsets.only(top:12),child:TextFormField(initialValue:b[e.key] as String? ?? '',decoration:InputDecoration(labelText:e.value),onChanged:(v)=>b[e.key]=v)),
    Wrap(spacing:8,runSpacing:8,children:[TextButton.icon(onPressed:i>0&&!busy?()=>setState((){blocks.removeAt(i);blocks.insert(i-1,b);}):null,icon:const Icon(Icons.arrow_upward),label:const Text('Naik')),TextButton.icon(onPressed:i<blocks.length-1&&!busy?()=>setState((){blocks.removeAt(i);blocks.insert(i+1,b);}):null,icon:const Icon(Icons.arrow_downward),label:const Text('Turun')),TextButton(onPressed:blocks.length>1&&!busy?()=>setState(()=>blocks.removeAt(i)):null,child:const Text('Hapus blok'))]),
  ]));}
  Widget _animationStep(Map<String,dynamic> block,int index){final steps=block['steps'] as List,step=steps[index] as Map<String,dynamic>;return Padding(key:ObjectKey(step),padding:const EdgeInsets.symmetric(vertical:10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('Langkah ${index+1}',style:Theme.of(context).textTheme.titleSmall),
    TextFormField(initialValue:(step['parts'] as List).join(' | '),decoration:const InputDecoration(labelText:'Bagian tulisan, pisahkan dengan |'),onChanged:(v)=>step['parts']=v.split('|').map((s)=>s.trim()).where((s)=>s.isNotEmpty).toList(),validator:(v)=>(v??'').trim().isEmpty?'Isi bagian tulisan.':null),
    const SizedBox(height:8),TextFormField(initialValue:'${(step['focus'] as int)+1}',keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Nomor bagian yang disorot'),onChanged:(v)=>step['focus']=(int.tryParse(v)??1)-1,validator:(v){final n=int.tryParse(v??'');return n==null||n<1||n>(step['parts'] as List).length?'Pilih nomor bagian yang tersedia.':null;}),
    const SizedBox(height:8),TextFormField(initialValue:step['caption'] as String? ?? '',decoration:const InputDecoration(labelText:'Penjelasan langkah'),onChanged:(v)=>step['caption']=v,validator:(v)=>(v??'').trim().isEmpty?'Isi penjelasan.':null),
    const SizedBox(height:8),DropdownButtonFormField<String>(initialValue:step['illustration'] as String? ?? '',decoration:const InputDecoration(labelText:'Ilustrasi'),items:[const DropdownMenuItem(value:'',child:Text('Tanpa ilustrasi')),for(final word in ['apel','buku','ikan','bola','pensil','sapu','mata','pintu'])DropdownMenuItem(value:word,child:Text(word))],onChanged:(v)=>step['illustration']=v?.isEmpty==true?null:v),
    const SizedBox(height:8),DropdownButtonFormField<String>(initialValue:step['audio_path'] as String? ?? '',decoration:const InputDecoration(labelText:'Audio Sofia terverifikasi'),items:[const DropdownMenuItem(value:'',child:Text('Tanpa narasi')),for(final kind in ['letters','words'])for(final letter in 'abcdefghijklmnopqrstuvwxyz'.split(''))DropdownMenuItem(value:'assets/audio/alphabet/$kind/$letter.mp3',child:Text('${kind=='letters'?'Huruf':'Kata'} ${letter.toUpperCase()}'))],onChanged:(v)=>step['audio_path']=v?.isEmpty==true?null:v),
    Wrap(spacing:6,children:[TextButton.icon(onPressed:index==0?null:()=>setState((){steps.removeAt(index);steps.insert(index-1,step);}),icon:const Icon(Icons.arrow_upward),label:const Text('Naik')),TextButton.icon(onPressed:index==steps.length-1?null:()=>setState((){steps.removeAt(index);steps.insert(index+1,step);}),icon:const Icon(Icons.arrow_downward),label:const Text('Turun')),TextButton(onPressed:steps.length==1?null:()=>setState(()=>steps.removeAt(index)),child:const Text('Hapus langkah'))]),
  ]));}
}
