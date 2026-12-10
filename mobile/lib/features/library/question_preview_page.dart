import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/api/learning_session.dart';
import '../../core/components/theme_toggle.dart';
import 'material_library_page.dart';
import 'question_editor_page.dart';

class QuestionPreviewPage extends StatefulWidget {
  const QuestionPreviewPage({super.key,required this.id});
  final int id;
  @override State<QuestionPreviewPage> createState()=>_QuestionPreviewState();
}
class _QuestionPreviewState extends State<QuestionPreviewPage> {
  Map<String,dynamic>? question;
  String? error;
  @override void initState(){super.initState();load();}
  Future<void> load() async {
    try {final result=await LearningSession.api.request('guru/soal/${widget.id}');if(mounted)setState((){question=Map<String,dynamic>.from(result['data'] as Map);error=null;});}
    catch(e){if(mounted)setState(()=>error='$e');}
  }
  @override Widget build(BuildContext context){
    final q=question;
    final raw=q?['assessment'];
    final a=raw is String?Map<String,dynamic>.from(jsonDecode(raw) as Map):Map<String,dynamic>.from(raw as Map? ?? {});
    return Scaffold(appBar:AppBar(title:const Text('Pratinjau soal'),actions:const[ThemeToggle()]),body:q==null?Center(child:error==null?const CircularProgressIndicator():Column(mainAxisSize:MainAxisSize.min,children:[Text(error!),TextButton(onPressed:load,child:const Text('Coba lagi'))])):ListView(padding:const EdgeInsets.all(22),children:[
      Text(structuredQuestionTypes[q['question_type']]?.$2??'Soal',style:Theme.of(context).textTheme.labelLarge),const SizedBox(height:12),
      Text('${q['prompt']}',style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:16),
      if(q['stimulus_text']!=null)Text('${q['stimulus_text']}',style:Theme.of(context).textTheme.bodyLarge),
      for(final entry in {'gambar_id':'image','audio_id':'audio'}.entries)if(a[entry.key]!=null)MaterialContentBlock(block:{'jenis':entry.value,'lampiran_id':a[entry.key]}),
      if(q['target_text']!=null)Text('Target bacaan: ${q['target_text']}'),
      for(final option in q['options'] as List)ListTile(contentPadding:EdgeInsets.zero,title:Text('${option['option_text']}'),trailing:option['is_correct']==1?const Icon(Icons.check_circle_outline):null),
      if(a['jawaban']!=null)Text('Jawaban: ${(a['jawaban'] as List).join(' / ')}'),
      for(final pair in a['pasangan'] as List? ?? [])ListTile(contentPadding:EdgeInsets.zero,title:Text('${pair['kiri']}'),subtitle:Text('${pair['kanan']}')),
      if(a['rubrik']!=null)...[const SizedBox(height:20),Text('Rubrik penilaian',style:Theme.of(context).textTheme.titleMedium),Text('${a['rubrik']}'),const SizedBox(height:12),Text('Contoh jawaban',style:Theme.of(context).textTheme.titleMedium),Text('${a['contoh_jawaban']??''}')],
      const SizedBox(height:20),Text('Skor maksimal: ${a['skor_maksimal']??100}'),const SizedBox(height:20),
      FilledButton.icon(onPressed:()async{await Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>QuestionEditorPage(id:widget.id)));await load();},icon:const Icon(Icons.edit_outlined),label:const Text('Ubah soal')),
    ]));
  }
}
