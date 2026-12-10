import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qalbukids/core/storage_service.dart';
import 'package:qalbukids/data/materi_data.dart';
import 'package:qalbukids/screens/belajar_detail_screen.dart';
import 'package:qalbukids/screens/belajar_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ttsChannel = MethodChannel('flutter_tts');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> ttsCalls;

  setUp(() {
    ttsCalls = [];
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ttsChannel, (call) async {
      ttsCalls.add(call);
      return 1;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ttsChannel, null);
  });

  test('Bab 1 subBabs contain expected titles', () {
    final subBabs = MateriData.getSubBabs(0);
    expect(subBabs, hasLength(3));
    expect(
      subBabs.map((sub) => sub['judul']),
      [
        'Rukun Islam',
        'Rukun Iman',
        'Makna Kalimat Tauhid & Tanda Baligh',
      ],
    );
  });

  test('Bab 1 subBab bab1_sub1 has correct items', () {
    final items = MateriData.getItemsBySubId(0, 'bab1_sub1');
    expect(items, hasLength(6)); // pengantar + 5 rukun
    expect(
      items.map((item) => item['judulKartu']),
      [
        'Pengantar: Rukun Islam ada 5',
        '1. Syahadat',
        '2. Mendirikan Shalat',
        '3. Menunaikan Zakat',
        '4. Puasa Ramadhan',
        '5. Haji ke Baitullah bagi yang mampu',
      ],
    );
    expect(
      items.map((item) => MateriData.getPoinPenjelasan(item).length),
      [3, 3, 3, 3, 3, 3],
    );
  });

  test('Bab 1 subBab bab1_sub2 has correct items', () {
    final items = MateriData.getItemsBySubId(0, 'bab1_sub2');
    expect(items, hasLength(7)); // pengantar + 6 rukun
    expect(
      items.map((item) => item['judulKartu']),
      [
        'Pengantar: Rukun Iman ada 6',
        '1. Iman kepada Allah',
        '2. Iman kepada Malaikat-Nya',
        '3. Iman kepada Kitab-Kitab-Nya',
        '4. Iman kepada Rasul-Rasul-Nya',
        '5. Iman kepada Hari Akhir',
        '6. Iman kepada Takdir',
      ],
    );
    expect(
      items.map((item) => MateriData.getPoinPenjelasan(item).length),
      [3, 3, 3, 3, 3, 3, 3],
    );
  });

  test('Bab 2 subBabs contain expected titles', () {
    final subBabs = MateriData.getSubBabs(1);
    expect(subBabs.length, greaterThanOrEqualTo(5));
    expect(
      subBabs.take(5).map((sub) => sub['judul']),
      [
        'Hukum Air (Sedikit & Banyak)',
        'Syarat Sah Wudhu',
        '6 Rukun Wudhu & Niatnya',
        'Tata Cara Wudhu & Gerakannya',
        '4 Hal yang Membatalkan Wudhu',
      ],
    );
  });

  test('Bab 3 subBabs contain expected titles', () {
    final subBabs = MateriData.getSubBabs(2);
    expect(subBabs.length, greaterThanOrEqualTo(4));
    expect(
      subBabs.take(4).map((sub) => sub['judul']),
      [
        'Syarat Sah Shalat',
        'Rukun Shalat & Bacaan',
        'Sunnah Shalat',
        'Hal yang Membatalkan Shalat',
      ],
    );
  });

  test('Bab 4 subBabs contain expected titles', () {
    final subBabs = MateriData.getSubBabs(3);
    expect(subBabs.length, greaterThanOrEqualTo(3));
    expect(
      subBabs.take(3).map((sub) => sub['judul']),
      [
        'Syarat Sah Puasa',
        'Sunnah Puasa',
        'Hal yang Membatalkan Puasa',
      ],
    );
  });

  test('Bab 5 is temporarily excluded from active learning material', () {
    expect(
      MateriData.dataBabBelajar.map((bab) => bab['bab']),
      [1, 2, 3, 4],
    );
  });

  testWidgets('detail uses the cream board and one card per point without TTS',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(tester, subId: 'bab1_sub1');

    final background = tester.widget<Image>(
      find.byKey(const ValueKey('materi-detail-background')),
    );
    expect((background.image as AssetImage).assetName,
        'assets/images/bg_menu_utama.png');
    expect(background.fit, BoxFit.cover);
    expect(background.errorBuilder, isNull);

    final board = tester.widget<Container>(
      find.byKey(const ValueKey('materi-detail-board')),
    );
    final decoration = board.decoration! as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(32));
    expect(decoration.color, const Color(0xFFFFFDF5));
    expect(decoration.border!.top.color, const Color(0xFF10B981));
    expect(decoration.border!.top.width, 5);
    expect(decoration.boxShadow!.first.offset.dy, greaterThan(0));
    expect(decoration.boxShadow!.first.blurRadius, 0);
    expect(find.text('Bab 1: Aqidah'), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('materi-detail-board'))).dy,
      lessThan(12),
    );

    expect(find.text('Kartu 1 dari 4'), findsNothing);
    expect(find.text('Pengantar: Rukun Islam ada 5'), findsOneWidget);
    final backButtonRect = tester.getRect(
      find.byKey(const ValueKey('materi-detail-back-button')),
    );
    final boardRect = tester.getRect(
      find.byKey(const ValueKey('materi-detail-board')),
    );
    expect(backButtonRect.right, lessThanOrEqualTo(boardRect.left));
    expect(
      find.text(
        'أَرْكَانُ الإِسْلامِ خَمْسَةٌ',
      ),
      findsOneWidget,
    );
    expect(find.text('Bacaan Latin'), findsNothing);
    expect(
      find.text(
        'Arkanul Islami khamsatun.',
      ),
      findsNothing,
    );
    expect(find.text('Artinya'), findsOneWidget);

    final pageView = tester.widget<PageView>(
      find.byKey(const ValueKey('materi-page-view')),
    );
    expect(
      (pageView.childrenDelegate as SliverChildBuilderDelegate)
          .estimatedChildCount,
      4, // pengantar + 3 points (adjusted for new structure)
    );
    expect(
        find.byKey(const ValueKey('complete-material-button')), findsNothing);
    expect(find.text('Geser kartu untuk lanjut'), findsNothing);
    expect(find.byIcon(Icons.swipe_rounded), findsNothing);
    expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
    expect(ttsCalls, isEmpty);
    expect(_previousButton(tester).onPressed, isNull);
    expect(_nextButton(tester).onPressed, isNotNull);
  });

  testWidgets('arrow buttons and swipes navigate between focused cards',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(tester, subId: 'bab1_sub1');

    await tester.tap(find.byKey(const ValueKey('next-material-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('materi-point-slide-0')), findsOneWidget);
    expect(find.text('Pengantar: Rukun Islam ada 5'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('previous-material-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('materi-intro-slide')), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('materi-page-view')),
      const Offset(-520, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('materi-point-slide-0')), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('materi-page-view')),
      const Offset(520, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('materi-intro-slide')), findsOneWidget);
    expect(ttsCalls, isEmpty);
  });

  testWidgets('completion is available only on the final point card',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(
      tester,
      subId: 'bab1_sub2',
    );

    expect(find.text('Pengantar: Rukun Iman ada 6'), findsOneWidget);

    final items = MateriData.getItemsBySubId(0, 'bab1_sub2');
    final points = MateriData.getPoinPenjelasan(items[1]); // first rukun

    for (var page = 2; page <= points.length + 1; page++) {
      expect(
        find.byKey(const ValueKey('complete-material-button')),
        findsNothing,
      );
      await _nextCard(tester);
      expect(
        find.byKey(ValueKey('materi-point-slide-${page - 2}')),
        findsOneWidget,
      );
    }

    expect(
        find.byKey(const ValueKey('complete-material-button')), findsOneWidget);
    expect(find.text('Selesai Belajar (+2 ❤️ Nyawa)'), findsOneWidget);
    expect(_nextButton(tester).onPressed, isNull);
    expect(_previousButton(tester).onPressed, isNotNull);
  });

  testWidgets('Rukun Iman keeps numbers only in circular badges',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(tester, subId: 'bab1_sub2');

    final items = MateriData.getItemsBySubId(0, 'bab1_sub2');
    final points = MateriData.getPoinPenjelasan(items[1]); // first rukun
    await _nextCard(tester);
    for (var index = 0; index < points.length; index++) {
      if (index > 0) await _nextCard(tester);
      final rawTitle = points[index]['judulPoin'] as String;
      expect(find.text(_visiblePointTitle(rawTitle)), findsOneWidget);
      expect(find.text(rawTitle), findsNothing);
      expect(find.text('${index + 1}'), findsOneWidget);
    }
  });

  testWidgets('six wudhu pillars show matching movement images',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(
      tester,
      subId: 'bab2_sub3',
    );

    final items = MateriData.getItemsBySubId(1, 'bab2_sub3');
    for (var index = 0; index < items.length; index++) {
      await _nextCard(tester);
      if (index < 5) {
        final image = tester.widget<Image>(
          find.byKey(ValueKey('materi-point-image-$index')),
        );
        expect(
          (image.image as AssetImage).assetName,
          items[index]['gambarGerakan'],
        );
      } else {
        final gallery = (items[index]['galeriGerakan'] as List).cast<String>();
        for (var imageIndex = 0; imageIndex < gallery.length; imageIndex++) {
          final image = tester.widget<Image>(
            find.byKey(ValueKey('materi-point-gallery-$index-$imageIndex')),
          );
          expect((image.image as AssetImage).assetName, gallery[imageIndex]);
        }
      }
      expect(tester.takeException(), isNull);
    }
    expect(
        find.byKey(const ValueKey('complete-material-button')), findsOneWidget);
  });

  testWidgets('wudhu sequence shows every movement image', (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(
      tester,
      subId: 'bab2_sub4',
    );

    expect(find.text('Tata Cara Wudhu & Gerakannya'), findsOneWidget);
    final items = MateriData.getItemsBySubId(1, 'bab2_sub4');
    for (var index = 0; index < items.length; index++) {
      await _nextCard(tester);
      final image = tester.widget<Image>(
        find.byKey(ValueKey('materi-point-image-$index')),
      );
      expect(
        (image.image as AssetImage).assetName,
        items[index]['gambarGerakan'],
      );
      expect(image.fit, BoxFit.contain);
      expect(
        find.text(items[index]['isiPenjelasan'] as String),
        findsOneWidget,
      );
      final movementType = items[index]['jenisGerakan'] as String;
      expect(
        find.descendant(
          of: find.byKey(ValueKey('materi-point-type-$index')),
          matching: find.text(movementType.toUpperCase()),
        ),
        findsOneWidget,
      );
      if (index == 0) {
        expect(find.text(items.first['bacaanArab'] as String), findsOneWidget);
        expect(find.text(items.first['artiBacaan'] as String), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
    expect(
        find.byKey(const ValueKey('complete-material-button')), findsOneWidget);
    expect(ttsCalls, isEmpty);
  });

  testWidgets('prayer sequence shows every movement image and reading',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(
      tester,
      subId: 'bab3_sub2',
    );

    final items = MateriData.getItemsBySubId(2, 'bab3_sub2');
    for (var index = 0; index < items.length; index++) {
      await _nextCard(tester);
      final image = tester.widget<Image>(
        find.byKey(ValueKey('materi-point-image-$index')),
      );
      expect(
        (image.image as AssetImage).assetName,
        items[index]['gambarGerakan'],
      );
      expect(image.fit, BoxFit.contain);
      expect(find.text(items[index]['bacaanArab'] as String), findsOneWidget);
      expect(find.text(items[index]['artiBacaan'] as String), findsOneWidget);
      expect(
        find.text(items[index]['keteranganBacaan'] as String),
        findsOneWidget,
      );
      expect(find.text('Bacaan'), findsOneWidget);
      expect(find.text('Bacaan Latin'), findsNothing);
      expect(tester.takeException(), isNull);
    }
    expect(
        find.byKey(const ValueKey('complete-material-button')), findsOneWidget);
    expect(ttsCalls, isEmpty);
  });

  testWidgets('prayer visual slides fit a short landscape screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(640, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpDetail(
      tester,
      subId: 'bab3_sub2',
    );

    final items = MateriData.getItemsBySubId(2, 'bab3_sub2');
    for (var index = 0; index < items.length; index++) {
      await _nextCard(tester);
      expect(
        find.byKey(ValueKey('materi-point-image-$index')),
        findsOneWidget,
      );
      expect(find.text(items[index]['bacaanArab'] as String), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Bab 4 exposes the fourth fasting invalidation point',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(tester, subId: 'bab4_sub3');

    for (var i = 0; i < 4; i++) {
      await _nextCard(tester);
    }

    expect(find.text('Hilang Akal / Pingsan Sepanjang Hari'), findsOneWidget);
    expect(
      find.text(
        'Pingsan terus-menerus sejak terbit fajar hingga terbenam matahari menyebabkan puasa di hari itu tidak sah.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('(Safinatun Najah)'), findsNothing);
  });

  testWidgets('Bab 1 card flow fits a narrow phone screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await _pumpDetail(tester, subId: 'bab1_sub1');
    expect(find.byKey(const ValueKey('materi-intro-slide')), findsOneWidget);

    await _nextCard(tester);
    expect(find.byKey(const ValueKey('materi-point-slide-0')), findsOneWidget);

    await _nextCard(tester);
    await _nextCard(tester);
    expect(find.byKey(const ValueKey('materi-point-slide-2')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('complete-material-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('completing the final card rewards two lives and returns',
      (tester) async {
    await _useLandscape(tester);
    SharedPreferences.setMockInitialValues({
      StorageService.keyNyawa: 1,
    });
    final storage = StorageService();

    await _openDetailRoute(
      tester,
      subId: 'bab1_sub2',
    );
    final items = MateriData.getItemsBySubId(0, 'bab1_sub2');
    final points = MateriData.getPoinPenjelasan(items.last);
    for (var i = 0; i < points.length + 1; i++) {
      await _nextCard(tester);
    }

    final completeButton = find.byKey(
      const ValueKey('complete-material-button'),
    );
    expect(completeButton, findsOneWidget);
    await tester.tap(completeButton);
    await tester.pumpAndSettle();

    expect(find.text('Daftar Materi'), findsOneWidget);
    expect(find.byType(BelajarDetailScreen), findsNothing);
    expect(await storage.getNyawa(), 3);
    expect(await storage.getProgres('bab_1_selesai'), isTrue);
    expect(find.textContaining('Alhamdulillah!'), findsNothing);
    expect(ttsCalls, isEmpty);
  });

  testWidgets('navigates chapter board to material board to card detail',
      (tester) async {
    await _useLandscape(tester);

    await tester.pumpWidget(const MaterialApp(home: BelajarScreen()));
    await _pumpBelajarFrames(tester);

    await tester.tap(find.byKey(const ValueKey('bab-board-1')));
    await _pumpBelajarFrames(tester);
    expect(find.byType(SubMateriListScreen), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('materi-board-1')));
    await _pumpBelajarFrames(tester);
    expect(find.byType(BelajarDetailScreen), findsOneWidget);
    expect(find.text('Rukun Islam'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await _pumpBelajarFrames(tester);
    expect(find.byType(SubMateriListScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await _pumpBelajarFrames(tester);
    expect(find.byType(BelajarScreen), findsOneWidget);
  });

  for (var babIndex = 1;
      babIndex < MateriData.dataBabBelajar.length;
      babIndex++) {
    final bab = MateriData.dataBabBelajar[babIndex];
    final subBabs = MateriData.getSubBabs(babIndex);
    if (subBabs.isNotEmpty) {
      testWidgets('Bab ${bab['bab']} opens its first subBab', (tester) async {
        await _useLandscape(tester);
        await _pumpDetail(tester, subId: subBabs.first['subId'] as String);

        await _nextCard(tester);
        final firstItem = MateriData.getItemsBySubId(
                babIndex, subBabs.first['subId'] as String)
            .first;
        final points = MateriData.getPoinPenjelasan(firstItem);
        if (points.isNotEmpty) {
          expect(
              find.text(
                  _visiblePointTitle(points.first['judulPoin'] as String)),
              findsOneWidget);
          expect(find.text(points.first['isiPenjelasan'] as String),
              findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        expect(ttsCalls, isEmpty);
      });
    }
  }
}

String _visiblePointTitle(String title) {
  return title.replaceFirst(RegExp(r'^\s*\d+\s*[.)-]\s*'), '').trim();
}

IconButton _previousButton(WidgetTester tester) {
  return tester.widget<IconButton>(
    find.descendant(
      of: find.byKey(const ValueKey('previous-material-button')),
      matching: find.byType(IconButton),
    ),
  );
}

IconButton _nextButton(WidgetTester tester) {
  return tester.widget<IconButton>(
    find.descendant(
      of: find.byKey(const ValueKey('next-material-button')),
      matching: find.byType(IconButton),
    ),
  );
}

Future<void> _useLandscape(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(960, 540));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

Future<void> _pumpBelajarFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _nextCard(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('next-material-button')));
  await tester.pumpAndSettle();
}

Future<void> _pumpDetail(
  WidgetTester tester, {
  required String subId,
}) async {
  final babIndex = int.parse(subId.split('_')[0].replaceAll('bab', '')) - 1;
  final bab = MateriData.dataBabBelajar[babIndex];
  await tester.pumpWidget(
    MaterialApp(
      home: BelajarDetailScreen(
        babIndex: babIndex,
        bab: bab,
        subId: subId,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openDetailRoute(
  WidgetTester tester, {
  required String subId,
}) async {
  final babIndex = int.parse(subId.split('_')[0].replaceAll('bab', '')) - 1;
  final bab = MateriData.dataBabBelajar[babIndex];
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              key: const ValueKey('open-detail-route'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => BelajarDetailScreen(
                      babIndex: babIndex,
                      bab: bab,
                      subId: subId,
                    ),
                  ),
                );
              },
              child: const Text('Daftar Materi'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const ValueKey('open-detail-route')));
  await tester.pumpAndSettle();
}
