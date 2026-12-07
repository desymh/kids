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

  test('Bab 1 contains the requested three cards and explanation points', () {
    final bab = MateriData.dataBabBelajar.first;
    final items = (bab['items'] as List).cast<Map<String, dynamic>>();

    expect(items, hasLength(3));
    expect(
      items.map((item) => item['judulKartu']),
      [
        'Dua Kalimat Syahadat & Maknanya',
        '5 Rukun Islam (Safinatun Najah)',
        '6 Rukun Iman (Safinatun Najah)',
      ],
    );
    expect(
      items.map((item) => MateriData.getPoinPenjelasan(item).length),
      [3, 5, 6],
    );
    expect(
      items.first['teksArab'],
      'أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللهِ',
    );
    expect(
      items.first['teksLatin'],
      'Asyhadu an laa ilaaha illallaah, wa asyhadu anna Muhammadar Rasuulullaah.',
    );
    expect(
      items.first['arti'],
      'Aku bersaksi bahwa tidak ada Tuhan selain Allah, dan aku bersaksi bahwa Nabi Muhammad adalah utusan Allah.',
    );
  });

  test('Bab 2 contains five structured cards with 3/3/6/9/4 points', () {
    final items = _itemsForChapter(2);

    expect(items, hasLength(5));
    expect(
      items.map((item) => item['judulKartu']),
      [
        'Air Suci Menyucikan (Air Mutlak)',
        '3 Jenis Najis & Cara Menyucikannya (Safinatun Najah)',
        '6 Rukun Wudhu & Niatnya (Safinatun Najah)',
        'Tata Cara Wudhu & Gerakannya',
        '4 Hal yang Membatalkan Wudhu (Safinatun Najah)',
      ],
    );
    expect(
      items.map((item) => MateriData.getPoinPenjelasan(item).length),
      [3, 3, 6, 9, 4],
    );
    expect(
      _pointTitles(items[2]),
      [
        '1. Niat di Dalam Hati',
        '2. Membasuh Seluruh Wajah',
        '3. Membasuh Kedua Tangan sampai Siku',
        '4. Mengusap Sebagian Kepala',
        '5. Membasuh Kedua Kaki sampai Mata Kaki',
        '6. Tertib (Berurutan)',
      ],
    );
    final rukunPoints = MateriData.getPoinPenjelasan(items[2]);
    expect(
      rukunPoints.take(5).map((point) => point['gambarGerakan']),
      [
        'assets/images/wudhu_1_niat.png',
        'assets/images/wudhu_5_muka.png',
        'assets/images/wudhu_6_tangan.png',
        'assets/images/wudhu_7_kepala.png',
        'assets/images/wudhu_9_kaki.png',
      ],
    );
    expect(
      rukunPoints.last['galeriGerakan'],
      [
        'assets/images/wudhu_1_niat.png',
        'assets/images/wudhu_5_muka.png',
        'assets/images/wudhu_6_tangan.png',
        'assets/images/wudhu_7_kepala.png',
        'assets/images/wudhu_9_kaki.png',
      ],
    );
    final wudhuPoints = MateriData.getPoinPenjelasan(items[3]);
    expect(
      wudhuPoints.map((point) => point['gambarGerakan']),
      [
        'assets/images/wudhu_1_niat.png',
        'assets/images/wudhu_2_telapak_tangan.png',
        'assets/images/wudhu_3_kumur.png',
        'assets/images/wudhu_4_hidung.png',
        'assets/images/wudhu_5_muka.png',
        'assets/images/wudhu_6_tangan.png',
        'assets/images/wudhu_7_kepala.png',
        'assets/images/wudhu_8_telinga.png',
        'assets/images/wudhu_9_kaki.png',
      ],
    );
    expect(wudhuPoints.first['bacaanArab'], isNotEmpty);
    expect(wudhuPoints.first['artiBacaan'], isNotEmpty);
    expect(
      wudhuPoints.map((point) => point['jenisGerakan']),
      ['Wajib', 'Sunnah', 'Sunnah', 'Sunnah', 'Wajib', 'Wajib', 'Wajib', 'Wajib', 'Wajib'],
    );
    expect(
      MateriData.getPoinPenjelasan(items[1]).last['isiPenjelasan'],
      'Contohnya air liur atau sentuhan basah anjing dan babi. Cara menyucikannya: wajib dibasuh air suci sebanyak 7 kali, dan salah satunya dicampur dengan tanah/debu suci.',
    );
  });

  test('Bab 3 contains four structured cards with 4/8/3/4 points', () {
    final items = _itemsForChapter(3);

    expect(items, hasLength(4));
    expect(
      items.map((item) => MateriData.getPoinPenjelasan(item).length),
      [4, 8, 3, 4],
    );
    expect(
      _pointTitles(items[1]),
      [
        'Niat, Takbiratul Ihram & Berdiri Tegak',
        'Sedekap & Membaca Surat Al-Fatihah',
        'Rukuk dengan Thuma’ninah',
        'I’tidal (Berdiri Tegak Kembali)',
        'Sujud Pertama & Kedua',
        'Duduk Antara Dua Sujud',
        'Tahiyat Akhir & Shalawat',
        'Salam',
      ],
    );
    final prayerPoints = MateriData.getPoinPenjelasan(items[1]);
    expect(
      prayerPoints.map((point) => point['gambarGerakan']),
      List.generate(
        8,
        (index) => 'assets/images/shalat_${index + 1}_${[
          'takbir',
          'sedekap',
          'rukuk',
          'itidal',
          'sujud',
          'duduk_sujud',
          'tahiyat',
          'salam',
        ][index]}.png',
      ),
    );
    for (final point in prayerPoints) {
      expect(point['bacaanArab'], isNotEmpty);
      expect(point['artiBacaan'], isNotEmpty);
      expect(point['keteranganBacaan'], isNotEmpty);
      expect(point['teksLatin'], isNull);
    }
    expect(
      prayerPoints[2]['isiPenjelasan'],
      'Membungkukkan badan hingga punggung rata dan tangan memegang lutut dengan tenang sejenak.',
    );
  });

  test('Bab 4 contains three structured cards with 3/3/4 points', () {
    final items = _itemsForChapter(4);

    expect(items, hasLength(3));
    expect(
      items.map((item) => MateriData.getPoinPenjelasan(item).length),
      [3, 3, 4],
    );
    expect(
      _pointTitles(items[2]),
      [
        'Makan dan Minum dengan Sengaja',
        'Muntah dengan Sengaja',
        'Memasukkan Benda ke Lubang Tubuh Terbuka',
        'Hilang Akal / Pingsan Sepanjang Hari',
      ],
    );
    for (final item in items) {
      expect(item['poinPenjelasan'], isA<List>());
      expect(item['penjelasanAnak'], isNull);
    }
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
    await _pumpDetail(tester, MateriData.dataBabBelajar.first);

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
    expect(find.text('Bab 1: Pondasi Islam'), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('materi-detail-board'))).dy,
      lessThan(12),
    );

    expect(find.text('Kartu 1 dari 4'), findsNothing);
    expect(find.text('Dua Kalimat Syahadat & Maknanya'), findsOneWidget);
    final backButtonRect = tester.getRect(
      find.byKey(const ValueKey('materi-detail-back-button')),
    );
    final boardRect = tester.getRect(
      find.byKey(const ValueKey('materi-detail-board')),
    );
    expect(backButtonRect.right, lessThanOrEqualTo(boardRect.left));
    expect(
      find.text(
        'أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللهِ',
      ),
      findsOneWidget,
    );
    expect(find.text('Bacaan Latin'), findsNothing);
    expect(
      find.text(
        'Asyhadu an laa ilaaha illallaah, wa asyhadu anna Muhammadar Rasuulullaah.',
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
      4,
    );
    expect(find.byKey(const ValueKey('complete-material-button')), findsNothing);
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
    await _pumpDetail(tester, MateriData.dataBabBelajar.first);

    await tester.tap(find.byKey(const ValueKey('next-material-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('materi-point-slide-0')), findsOneWidget);
    expect(find.text('Apa itu Syahadat?'), findsOneWidget);
    expect(
      find.text(
        'Syahadat adalah kalimat persaksian dan janji setia seorang muslim, sekaligus pintu gerbang pertama masuk ke dalam agama Islam.',
      ),
      findsOneWidget,
    );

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
      MateriData.dataBabBelajar.first,
      itemIndex: 1,
    );

    expect(find.text('5 Rukun Islam'), findsOneWidget);
    expect(find.textContaining('(Safinatun Najah)'), findsNothing);

    for (var page = 2; page <= 6; page++) {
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

    expect(find.text('Ibadah Haji bagi yang Mampu'), findsOneWidget);
    expect(find.byKey(const ValueKey('complete-material-button')), findsOneWidget);
    expect(find.text('Selesai Belajar (+2 ❤️ Nyawa)'), findsOneWidget);
    expect(_nextButton(tester).onPressed, isNull);
    expect(_previousButton(tester).onPressed, isNotNull);
  });

  testWidgets('Rukun Iman keeps numbers only in circular badges',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(tester, MateriData.dataBabBelajar.first, itemIndex: 2);

    final points = MateriData.getPoinPenjelasan(_itemsForChapter(1)[2]);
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
      MateriData.dataBabBelajar.firstWhere((bab) => bab['bab'] == 2),
      itemIndex: 2,
    );

    final points = MateriData.getPoinPenjelasan(_itemsForChapter(2)[2]);
    for (var index = 0; index < points.length; index++) {
      await _nextCard(tester);
      if (index < 5) {
        final image = tester.widget<Image>(
          find.byKey(ValueKey('materi-point-image-$index')),
        );
        expect(
          (image.image as AssetImage).assetName,
          points[index]['gambarGerakan'],
        );
      } else {
        final gallery = (points[index]['galeriGerakan'] as List).cast<String>();
        for (var imageIndex = 0; imageIndex < gallery.length; imageIndex++) {
          final image = tester.widget<Image>(
            find.byKey(ValueKey('materi-point-gallery-$index-$imageIndex')),
          );
          expect((image.image as AssetImage).assetName, gallery[imageIndex]);
        }
      }
      expect(tester.takeException(), isNull);
    }
    expect(find.byKey(const ValueKey('complete-material-button')), findsOneWidget);
  });

  testWidgets('wudhu sequence shows every prepared movement image',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(
      tester,
      MateriData.dataBabBelajar.firstWhere((bab) => bab['bab'] == 2),
      itemIndex: 3,
    );

    expect(find.text('Tata Cara Wudhu & Gerakannya'), findsOneWidget);
    final points = MateriData.getPoinPenjelasan(_itemsForChapter(2)[3]);
    for (var index = 0; index < points.length; index++) {
      await _nextCard(tester);
      final image = tester.widget<Image>(
        find.byKey(ValueKey('materi-point-image-$index')),
      );
      expect(
        (image.image as AssetImage).assetName,
        points[index]['gambarGerakan'],
      );
      expect(image.fit, BoxFit.contain);
      expect(
        find.text(points[index]['isiPenjelasan'] as String),
        findsOneWidget,
      );
      final movementType = points[index]['jenisGerakan'] as String;
      expect(
        find.descendant(
          of: find.byKey(ValueKey('materi-point-type-$index')),
          matching: find.text(movementType.toUpperCase()),
        ),
        findsOneWidget,
      );
      if (index == 0) {
        expect(find.text(points.first['bacaanArab'] as String), findsOneWidget);
        expect(find.text(points.first['artiBacaan'] as String), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
    expect(find.byKey(const ValueKey('complete-material-button')), findsOneWidget);
    expect(ttsCalls, isEmpty);
  });

  testWidgets('prayer sequence shows every movement image and reading',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(
      tester,
      MateriData.dataBabBelajar.firstWhere((bab) => bab['bab'] == 3),
      itemIndex: 1,
    );

    final points = MateriData.getPoinPenjelasan(_itemsForChapter(3)[1]);
    for (var index = 0; index < points.length; index++) {
      await _nextCard(tester);
      final image = tester.widget<Image>(
        find.byKey(ValueKey('materi-point-image-$index')),
      );
      expect(
        (image.image as AssetImage).assetName,
        points[index]['gambarGerakan'],
      );
      expect(image.fit, BoxFit.contain);
      expect(find.text(points[index]['bacaanArab'] as String), findsOneWidget);
      expect(find.text(points[index]['artiBacaan'] as String), findsOneWidget);
      expect(
        find.text(points[index]['keteranganBacaan'] as String),
        findsOneWidget,
      );
      expect(find.text('Bacaan'), findsOneWidget);
      expect(find.text('Bacaan Latin'), findsNothing);
      expect(tester.takeException(), isNull);
    }
    expect(find.byKey(const ValueKey('complete-material-button')), findsOneWidget);
    expect(ttsCalls, isEmpty);
  });

  testWidgets('prayer visual slides fit a short landscape screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(640, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpDetail(
      tester,
      MateriData.dataBabBelajar.firstWhere((bab) => bab['bab'] == 3),
      itemIndex: 1,
    );

    final points = MateriData.getPoinPenjelasan(_itemsForChapter(3)[1]);
    for (var index = 0; index < points.length; index++) {
      await _nextCard(tester);
      expect(
        find.byKey(ValueKey('materi-point-image-$index')),
        findsOneWidget,
      );
      expect(find.text(points[index]['bacaanArab'] as String), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Bab 4 exposes the fourth fasting invalidation point',
      (tester) async {
    await _useLandscape(tester);
    await _pumpDetail(tester, MateriData.dataBabBelajar[3], itemIndex: 2);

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

    await _pumpDetail(tester, MateriData.dataBabBelajar.first);
    expect(find.byKey(const ValueKey('materi-intro-slide')), findsOneWidget);

    await _nextCard(tester);
    expect(find.byKey(const ValueKey('materi-point-slide-0')), findsOneWidget);

    await _nextCard(tester);
    await _nextCard(tester);
    expect(find.byKey(const ValueKey('materi-point-slide-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('complete-material-button')), findsOneWidget);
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
      MateriData.dataBabBelajar.first,
      itemIndex: 2,
    );
    for (var i = 0; i < 6; i++) {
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
    expect(find.text('5 Rukun Islam'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await _pumpBelajarFrames(tester);
    expect(find.byType(SubMateriListScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await _pumpBelajarFrames(tester);
    expect(find.byType(BelajarScreen), findsOneWidget);
  });

  for (final bab in MateriData.dataBabBelajar.skip(1)) {
    testWidgets('Bab ${bab['bab']} opens its first explanation card',
        (tester) async {
      await _useLandscape(tester);
      await _pumpDetail(tester, bab);

      await _nextCard(tester);
      final firstPoint = MateriData.getPoinPenjelasan(
        Map<String, dynamic>.from((bab['items'] as List).first as Map),
      ).first;
      expect(find.text(_visiblePointTitle(firstPoint['judulPoin'] as String)),
          findsOneWidget);
      expect(find.text(firstPoint['isiPenjelasan'] as String), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(ttsCalls, isEmpty);
    });
  }
}

List<Map<String, dynamic>> _itemsForChapter(int chapter) {
  final bab = MateriData.dataBabBelajar.firstWhere(
    (item) => item['bab'] == chapter,
  );
  return (bab['items'] as List).cast<Map<String, dynamic>>();
}

List<String> _pointTitles(Map<String, dynamic> item) {
  return MateriData.getPoinPenjelasan(item)
      .map((point) => point['judulPoin'] as String)
      .toList();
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
  WidgetTester tester,
  Map<String, dynamic> bab, {
  int itemIndex = 0,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: BelajarDetailScreen(
        babIndex: (bab['bab'] as int) - 1,
        bab: bab,
        itemIndex: itemIndex,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openDetailRoute(
  WidgetTester tester,
  Map<String, dynamic> bab, {
  int itemIndex = 0,
}) async {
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
                      babIndex: (bab['bab'] as int) - 1,
                      bab: bab,
                      itemIndex: itemIndex,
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
