import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/library/material_library_page.dart';

void main() {
  testWidgets('material introduction displays the same live teacher preview fields', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(child:MaterialIntroduction(material:{
      'title':'Mengenal bunyi awal','description':'Amati huruf pada kata.','objectives':'Membedakan huruf awal.','aspect_code':'huruf','level':1,'estimated_minutes':8,
    })))));
    expect(find.text('Mengenal bunyi awal'),findsOneWidget);
    expect(find.text('Yang akan kita pelajari'),findsOneWidget);
    expect(find.text('Sekitar 8 menit'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('worked example retains its text and source at phone width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: MaterialContentBlock(block: {
        'jenis': 'text',
        'keterangan': 'Lihat contoh',
        'teks': 'Contoh dan pembahasan\nBuku diawali b. Baca lagi buku.',
        'sumber': 'https://repositori.kemendikdasmen.go.id/35908/',
      }),
    ))));
    await tester.pumpAndSettle();
    expect(find.text('Lihat Contoh'), findsOneWidget);
    expect(find.text('Buku diawali b.'), findsOneWidget);
    expect(find.text('Baca lagi buku.'), findsOneWidget);
    expect(find.text('Lihat sumber bacaan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('letter demonstration and one source section use stored lesson text', (tester) async {
    const block={'jenis':'text','keterangan':'Lihat contoh','teks':'Contoh dan pembahasan\nKata sapu dimulai dengan s. Baca sapu.','sumber':'https://repositori.kemendikdasmen.go.id/35908/'};
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(child:Column(children:[MaterialContentBlock(block:block,aspect:'huruf',showSource:false),MaterialSources(blocks:[block,block])])))));
    await tester.pumpAndSettle();
    expect(find.text('Lihat Contoh'),findsOneWidget);
    expect(find.textContaining('Kata sapu dimulai dengan s.'),findsOneWidget);
    expect(find.text('Sumber dan atribusi bacaan'),findsOneWidget);
    expect(find.text('Lihat sumber bacaan'),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('checking text opens without scoring or removing its answer', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:MaterialContentBlock(block:{'jenis':'text','keterangan':'Periksa bacaan','teks':'Periksa setelah mencoba\nHuruf akhir adalah s.'},aspect:'huruf'))));
    expect(find.text('Cocokkan bacaanmu'),findsOneWidget);
    expect(find.text('Huruf akhir adalah s.'),findsNothing);
    await tester.tap(find.text('Cocokkan bacaanmu'));
    await tester.pumpAndSettle();
    expect(find.text('Huruf akhir adalah s.'),findsOneWidget);
    await tester.tap(find.text('Coba baca lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Baca contoh sekali lagi'),findsOneWidget);
  });

  testWidgets('legacy content prefixes render four distinct learning stages', (tester) async {
    final blocks=[
      {'jenis':'text','teks':'Amati huruf pada kata.'},
      {'jenis':'text','teks':'Contoh dan pembahasan\nBa dan ju membentuk baju.'},
      {'jenis':'text','teks':'Coba bersama pendamping\nBaca bu dan ku.'},
      {'jenis':'text','teks':'Periksa setelah mencoba\nBu-ku menjadi buku.'},
    ];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:ListView(children:[for(var i=0;i<blocks.length;i++)MaterialContentBlock(block:blocks[i],aspect:'suku_kata',stageIndex:i)]))));
    for(final label in ['Pahami Dulu','Lihat Contoh','Coba Sendiri']){
      expect(find.text(label),findsOneWidget);
    }
    await tester.scrollUntilVisible(find.text('Rangkuman'),200,scrollable:find.byType(Scrollable).first);
    expect(find.text('Rangkuman'),findsOneWidget);
    expect(find.text('baju'),findsOneWidget);
  });

  testWidgets('letter demo ignores incidental phrase kata sebelum', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:MaterialContentBlock(block:{'jenis':'text','keterangan':'Lihat pola','teks':'Pada buku, huruf pertama adalah b dan huruf terakhir adalah u. Tunjuk kedua ujung kata sebelum menyebutkannya.'},aspect:'huruf'))));
    expect(find.textContaining('buku'),findsWidgets);
    expect(find.text('sebelum'),findsNothing);
  });
  testWidgets('word demo keeps Buku instead of a later kata menyebut phrase', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:MaterialContentBlock(block:{'jenis':'text','keterangan':'Lihat contoh','teks':'Contoh dan pembahasan\nBuku memuat tulisan atau gambar. Ketiga kata menyebut benda yang berbeda.'},aspect:'kata'))));
    expect(find.text('Buku'),findsOneWidget);
    expect(find.text('menyebut'),findsNothing);
  });
  testWidgets('word demo does not mistake Lihat for a vocabulary target', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:MaterialContentBlock(block:{'jenis':'text','keterangan':'Lihat pola','teks':'Lihat benda di sekitarmu. Baca namanya dengan suara jelas.'},aspect:'kata'))));
    expect(find.text('Lihat'),findsNothing);
    expect(find.text('Lihat benda di sekitarmu.'),findsWidgets);
  });
  testWidgets('sentence example foregrounds the actor and action from stored text', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(child:MaterialContentBlock(block:{'jenis':'text','keterangan':'Lihat contoh','teks':'Contoh dan pembahasan\nPada Bima mencuci tangan, pelakunya Bima dan kegiatannya mencuci tangan.'},aspect:'kalimat')))));
    expect(find.textContaining('Bima mencuci tangan'),findsWidgets);
    expect(find.textContaining('pelakunya Bima'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('video block retains its source and labels the example', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:MaterialContentBlock(block:{'jenis':'video','url':'https://example.org/video.mp4','keterangan':'Jeda setelah contoh.'}))));
    expect(find.text('Lihat Contoh · Video'),findsOneWidget);
    expect(find.text('Jeda setelah contoh.'),findsOneWidget);
    expect(find.text('Putar'),findsOneWidget);
  });
  testWidgets('student letter board checks first and final positions from the worked example', (tester) async {
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(child:MaterialContentBlock(block:{'jenis':'text','teks':'Bacalah tulisan dari kiri ke kanan.'},aspect:'huruf',exampleText:'Kata sapu dimulai dengan s.')))));
    expect(find.text('Amati kata sapu'),findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton,'s').first);
    await tester.pump();
    expect(find.text('Sekarang ketuk huruf akhir.'),findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton,'u').first);
    await tester.pump();
    expect(find.textContaining('huruf akhir sapu'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('stored capital letter pair becomes a comparison, not a fabricated word', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:MaterialContentBlock(block:{'jenis':'text','teks':'Satu huruf dapat ditulis dalam bentuk kapital atau kecil.'},aspect:'huruf',exampleText:'B dan b adalah pasangan.'))));
    expect(find.text('Satu huruf, dua bentuk'),findsOneWidget);
    expect(find.text('Kapital'),findsOneWidget);
    expect(find.text('Kecil'),findsOneWidget);
  });
  testWidgets('pronoun in practice instructions is not treated as a vocabulary target', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:MaterialContentBlock(block:{'jenis':'text','teks':'Coba bersama pendamping\nPilih kata yang sesuai, lalu baca kata itu.'},aspect:'kata'))));
    expect(find.text('Kata yang kamu baca'),findsNothing);
  });
}
