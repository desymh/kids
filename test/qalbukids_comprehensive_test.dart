// Audit menyeluruh QalbuKids untuk tabel Hasil & Pembahasan jurnal:
// Metode 1 (Adaptive Fisher-Yates), Metode 2 (FSM + Peti Harta Karun),
// dan pengujian fungsional black-box (materi, bintang, ekonomi toko/energi).
// Setiap skenario mencetak satu baris ringkasan; ringkasan akhir dicetak
// oleh tearDownAll dari jurnal yang terkumpul.
import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qalbukids/core/fisher_yates_shuffle.dart';
import 'package:qalbukids/core/fsm/adventure_fsm.dart';
import 'package:qalbukids/core/storage_service.dart';
import 'package:qalbukids/data/bank_soal.dart';
import 'package:qalbukids/game/qalbukids_adventure_game.dart';
import 'package:qalbukids/screens/adventure_screen.dart';
import 'package:qalbukids/screens/toko_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

final List<String> _journal = <String>[];
int _scenarioNo = 0;

void _record(String scenario, String detail) {
  _scenarioNo++;
  final line =
      'H$_scenarioNo | $scenario | BERHASIL | $detail';
  _journal.add(line);
  debugPrint(line);
}

List<Map<String, dynamic>> _questionsOfBab(int bab) =>
    BankSoal.bank.where((q) => q['pulauId'] == bab).toList();

List<Map<String, dynamic>> _sessionPart(
  Map<String, dynamic> session,
  String key,
) =>
    (session[key] as List).cast<Map<String, dynamic>>();

String _idOf(Map<String, dynamic> question) => question['id'].toString();

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 400));
}

/// ListView horizontal toko bersifat lazy: paket di luar viewport belum
/// ter-build, jadi geser daftar terlebih dahulu sampai paket ditemukan.
Future<Finder> _revealPackage(WidgetTester tester, int packageNo) async {
  final finder = find.byKey(ValueKey('shop-package-$packageNo'));
  final list = find.byKey(const ValueKey('shop-package-list'));
  for (var attempt = 0; attempt < 8 && finder.evaluate().isEmpty; attempt++) {
    await tester.drag(list, const Offset(-400, 0));
    await _pumpFrames(tester);
  }
  await tester.ensureVisible(finder);
  await _pumpFrames(tester);
  return finder;
}

Future<QalbuKidsAdventureGame> _pumpGame(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(960, 540);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  final game = QalbuKidsAdventureGame(
    pulauId: 1,
    onGateTriggered: () {},
    obstaclesEnabled: false,
  );
  await tester.runAsync(() async {
    await tester.pumpWidget(MaterialApp(home: GameWidget(game: game)));
    await Future<void>.sync(() => game.toBeLoaded())
        .timeout(const Duration(seconds: 12));
    await tester.pump();
  });
  game.pauseEngine();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
  });
  return game;
}

class _ShopSpec {
  final int packageNo;
  final int coins0;
  final int lives0;
  final int energy0;
  final int coins1;
  final int lives1;
  final int energy1;
  final String successLabel;

