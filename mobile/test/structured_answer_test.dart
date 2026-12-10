import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/library/structured_answer.dart';
import 'package:mobile/features/teacher/teacher_demo_store.dart';

void main() {
  Future<void> show(WidgetTester tester, String type, Map<String,dynamic> rules, Future<void> Function(String) submit) async {
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:StructuredAnswer(question:DemoQuestion(id:99,prompt:'QA',aspect:'kata',level:1,type:type,assessment:rules),submitted:false,onSubmit:submit)))));
  }
  testWidgets('essay retains text when submission fails and permits retry', (tester) async {
    var attempts=0;
    await show(tester,'Esai',{},(value) async {expect(value,'Ibu membaca buku.');if(++attempts==1)throw Exception('Koneksi terputus');});
    await tester.enterText(find.byType(TextField),'Ibu membaca buku.');await tester.pump();
    await tester.tap(find.text('Kirim jawaban'));await tester.pumpAndSettle();
    expect(find.textContaining('Koneksi terputus'),findsOneWidget);
    expect(find.text('Ibu membaca buku.'),findsOneWidget);
    await tester.tap(find.text('Kirim jawaban'));await tester.pumpAndSettle();expect(attempts,2);
  });
  testWidgets('word arrangement requires all tokens including duplicates', (tester) async {
    String? submitted;
    await show(tester,'Susun kata',{'kata':['buku','buku','dua']},(value) async {submitted=value;});
    await tester.tap(find.text('dua'));await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,isNull);
    await tester.tap(find.text('buku').first);await tester.pump();
    await tester.tap(find.text('buku').at(1));await tester.pump();
    await tester.tap(find.text('Kirim jawaban'));await tester.pumpAndSettle();
    expect(submitted,'["dua","buku","buku"]');
  });
  testWidgets('matching prevents submitting incomplete pairs', (tester) async {
    await show(tester,'Menjodohkan',{'kiri':['A','B'],'kanan':['Apel','Buku']},(_) async {});
    expect(find.byType(DropdownButtonFormField<String>),findsNWidgets(2));
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,isNull);
    expect(tester.takeException(),isNull);
  });
  testWidgets('assignment drafts preserve partial arrangements without enabling final submission', (tester) async {
    String? draft;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StructuredAnswer(question:DemoQuestion(id:88,prompt:'QA',aspect:'kata',level:1,type:'Susun kata',assessment:{'kata':['Ibu','membaca','buku']}),submitted:false,onChanged:(value)=>draft=value,onSubmit:(_)async{}))));
    await tester.tap(find.text('Ibu'));await tester.pump();
    expect(draft,'["Ibu"]');expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,isNull);
    await tester.tap(find.text('Susun ulang'));await tester.pump();expect(draft,'[]');
  });
  testWidgets('saved partial arrangement restores only the selected token', (tester) async {
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StructuredAnswer(question:DemoQuestion(id:89,prompt:'QA',aspect:'kata',level:1,type:'Susun kata',assessment:{'kata':['Ibu','membaca','buku']},response:'["Ibu"]'),submitted:false,onSubmit:(_)async{}))));
    expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton,'Ibu')).onPressed,isNull);
    expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton,'membaca')).onPressed,isNotNull);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,isNull);
  });
}