  const _ShopSpec({
    required this.packageNo,
    required this.coins0,
    required this.lives0,
    required this.energy0,
    required this.coins1,
    required this.lives1,
    required this.energy1,
    required this.successLabel,
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDownAll(() {
    debugPrint('');
    debugPrint('================ RINGKASAN AUDIT QALBUKIDS ================');
    for (final line in _journal) {
      debugPrint(line);
    }
    debugPrint('------------------------------------------------------------');
    debugPrint('Total skenario terekam: ${_journal.length} (semua BERHASIL)');
    debugPrint('============================================================');
  });

  group('METODE 1 - Adaptive Fisher-Yates Shuffle', () {
    test('Bank soal memuat 6 bab x 40 soal dengan ID unik', () {
      expect(BankSoal.bank.length, 240);
      final perBab = <String>[];
      for (var bab = 1; bab <= 6; bab++) {
        final questions = _questionsOfBab(bab);
        expect(questions.length, 40, reason: 'Bab $bab harus 40 soal');
        final ids = questions.map(_idOf).toSet();
        expect(ids.length, 40, reason: 'ID Bab $bab harus unik');
        perBab.add('Bab $bab=${questions.length} soal');
      }
      _record('Bank soal 6 bab x 40 soal (ID unik)', perBab.join(', '));
    });

    test('Sesi adaptif 18 soal per bab bebas duplikasi (0%)', () {
      final originalById = <String, Map<String, dynamic>>{
        for (final q in BankSoal.bank) _idOf(q): q,
      };
      final details = <String>[];
      for (var bab = 1; bab <= 6; bab++) {
        final session = BankSoal.getAdaptiveAdventureSession(bab, const []);
        final journey = _sessionPart(session, 'soalPerjalanan');
        final exam = _sessionPart(session, 'soalUjianUstadz');
        expect(journey.length, 11, reason: 'soalPerjalanan Bab $bab');
        expect(exam.length, 9, reason: 'soalUjianUstadz Bab $bab');

        final session18 = [...journey, ...exam].take(18).toList();
        expect(session18.length, 18);
        final ids18 = session18.map(_idOf).toList();
        expect(ids18.toSet().length, 18,
            reason: 'Duplikasi sesi 18 soal Bab $bab harus 0%');

        for (final question in [...journey, ...exam]) {
          final options = (question['opsi'] as List).cast<String>();
          expect(options.length, 4);
          expect(options.toSet().length, 4);
          final correctIndex = question['jawabanBenar'] as int;
          expect(correctIndex, inInclusiveRange(0, 3));
          final original = originalById[_idOf(question)]!;
          final originalOptions =
              (original['opsi'] as List).cast<String>();
          expect(options[correctIndex],
              originalOptions[original['jawabanBenar'] as int],
              reason: 'Jawaban benar harus utuh setelah diacak');
        }
        details.add('Bab $bab: Set=18/18 unik');
      }
      _record('Sesi 18 soal 6 bab tanpa duplikasi',
          '${details.join('; ')}; opsi 4 unik & kunci jawaban utuh');
    });

    test('Fisher-Yates murni: permutasi, tidak memutasi masukan, seed tetap',
        () {
      final input = List<int>.generate(10, (i) => i + 1);
      final snapshot = List<int>.from(input);
      final shuffled =
          FisherYatesShuffler.shuffle(input, random: Random(7));
      expect([...shuffled]..sort(), snapshot);
      expect(input, snapshot, reason: 'List masukan tidak boleh berubah');
      expect(FisherYatesShuffler.shuffle(input, random: Random(99)),
          FisherYatesShuffler.shuffle(input, random: Random(99)));
      expect(FisherYatesShuffler.shuffle(<int>[], random: Random(1)),
          isEmpty);
      expect(FisherYatesShuffler.shuffle(<int>[1], random: Random(1)),
          <int>[1]);
      _record('Fisher-Yates murni (permutasi, tanpa mutasi, seed tetap)',
          'seed 99 menghasilkan urutan yang sama; elemen 1..10 utuh');
    });

    test('10 percobaan pengacakan berurutan menghasilkan urutan bervariasi',
        () {
      final bab1 = _questionsOfBab(1);
      const fixedId = 'bab1_01';
      final orders = <String>{};
      final notes = <String>[];
      for (var trial = 0; trial < 10; trial++) {
        final shuffled = FisherYatesShuffler.shuffle(
          bab1,
          random: Random(1000 + trial),
        );
        final ids = shuffled.map(_idOf).toList();
        expect(ids.toSet().length, 40);
        orders.add(ids.join(','));
        notes.add(
          'T${trial + 1}: awal=${ids.first}, indeks $fixedId=${ids.indexOf(fixedId)}',
        );
      }
      expect(orders.length, 10,
          reason: 'Kesepuluh urutan harus saling berbeda');
      _record('10x pengacakan Bab 1 selalu bervariasi',
          '${orders.length}/10 urutan berbeda; ${notes.join('; ')}');
    });

    test('Wrong-Answer Pool: 5 soal salah diprioritaskan masuk sesi berikut',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      const wrongIds = <String>[
        'bab1_03',
        'bab1_11',
        'bab1_19',
        'bab1_27',
        'bab1_35',
      ];
      for (final id in wrongIds) {
        await storage.recordWrongQuestion(1, id);
      }
      final stored = await storage.getWrongQuestionIds(1);
      expect(stored.toSet(), wrongIds.toSet());

      final session =
          BankSoal.getAdaptiveAdventureSession(1, stored);
      final sessionIds = <String>{
        ..._sessionPart(session, 'soalPerjalanan').map(_idOf),
        ..._sessionPart(session, 'soalUjianUstadz').map(_idOf),
      };
      expect(sessionIds.length, 20);
      expect(sessionIds.containsAll(wrongIds), isTrue,
          reason: 'Kelima soal salah harus hadir pada sesi adaptif');

      final seeded = FisherYatesShuffler.generateAdaptiveSession(
        1,
        _questionsOfBab(1),
        wrongQuestionIds: wrongIds,
        random: Random(42),
      );
      final seededIds = <String>[
        ..._sessionPart(seeded, 'soalPerjalanan').map(_idOf),
        ..._sessionPart(seeded, 'soalUjianUstadz').map(_idOf),
      ];
      final positions = wrongIds
          .map((id) => '$id@idx${seededIds.indexOf(id)}')
          .join(', ');
      expect(seededIds.toSet().containsAll(wrongIds), isTrue);
      _record('Wrong-Answer Pool (5 soal salah diprioritaskan)',
          '5/5 soal salah hadir di sesi 20 soal; posisi seed42: $positions');
    });

    test('acakSoalDanOpsi menolak indeks/opsi tidak valid', () {
      final valid = Map<String, dynamic>.from(BankSoal.bank.first);
      final processed = FisherYatesShuffler.acakSoalDanOpsi(
        valid,
        random: Random(3),
      );
      final originalOptions = (valid['opsi'] as List).cast<String>();
      final processedOptions = (processed['opsi'] as List).cast<String>();
      expect(processedOptions[processed['jawabanBenar'] as int],
          originalOptions[valid['jawabanBenar'] as int]);

      expect(
        () => FisherYatesShuffler.acakSoalDanOpsi({
          'id': 'uji',
          'opsi': ['A', 'B', 'C', 'D'],
          'jawabanBenar': 4,
        }),
        throwsArgumentError,
      );
      expect(
        () => FisherYatesShuffler.acakSoalDanOpsi({
          'id': 'uji',
          'opsi': ['A', 'A', 'B', 'C'],
          'jawabanBenar': 0,
        }),
        throwsArgumentError,
      );
      _record('Validasi acakSoalDanOpsi',
          'indeks benar di luar 0..3 dan opsi duplikat ditolak');
    });
  });

  group('METODE 2 - FSM, 6 Pos, Peti Harta Karun, Susun Urutan, Gerbang',
      () {
    test('Jalur FSM penuh: locked -> ujian -> kunci -> susun urutan -> '
        'klaim kunci -> unlocked', () {
      final fsm = AdventureFSM();
      expect(fsm.gateState, GateState.locked);
      expect(fsm.playerState, PlayerState.idle);
      expect(fsm.canMove, isTrue);

      expect(fsm.beginUstadzQuiz(), isTrue);
      expect(fsm.gateState, GateState.ustadzQuiz);
      expect(fsm.playerState, PlayerState.interact);
      expect(fsm.canMove, isFalse);
      expect(fsm.beginUstadzQuiz(), isFalse);

      expect(fsm.finishQuiz(skor: 34, jumlahBenar: 6), isTrue);
      expect(fsm.gateState, GateState.hasKey);
      expect(fsm.hasKey, isTrue);
      expect(fsm.playerState, PlayerState.idle);

      expect(fsm.beginGatePuzzle(), isTrue);
      expect(fsm.gateState, GateState.gatePuzzle);
      expect(fsm.canMove, isFalse);

      expect(fsm.claimGateKey(), isTrue);
      expect(fsm.gateState, GateState.hasKey);

      expect(fsm.openGate(), isTrue);
      expect(fsm.gateState, GateState.unlocked);
      expect(fsm.openGate(), isFalse);
      _record('FSM jalur sukses sampai Gerbang Terbuka (unlocked)',
          'locked > ustadzQuiz > hasKey > gatePuzzle > hasKey > unlocked');
    });

    test('Skor <6/18 pada Pos ke-6 menggagalkan syarat 1 bintang', () {
      final fsm = AdventureFSM();
      fsm.beginUstadzQuiz();
      expect(fsm.finishQuiz(skor: 28, jumlahBenar: 5), isFalse);
      expect(fsm.gateState, GateState.locked);
      expect(fsm.hasKey, isFalse);
      expect(fsm.gateAttemptsLeft, 3);
      expect(fsm.beginUstadzQuiz(), isTrue,
          reason: 'Pemain dapat mengulang ujian setelah gagal');
      _record('FSM gagal ujian (<6/18 benar)',
          'state kembali locked, kunci ditolak, percobaan ulang tersedia');
    });

    test('Gagal menyusun urutan materi mempertahankan kunci untuk dicoba lagi',
        () {
      final fsm = AdventureFSM();
      fsm.beginUstadzQuiz();
      fsm.finishQuiz(skor: 67, jumlahBenar: 12);
      fsm.beginGatePuzzle();

      expect(fsm.finishGatePuzzle(passed: false), isFalse);
      expect(fsm.gateState, GateState.hasKey);
      expect(fsm.hasKey, isTrue);
      expect(fsm.gateAttemptsLeft, 3);
      expect(fsm.beginGatePuzzle(), isTrue,
          reason: 'Tantangan susun urutan dapat diulang');

      expect(fsm.finishGatePuzzle(passed: true), isFalse,
          reason: 'Susun urutan lulus -> hasKey, belum unlocked');
      expect(fsm.gateState, GateState.hasKey);
      fsm.cancelGatePuzzle();
      expect(fsm.beginGatePuzzle(), isTrue);
      expect(fsm.claimGateKey(), isTrue);
      expect(fsm.openGate(), isTrue);
      expect(fsm.gateState, GateState.unlocked);
      _record('FSM gagal susun urutan lalu berhasil',
          'gagal -> tetap hasKey (attempts=3); lulus -> klaim kunci -> unlocked');
    });

    test('Penjaga transisi FSM dan jalur skor lama (passScore=60)', () {
      final fsm = AdventureFSM();
      expect(fsm.finishQuiz(skor: 100, jumlahBenar: 18), isFalse);
      expect(fsm.openGate(), isFalse);
      expect(fsm.claimGateKey(), isFalse);
      expect(fsm.beginGatePuzzle(), isFalse);
      fsm.cancelQuiz();
      expect(fsm.gateState, GateState.locked);

      fsm.beginUstadzQuiz();
      fsm.updateMovement(true);
      expect(fsm.playerState, PlayerState.interact);
      fsm.cancelQuiz();
      expect(fsm.gateState, GateState.locked);

      fsm.beginUstadzQuiz();
      expect(fsm.finishQuiz(skor: 59), isFalse);
      fsm.beginUstadzQuiz();
      expect(fsm.finishQuiz(skor: 60), isTrue);
      _record('Penjaga FSM + ambang skor lama',
          'transisi lintas-state ditolak; skor 59 gagal, 60 lulus');
    });

    test('Evaluasi 6 Pos (18 soal): jumlah per pos menentukan lulus/bintang',
        () {
      expect(AdventureFSM.finalExamPassScore, 6);
      final cases = <({List<int> pos, int total, int stars, bool passed})>[
        (pos: [3, 3, 3, 3, 3, 3], total: 18, stars: 3, passed: true),
        (pos: [2, 2, 2, 2, 2, 2], total: 12, stars: 2, passed: true),
        (pos: [1, 1, 1, 1, 1, 1], total: 6, stars: 1, passed: true),
        (pos: [1, 1, 1, 1, 1, 0], total: 5, stars: 0, passed: false),
        (pos: [0, 0, 0, 0, 0, 0], total: 0, stars: 0, passed: false),
      ];
      final details = <String>[];
      for (final c in cases) {
        final total = c.pos.fold<int>(0, (sum, n) => sum + n);
        expect(total, c.total);
        final fsm = AdventureFSM();
        fsm.beginUstadzQuiz();
        final gotKey = fsm.finishQuiz(skor: 0, jumlahBenar: total);
        expect(gotKey, c.passed, reason: 'total=$total');
        expect(posStarsForTotalBenar(total), c.stars,
            reason: 'bintang total=$total');
        expect(total == 18, c.stars == 3);
        details.add('${c.pos.join('+')}=$total -> ${c.stars}★ '
            '${c.passed ? "lulus" : "gagal"}');
      }
      _record('Evaluasi 6 Pos menuju syarat kunci gerbang',
          details.join('; '));
    });

    test('Urutan rukun tiap bab tersedia dan berurutan benar', () {
      expect(
        BankSoal.urutanRukun(1),
        ['Syahadat', 'Mendirikan Shalat', 'Menunaikan Zakat',
         'Puasa Ramadhan', 'Haji ke Baitullah'],
      );
      expect(BankSoal.urutanRukun(3).length, 9);
      expect(BankSoal.urutanRukun(3).first, 'Niat');
      expect(BankSoal.urutanRukun(3).last, 'Salam');
      for (var bab = 1; bab <= 6; bab++) {
        expect(BankSoal.urutanRukun(bab), isNotEmpty,
            reason: 'Bab $bab harus memiliki urutan rukun');
      }
      expect(BankSoal.urutanRukun(99), isEmpty);
      _record('BankSoal.urutanRukun 6 bab',
          'Bab 1 diawali Syahadat; Bab 3 berisi 9 langkah Niat..Salam');
    });

    test('Partisi Peti Harta Karun: 11 soal terbagi utuh tanpa duplikasi',
        () {
      final eleven = List<Map<String, dynamic>>.generate(
        11,
        (i) => <String, dynamic>{'id': 'peti_$i'},
      );
      final details = <String>[];
      for (var seed = 0; seed < 10; seed++) {
        final groups =
            partitionTreasureChestQuestions(eleven, random: Random(seed));
        expect(groups.length, inInclusiveRange(4, 6));
        final flat = groups.expand((g) => g).toList();
        expect(flat.length, 11);
        expect(flat.map((q) => q['id']).toSet().length, 11);
        for (final group in groups) {
          expect(group.length, inInclusiveRange(1, 3));
        }
        details.add('seed$seed=${groups.map((g) => g.length).join('/')}');
      }
      expect(
        () => partitionTreasureChestQuestions(
          eleven.take(10).toList(),
          random: Random(1),
        ),
        throwsArgumentError,
      );
      _record('Partisi Peti Harta Karun (11 soal)',
          '10 seed: 4-6 peti, isi 1-3 soal, total 11 unik; ${details.join(', ')}');
    });

    testWidgets('Double Jump maksimal 2x dan kepiting membeku saat jeda',
        (tester) async {
      final game = await _pumpGame(tester);
      final crabs = game.movingPatrolObstacles.toList();
      expect(crabs, isNotEmpty);

      expect(game.isPaused, isTrue);
      final frozenAtPause = crabs.map((c) => c.position.x).toList();
      for (var i = 0; i < 10; i++) {
        game.update(1 / 60);
      }
      expect(crabs.map((c) => c.position.x).toList(), frozenAtPause,
          reason: 'Kepiting tidak boleh bergerak saat jeda');

      game.resumeEngine();
      expect(game.isPaused, isFalse);
      final crab = crabs.first;
      game.player.position.x = crab.position.x - 100;
      final crabX0 = crab.position.x;
      for (var i = 0; i < 5; i++) {
        game.update(0.1);
      }
      expect(crab.position.x, lessThan(crabX0),
          reason: 'Kepiting harus bergerak saat permainan jalan');
      final movedBy = crabX0 - crab.position.x;

      game.pauseEngine();
      final crabX1 = crab.position.x;
      for (var i = 0; i < 10; i++) {
        game.update(0.1);
      }
      expect(crab.position.x, crabX1);

      game.resumeEngine();
      for (var i = 0; i < 180 && !game.isOnGround; i++) {
        game.update(1 / 60);
      }
      expect(game.isOnGround, isTrue);
      expect(game.jumpCount, 0);
      game.jump();
      expect(game.jumpCount, 1);
      expect(game.velocityY, -560);
      game.jump();
      expect(game.jumpCount, 2);
      expect(game.velocityY, -500);
      final velocityAfterDouble = game.velocityY;
      game.jump();
      expect(game.jumpCount, 2, reason: 'Lompatan ketiga harus ditolak');
      expect(game.velocityY, velocityAfterDouble);

      for (var i = 0; i < 180 && !game.isOnGround; i++) {
        game.update(1 / 60);
      }
      game.pauseEngine();
      game.jump();
      expect(game.jumpCount, 0, reason: 'Lompat saat jeda harus ditolak');
      expect(game.velocityY, 0);

      _record('Double Jump + pembekuan kepiting saat jeda',
          'lompatan ke-3 ditolak (maks 2x, -560 lalu -500); '
          'kepiting bergerak ${movedBy.toStringAsFixed(1)}px saat jalan '
          'dan membeku persis saat pauseEngine()');
    });
  });

  group('FUNGSIONAL - Materi, Bintang, Ekonomi Toko/Energi', () {
    test('Klaim materi 1x +2 nyawa per sub-bab; klaim kedua ditolak',
        () async {
      SharedPreferences.setMockInitialValues({
        StorageService.keyNyawa: 5,
      });
      final storage = StorageService();

      expect(await storage.isSubMateriClaimed('bab2_bacaan_1'), isFalse);
      expect(await storage.claimSubMateriReward('bab2_bacaan_1'), isTrue);
      expect(await storage.getNyawa(), 7);
      expect(await storage.isSubMateriClaimed('bab2_bacaan_1'), isTrue);

      expect(await storage.claimSubMateriReward('bab2_bacaan_1'), isFalse);
      expect(await storage.getNyawa(), 7,
          reason: 'Klaim kedua sub-bab sama tidak menambah nyawa');

      expect(await storage.claimSubMateriReward('bab2_bacaan_2'), isTrue);
      expect(await storage.getNyawa(), 9);
      _record('Klaim +2 nyawa per sub-bab (anti-duplikat)',
          'nyawa 5 -> 7 pada klaim pertama; klaim kedua ditolak tetap 7; '
          'sub-bab lain -> 9');
    });

    test('Tangga bintang kelipatan 3 dari 0..18 benar (0/1/2/3 + piala)',
        () {
      const expectedByTotal = <int, int>{
        0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0,
        6: 1, 7: 1, 8: 1, 9: 1, 10: 1, 11: 1,
        12: 2, 13: 2, 14: 2, 15: 2, 16: 2, 17: 2,
        18: 3,
      };
      expectedByTotal.forEach((total, stars) {
        expect(posStarsForTotalBenar(total), stars,
            reason: '$total/18 benar');
      });
      expect(posStarsForTotalBenar(18) == 3, isTrue,
          reason: '18/18 memicu piala sempurna pada _finishPosSix');
      _record('Rumus bintang 0-5/6-11/12-17/18',
          'batas terverifikasi: 5=0★, 6=1★, 11=1★, 12=2★, 17=2★, 18=3★ (+piala)');
    });

    const shopSpecs = <_ShopSpec>[
      _ShopSpec(packageNo: 1, coins0: 300, lives0: 5, energy0: 0,
          coins1: 280, lives1: 6, energy1: 0,
          successLabel: 'Nyawamu bertambah 1!'),
      _ShopSpec(packageNo: 2, coins0: 300, lives0: 5, energy0: 0,
          coins1: 250, lives1: 8, energy1: 0,
          successLabel: 'Nyawamu bertambah 3!'),
      _ShopSpec(packageNo: 3, coins0: 300, lives0: 5, energy0: 0,
          coins1: 220, lives1: 10, energy1: 0,
          successLabel: 'Nyawamu bertambah 5!'),
      _ShopSpec(packageNo: 4, coins0: 300, lives0: 5, energy0: 0,
          coins1: 150, lives1: 15, energy1: 0,
          successLabel: 'Nyawamu bertambah 10!'),
      _ShopSpec(packageNo: 5, coins0: 300, lives0: 5, energy0: 0,
          coins1: 250, lives1: 5, energy1: 1,
          successLabel: 'Tabungan Energimu bertambah 1!'),
      _ShopSpec(packageNo: 6, coins0: 300, lives0: 5, energy0: 0,
          coins1: 170, lives1: 5, energy1: 3,
          successLabel: 'Tabungan Energimu bertambah 3!'),
      _ShopSpec(packageNo: 7, coins0: 300, lives0: 5, energy0: 0,
          coins1: 90, lives1: 5, energy1: 5,
          successLabel: 'Tabungan Energimu bertambah 5!'),
      _ShopSpec(packageNo: 8, coins0: 300, lives0: 5, energy0: 0,
          coins1: 300, lives1: 2, energy1: 1,
          successLabel: 'Tabungan Energimu bertambah 1!'),
      _ShopSpec(packageNo: 9, coins0: 300, lives0: 9, energy0: 0,
          coins1: 300, lives1: 1, energy1: 3,
          successLabel: 'Tabungan Energimu bertambah 3!'),
      _ShopSpec(packageNo: 10, coins0: 300, lives0: 5, energy0: 2,
          coins1: 300, lives1: 7, energy1: 1,
          successLabel: 'Nyawamu bertambah 2!'),
    ];

    for (final spec in shopSpecs) {
      testWidgets(
        'Toko paket ${spec.packageNo}: saldo awal '
        '(${spec.coins0} koin, ${spec.lives0} nyawa, ${spec.energy0} energi) '
        '-> (${spec.coins1}, ${spec.lives1}, ${spec.energy1})',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(960, 540));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          SharedPreferences.setMockInitialValues({
            StorageService.keyKoin: spec.coins0,
            StorageService.keyNyawa: spec.lives0,
            StorageService.keyTabunganEnergi: spec.energy0,
          });
          final storage = StorageService();
          await storage.init();

          await tester.pumpWidget(const MaterialApp(home: TokoScreen()));
          await _pumpFrames(tester);

          final package = await _revealPackage(tester, spec.packageNo);
          await tester.tap(
            find.descendant(of: package, matching: find.text('Tukar')),
          );
          await _pumpFrames(tester);

          expect(find.text('🎉 Berhasil!'), findsOneWidget);
          expect(find.text(spec.successLabel), findsOneWidget);
          await tester.tap(find.text('Mantap!'));
          await _pumpFrames(tester);

          expect(await storage.getKoin(), spec.coins1);
          expect(await storage.getNyawa(), spec.lives1);
          expect(await storage.getTabunganEnergi(), spec.energy1);
          _record('Toko paket ${spec.packageNo} berhasil',
              'koin ${spec.coins0}->${spec.coins1}, '
              'nyawa ${spec.lives0}->${spec.lives1}, '
              'cadangan energi ${spec.energy0}->${spec.energy1}');
        },
      );
    }

    testWidgets('Toko menolak paket nyawa->energi bila sisa nyawa < 1',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(960, 540));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Future<void> attempt({
        required int packageNo,
        required int lives,
      }) async {
        SharedPreferences.setMockInitialValues({
          StorageService.keyKoin: 300,
          StorageService.keyNyawa: lives,
          StorageService.keyTabunganEnergi: 0,
        });
        final storage = StorageService();
        await storage.init();
        await tester.pumpWidget(const MaterialApp(home: TokoScreen()));
        await _pumpFrames(tester);
        final package = await _revealPackage(tester, packageNo);
        await tester.tap(
          find.descendant(of: package, matching: find.text('Tukar')),
        );
        await _pumpFrames(tester);
        expect(find.text('Mantap!'), findsNothing);
        expect(await storage.getKoin(), 300);
        expect(await storage.getNyawa(), lives);
        expect(await storage.getTabunganEnergi(), 0);
        await tester.pumpWidget(const SizedBox.shrink());
        await _pumpFrames(tester);
      }

      await attempt(packageNo: 8, lives: 3);
      await attempt(packageNo: 9, lives: 8);
      _record('Toko sisa minimal 1 nyawa',
          'paket 8 (nyawa 3<4) dan paket 9 (nyawa 8<9) nonaktif; saldo utuh');
    });

    testWidgets('Toko menolak paket koin/energi bila saldo tidak mencukupi',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(960, 540));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Future<void> attempt({
        required int packageNo,
        required int coins,
        required int energy,
      }) async {
        SharedPreferences.setMockInitialValues({
          StorageService.keyKoin: coins,
          StorageService.keyNyawa: 5,
          StorageService.keyTabunganEnergi: energy,
        });
        final storage = StorageService();
        await storage.init();
        await tester.pumpWidget(const MaterialApp(home: TokoScreen()));
        await _pumpFrames(tester);
        final package = await _revealPackage(tester, packageNo);
        await tester.tap(
          find.descendant(of: package, matching: find.text('Tukar')),
        );
        await _pumpFrames(tester);
        expect(find.text('Mantap!'), findsNothing);
        expect(await storage.getKoin(), coins);
        expect(await storage.getNyawa(), 5);
        expect(await storage.getTabunganEnergi(), energy);
        await tester.pumpWidget(const SizedBox.shrink());
        await _pumpFrames(tester);
      }

      await attempt(packageNo: 1, coins: 19, energy: 0);
      await attempt(packageNo: 10, coins: 300, energy: 0);
      _record('Toko saldo tidak mencukupi',
          'paket 1 (19<20 koin) dan paket 10 (0 energi) nonaktif; saldo utuh');
    });
  });
}
