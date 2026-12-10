import 'dart:async';

import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/fisher_yates_shuffle.dart';
import '../core/fsm/adventure_fsm.dart';
import '../core/fsm_controller.dart';
import '../core/storage_service.dart';
import '../data/bank_soal.dart';
import '../game/qalbukids_adventure_game.dart';
import 'peta_screen.dart';
import '../widgets/adventure_start_banner.dart';

List<List<Map<String, dynamic>>> partitionTreasureChestQuestions(
  List<Map<String, dynamic>> questions, {
  math.Random? random,
}) {
  if (questions.length != 11) {
    throw ArgumentError('Peti harta karun membutuhkan tepat 11 soal.');
  }
  final activeRandom = random ?? math.Random();
  final chestCount = 4 + activeRandom.nextInt(3);
  final groups = List<List<Map<String, dynamic>>>.generate(
    chestCount,
    (index) => [questions[index]],
  );
  final remaining = FisherYatesShuffler.shuffle(
    questions.skip(chestCount).toList(),
    random: activeRandom,
  );

  for (final question in remaining) {
    final available = List<int>.generate(
      chestCount,
      (index) => index,
    ).where((index) => groups[index].length < 3).toList();
    if (available.isEmpty) {
      throw StateError('Partisi soal peti melebihi kapasitas.');
    }
    groups[available[activeRandom.nextInt(available.length)]].add(question);
  }
  return FisherYatesShuffler.shuffle(groups, random: activeRandom);
}

Future<void> unlockAdventureIslandProgress({
  required StorageService storage,
  required int pulauId,
  required int skor,
  required int jumlahBenar,
  required int bintang,
  required int nyawa,
}) async {
  await storage.saveAdventureResult(
    pulauId: pulauId,
    skor: skor,
    jumlahBenar: jumlahBenar,
    bintang: bintang,
    nyawa: nyawa,
  );
}

class AdventureScreen extends StatefulWidget {
  final int pulauId;
  final String namaPulau;
  final Duration timeLimit;
  final bool obstaclesEnabled;

  const AdventureScreen({
    super.key,
    required this.pulauId,
    required this.namaPulau,
    this.timeLimit = const Duration(seconds: 180),
    this.obstaclesEnabled = false,
  });

  @override
  State<AdventureScreen> createState() => _AdventureScreenState();
}

class _AdventureScreenState extends State<AdventureScreen> {
  static const _pesanNyawaHabis =
      'Nyawamu habis (0 ❤️)! Yuk baca materi di Menu Belajar atau selesaikan Simulasi Praktik untuk menambah nyawa.';
  static const _islandCompletionDelay = Duration(milliseconds: 2800);
  static const _pesanRintangan =
      '⚠️ Ups! Kena rintangan! Ayo lompati dan mulai dari awal jalur ya!';
  static const _pesanWaktuHabis =
      '⏰ Waktu Habis! Yuk coba lagi dan lebih sigap melompati rintangan serta menjawab kuis!';

  final StorageService _storage = StorageService();
  late final List<List<Map<String, dynamic>>> _chestQuestionGroups;
  late final List<Map<String, dynamic>> _gateQuestions;
  QalbuKidsAdventureGame? _game;
  late final Future<void> _walletReady;
  Future<void> _coinSaveQueue = Future<void>.value();
  int _koin = StorageService.defaultKoin;
  int _nyawa = StorageService.defaultNyawa;
  String _avatar = 'zaid';
  int _pendingCoinSaves = 0;
  bool _showingQuiz = false;
  bool _quizDialogVisible = false;
  bool _returningToMap = false;
  bool _timerExpired = false;
  bool _timeoutDialogOpen = false;
  bool _pauseDialogOpen = false;
  bool _gatePuzzleDialogOpen = false;
  bool _showStartOverlay = true;
  late int _remainingSeconds;
  late Timer _countdownTimer;

  int get _displayPulauId => ProgressionFSM.displayIslandNumber(widget.pulauId);

  @override
  void initState() {
    super.initState();
    unawaited(SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]));
    _loadAdventureSession();
    _remainingSeconds = math.max(1, widget.timeLimit.inSeconds);
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _handleCountdownTick(),
    );
    _walletReady = _loadWallet();
  }

  Future<void> _loadAdventureSession() async {
    final wrongQuestionIds =
        await _storage.getWrongQuestionIds(widget.pulauId);
    final session = BankSoal.getAdaptiveAdventureSession(
      widget.pulauId,
      wrongQuestionIds,
    );
    final journey = List<Map<String, dynamic>>.from(
        session['soalPerjalanan'] as List);
    final ustadz = List<Map<String, dynamic>>.from(
        session['soalUjianUstadz'] as List);
    _chestQuestionGroups = partitionTreasureChestQuestions(journey);
    // Ensure _gateQuestions always has 9 questions for Ustadz quiz
    if (ustadz.length >= 9) {
      _gateQuestions = ustadz;
    } else {
      // Fallback: get 9 questions directly from BankSoal for this pulau
      _gateQuestions = BankSoal.getSoalPetualangan(widget.pulauId).take(9).toList();
    }
    _avatar = await _storage.getAvatar();
    if (!mounted) return;
    setState(() {
      _game = QalbuKidsAdventureGame(
        pulauId: widget.pulauId,
        selectedAvatar: _avatar,
        onGateTriggered: _handleGateTriggered,
        onGuardianReminder: _showGuardianReminder,
        onGateLocked: _showGateLockedMessage,
        onGuardianTouched: _handleGuardianTouched,
        onTreasureChestTriggered: _handleTreasureChestTriggered,
        onObstacleHit: _handleObstacleHit,
        onCoinCollected: _handleCoinCollected,
        obstaclesEnabled: widget.obstaclesEnabled,
        treasureQuestionGroups: _chestQuestionGroups,
      );
    });
  }

  @override
  void dispose() {
    _countdownTimer.cancel();
    _game?.stopMoving();
    super.dispose();
  }

  Future<void> _loadWallet() async {
    final koin = await _storage.getKoin();
    final nyawa = await _storage.getNyawa();
    if (!mounted) return;
    setState(() {
      _koin = koin + _pendingCoinSaves;
      _nyawa = nyawa;
    });
  }

  void _handleCoinCollected() {
    if (!mounted) return;
    setState(() => _koin++);
    _pendingCoinSaves++;
    _coinSaveQueue = _coinSaveQueue.then((_) async {
      await _walletReady;
      await _storage.tambahKoin(1);
      _pendingCoinSaves--;
    });
  }

  void _handleObstacleHit() {
    if (!mounted || _returningToMap) return;
    unawaited(HapticFeedback.lightImpact());
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        key: const ValueKey('adventure-obstacle-warning'),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.amber[50],
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.amber[200]!),
        ),
        content: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: Colors.amber[900]),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _pesanRintangan,
                style: TextStyle(
                  color: Colors.brown[800],
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleCountdownTick() {
    if (!mounted ||
        _timerExpired ||
        _returningToMap ||
        _game!.fsm.gateState == GateState.unlocked) {
      return;
    }
    final next = _remainingSeconds - 1;
    setState(() => _remainingSeconds = math.max(0, next));
    if (next <= 0) unawaited(_handleTimeExpired());
  }

  Future<void> _handleTimeExpired() async {
    if (!mounted ||
        _timerExpired ||
        _returningToMap ||
        _game!.fsm.gateState == GateState.unlocked) {
      return;
    }
    _timerExpired = true;
    _returningToMap = true;
    _countdownTimer.cancel();
    _game!.stopMoving();
    _game!.pauseEngine();

    if (_quizDialogVisible) {
      Navigator.of(context).pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_showTimeExpiredDialog());
      });
      return;
    }
    await _showTimeExpiredDialog();
  }

  Future<void> _showTimeExpiredDialog() async {
    if (!mounted || _timeoutDialogOpen) return;
    _timeoutDialogOpen = true;
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 400,
              maxHeight: maxDialogHeight,
            ),
            child: SingleChildScrollView(
              child: AlertDialog(
                key: const ValueKey('adventure-timeout-dialog'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                icon: const Icon(Icons.timer_off_outlined,
                    color: Colors.redAccent, size: 40),
                title: const Text(
                  '⏰ Waktu Habis!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                content: Text(
                  _pesanWaktuHabis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13),
                ),
                actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _returnToMap();
                    },
                    child: const Text('Kembali ke Peta'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _restartIsland();
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 40),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    child: const Text('Ulangi Pulau', style: TextStyle(fontSize: 14)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    _timeoutDialogOpen = false;
  }

  void _startAdventure() {
    if (!mounted) return;
    setState(() {
      _showStartOverlay = false;
    });
  }

  void _returnToMapFromStart() {
    if (!mounted) return;
    _countdownTimer.cancel();
    Navigator.pop(context);
  }

  void _restartIsland() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AdventureScreen(
          pulauId: widget.pulauId,
          namaPulau: widget.namaPulau,
          obstaclesEnabled: widget.obstaclesEnabled,
        ),
      ),
    );
  }

  void _returnToMap() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const PetaScreen()),
    );
  }

  void _handleGateTriggered() {
    if (_returningToMap || _pauseDialogOpen) return;
    final gateState = _game!.fsm.gateState;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (gateState == GateState.locked) {
        unawaited(_showQuiz(
          mode: AdventureQuizMode.finalGate,
          questions: _gateQuestions,
        ));
      } else if (gateState == GateState.hasKey || gateState == GateState.gatePuzzle) {
        unawaited(_showGatePuzzleDialog());
      }
    });
  }

  void _handleGuardianTouched() {
    if (_returningToMap || _pauseDialogOpen) return;
    final gateState = _game!.fsm.gateState;
    // Allow quiz to start when state is locked OR already ustadzQuiz (game changes state before callback)
    // Don't block on _showingQuiz when gateState is ustadzQuiz - allows re-opening if dialog was dismissed
    if (gateState == GateState.locked || gateState == GateState.ustadzQuiz) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_showQuiz(
          mode: AdventureQuizMode.finalGate,
          questions: _gateQuestions,
        ));
      });
    }
  }

  void _showGuardianReminder() {
    if (_showingQuiz || _returningToMap || _pauseDialogOpen) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const ValueKey('guardian-reminder'),
        backgroundColor: Colors.teal[700],
        content: const Text(
            'Kamu sudah punya Kunci Gerbang! Lanjutkan ke Pintu Gerbang di depan untuk membukanya.'),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showGateLockedMessage() {
    if (_showingQuiz || _returningToMap || _pauseDialogOpen) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const ValueKey('gate-locked-message'),
        backgroundColor: Colors.red[700],
        content: const Text(
            'Gerbang terkunci! Jawab ujian Ustadz terlebih dahulu untuk mendapatkan Kunci Gerbang.'),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _showGatePuzzleDialog() async {
    if (_gatePuzzleDialogOpen || _returningToMap || _pauseDialogOpen) return;
    final gateState = _game!.fsm.gateState;
    // Allow opening when state is hasKey OR already gatePuzzle (re-open if dismissed)
    if (gateState != GateState.hasKey && gateState != GateState.gatePuzzle) return;

    _gatePuzzleDialogOpen = true;
    try {
      final rukunList = BankSoal.urutanRukun(widget.pulauId);
      // Fallback: provide default 5 Rukun Islam if list is empty
      final effectiveRukunList = rukunList.isNotEmpty
          ? rukunList
          : const [
              'Syahadat',
              'Shalat',
              'Zakat',
              'Puasa',
              'Haji',
            ];

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => _GatePuzzleDialog(
          pulauId: widget.pulauId,
          rukunSteps: effectiveRukunList,
          onCompleted: (passed) {
            Navigator.pop(dialogContext);
            _game!.completeGatePuzzle(passed);
            if (passed) {
              _countdownTimer.cancel();
              // Show success popup
              unawaited(_showGatePuzzleSuccessDialog(effectiveRukunList));
              if (mounted) {
                _handleGateOpened();
              }
            } else {
              // Show failure popup
              unawaited(_showGatePuzzleFailedDialog(effectiveRukunList));
            }
          },
        ),
      );
    } finally {
      _gatePuzzleDialogOpen = false;
    }
  }

  Future<void> _showGatePuzzleSuccessDialog(List<String> rukunSteps) async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 400,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              backgroundColor: Colors.green[50],
              title: Column(
                children: [
                  const Icon(
                    Icons.lock_open_rounded,
                    color: Colors.green,
                    size: 64,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '🎉 Gerbang Terbuka!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.green[800],
                    ),
                  ),
                ],
              ),
              contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    'Selamat! Kamu berhasil menyusun urutan rukun dengan benar.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.green[900],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.green[200]!, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: rukunSteps.isNotEmpty
                          ? rukunSteps.asMap().entries.map((entry) {
                              final index = entry.key;
                              final step = entry.value;
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: Colors.green[100],
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.green[400]!, width: 2),
                                      ),
                                      child: Center(
                                        child: Text(
                                          '${index + 1}',
                                          style: TextStyle(
                                            color: Colors.green[800],
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        step,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.green[900],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: Colors.green[600],
                                      size: 22,
                                    ),
                                  ],
                                ),
                              );
                            }).toList()
                          : [
                              Text(
                                'Rukun Islam: Syahadat, Shalat, Zakat, Puasa, Haji',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.green[800],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.emoji_events_rounded, color: Colors.amber[700], size: 28),
                      const SizedBox(width: 8),
                      Text(
                        'Kunci Gerbang Terpakai!',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.amber[800],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                  label: const Text(
                    'Lanjutkan Petualangan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[700],
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showGatePuzzleFailedDialog(List<String> rukunSteps) async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 400,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              backgroundColor: Colors.red[50],
              title: Column(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    color: Colors.red,
                    size: 64,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '😢 Kesempatan Habis',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.red[800],
                    ),
                  ),
                ],
              ),
              contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    'Kamu telah menggunakan 3x kesempatan. Gerbang tetap terkunci.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.red[900],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.red[200]!, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.info_outline_rounded, color: Colors.amber[700], size: 24),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Urutan yang benar:',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.red[900],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...rukunSteps.isNotEmpty
                            ? rukunSteps.asMap().entries.map((entry) {
                                final index = entry.key;
                                final step = entry.value;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 3),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: Colors.red[100],
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.red[400]!, width: 2),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${index + 1}',
                                            style: TextStyle(
                                              color: Colors.red[800],
                                              fontWeight: FontWeight.w900,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          step,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.red[800],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList()
                            : [
                                Text(
                                  'Rukun Islam: Syahadat, Shalat, Zakat, Puasa, Haji',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.red[800],
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Kunci Gerbang masih ada di tanganmu! Coba lagi ya.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.amber[800],
                    ),
                  ),
                ],
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.restart_alt_rounded, color: Colors.white, size: 20),
                  label: const Text(
                    'Coba Lagi',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[700],
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleGateOpened() async {
    await _saveAdventureProgress(
      AdventureQuizResult(
        passed: true,
        skor: 100,
        nyawa: _nyawa,
        jumlahBenar: 9,
        totalQuestions: 9,
        stars: 3,
        completedAll: true,
        perfect: true,
      ),
    );
    if (!mounted) return;
    _game!.stopMoving();
    setState(() => _returningToMap = true);
    await _showCompletionAndContinue(
      AdventureQuizResult(
        passed: true,
        skor: 100,
        nyawa: _nyawa,
        jumlahBenar: 9,
        totalQuestions: 9,
        stars: 3,
        completedAll: true,
        perfect: true,
      ),
    );
  }

  void _handleTreasureChestTriggered(TreasureChestComponent chest) {
    if (_showingQuiz || _returningToMap) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_showQuiz(
          mode: AdventureQuizMode.treasureChest,
          questions: chest.questions,
          chest: chest,
        ));
      }
    });
  }

  Future<void> _showQuiz({
    required AdventureQuizMode mode,
    required List<Map<String, dynamic>> questions,
    TreasureChestComponent? chest,
  }) async {
    if (_showingQuiz || _returningToMap || _timerExpired) return;
    _showingQuiz = true;
    try {
      final nyawa = await _storage.getNyawa();
      if (!mounted) return;
      if (_timerExpired) {
        _game!.pauseEngine();
        return;
      }
      setState(() => _nyawa = nyawa);

      if (mode == AdventureQuizMode.finalGate && nyawa <= 0) {
        _quizDialogVisible = true;
        await _showNyawaHabisDialog();
        _quizDialogVisible = false;
        if (!mounted) return;
        _game!.cancelQuiz();
        if (_timerExpired) _game!.pauseEngine();
        return;
      }

      // Ensure we have questions - fallback if empty
      final effectiveQuestions = questions.isNotEmpty
          ? questions
          : BankSoal.getSoalPetualangan(widget.pulauId).take(9).toList();

      _game!.pauseEngine();
      _quizDialogVisible = true;
      final result = await showDialog<AdventureQuizResult>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AdventureQuizDialog(
          pulauId: widget.pulauId,
          namaPulau: widget.namaPulau,
          initialNyawa: nyawa,
          mode: mode,
          questions: effectiveQuestions,
          onNyawaChanged: (value) {
            if (mounted) setState(() => _nyawa = value);
          },
        ),
      );
      _quizDialogVisible = false;
      if (!mounted) return;
      if (_timerExpired) {
        if (chest != null) {
          _game!.cancelTreasureChest(chest);
        } else {
          _game!.cancelQuiz();
        }
        _game!.pauseEngine();
        return;
      }

      _game!.resumeEngine();

      if (chest != null) {
        if (result == null) {
          _game!.cancelTreasureChest(chest);
        } else {
          setState(() => _nyawa = result.nyawa);
          _game!.completeTreasureChest(chest);
        }
        return;
      }

      if (result == null) {
        // User closed dialog without completing - cancel quiz and reset FSM
        _game!.cancelQuiz();
        return;
      }

      setState(() => _nyawa = result.nyawa);
      _game!.completeQuiz(
        result.skor,
        jumlahBenar: result.jumlahBenar,
      );
      await _saveAdventureProgress(result);
      if (!mounted) return;
      if (!result.passed) {
        final message = result.completedAll
            ? 'Ujian tidak lulus (${result.jumlahBenar}/9 benar). Minimal 3 benar untuk mendapatkan Kunci Gerbang. Silakan coba ujian Ustadz lagi!'
            : _pesanNyawaHabis;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            key: const ValueKey('adventure-quiz-failed-notification'),
            backgroundColor: Colors.red[700],
            content: Text(message),
          ),
        );
        return;
      }

      // Quiz lulus - pemain mendapatkan Kunci Gerbang (gateState = hasKey)
      _game!.stopMoving();
      if (!mounted) return;
      if (result.perfect) await _showPerfectTrophyDialog();
      if (!mounted) return;
      await _showKeyObtainedDialog(result);
    } finally {
      _showingQuiz = false;
    }
  }

  Future<void> _showKeyObtainedDialog(AdventureQuizResult result) async {
    final starsText = result.stars == 3
        ? '3 Bintang + Piala Penghargaan!'
        : '${result.stars} Bintang';
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 400,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            child: AlertDialog(
              key: const ValueKey('adventure-key-obtained-dialog'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              backgroundColor: Colors.amber[50],
              title: const Text(
                '🔑 Kunci Gerbang Didapatkan!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.amber),
              ),
              contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  // Open treasure chest with key visual
                  _KeyObtainedChestVisual(
                    stars: result.stars,
                    isPerfect: result.perfect,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Skor: ${result.jumlahBenar}/9 benar',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.amber),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    starsText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.amber),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Selamat! Kamu lulus ujian Ustadz dan mendapatkan 🔑 Kunci Gerbang!\nSekarang melangkahlah ke Pintu Gerbang untuk membukanya.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, height: 1.4),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                ElevatedButton.icon(
                  key: const ValueKey('key-obtained-take-key'),
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.key_rounded, color: Colors.white, size: 20),
                  label: const Text(
                    '🗝️ Ambil Kunci',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber[700],
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 4,
                    shadowColor: Colors.amber[900],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPauseDialog() {
    if (_pauseDialogOpen) return;
    _pauseDialogOpen = true;
    _game!.pauseEngine();
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 400,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            child: AlertDialog(
              key: const ValueKey('adventure-pause-dialog'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: Colors.teal[50],
              title: const Text(
                '⏸️ Jeda Petualangan',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 6),
                  ElevatedButton.icon(
                    key: const ValueKey('pause-resume'),
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _pauseDialogOpen = false;
                      _game!.resumeEngine();
                    },
                    icon: const Icon(Icons.play_arrow_rounded, color: Colors.green, size: 20),
                    label: const Text(
                      '▶️ Lanjutkan',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[50],
                      foregroundColor: Colors.green[900],
                      minimumSize: const Size(double.infinity, 44),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    key: const ValueKey('pause-restart'),
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _pauseDialogOpen = false;
                      _game!.resumeEngine();
                      _restartIsland();
                    },
                    icon: const Icon(Icons.restart_alt_rounded, color: Colors.amber, size: 20),
                    label: const Text(
                      '🔄 Mulai dari Awal',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber[50],
                      foregroundColor: Colors.amber[900],
                      minimumSize: const Size(double.infinity, 44),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    key: const ValueKey('pause-exit'),
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _pauseDialogOpen = false;
                      _game!.resumeEngine();
                      _returnToMap();
                    },
                    icon: const Icon(Icons.home_rounded, color: Colors.red, size: 20),
                    label: const Text(
                      '🏠 Keluar',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[50],
                      foregroundColor: Colors.red[900],
                      minimumSize: const Size(double.infinity, 44),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      if (mounted) _pauseDialogOpen = false;
    });
  }

  Future<void> _showNyawaHabisDialog() async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 400,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                '❤️ Nyawa Habis',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              content: Text(
                _pesanNyawaHabis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Mengerti'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveAdventureProgress(AdventureQuizResult result) async {
    await unlockAdventureIslandProgress(
      storage: _storage,
      pulauId: widget.pulauId,
      skor: result.skor,
      jumlahBenar: result.jumlahBenar,
      bintang: result.stars,
      nyawa: result.nyawa,
    );
  }

  Future<void> _showPerfectTrophyDialog() async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 400,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            child: AlertDialog(
              key: const ValueKey('adventure-perfect-trophy-dialog'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              icon: const Icon(Icons.emoji_events_rounded,
                  color: Colors.amber, size: 48),
              title: Text(
                '🏆 Piala Penghargaan Pulau $_displayPulauId',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              content: Text(
                '🏆 LUAR BIASA! 9/9 Benar Sempurna! Piala Penghargaan Pulau $_displayPulauId Terbuka!',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 40),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  child: const Text('Lanjut', style: TextStyle(fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCompletionAndContinue(AdventureQuizResult result) async {
    final nextIslandId = ProgressionFSM.nextActiveIslandId(widget.pulauId);
    final hasNextIsland = nextIslandId != null;
    final nextDisplayIslandId = nextIslandId == null
        ? null
        : ProgressionFSM.displayIslandNumber(nextIslandId);
    final badgeName = BankSoal.badgeName(widget.pulauId).replaceAll('\n', ' ');
    final achievementMessage = result.perfect
        ? 'Piala Penghargaan $badgeName terbuka.'
        : '${result.stars} Bintang Pulau $_displayPulauId diperoleh.';
    final nextIslandMessage = hasNextIsland
        ? 'Gerbang terbuka! Masuk ke Pulau $nextDisplayIslandId...'
        : 'Gerbang terbuka! Seluruh pulau telah diselesaikan.';
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        key: const ValueKey('adventure-island-success-notification'),
        duration: _islandCompletionDelay,
        backgroundColor: Colors.green[800],
        content: Row(
          children: [
            const Icon(Icons.emoji_events_rounded,
                color: Colors.amber, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Berhasil! Pulau $_displayPulauId selesai!',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  Text('$achievementMessage $nextIslandMessage'),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    await Future<void>.delayed(_islandCompletionDelay);
    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    if (nextIslandId != null) {
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AdventureScreen(
            pulauId: nextIslandId,
            namaPulau: BankSoal.islandName(nextIslandId),
            obstaclesEnabled: widget.obstaclesEnabled,
          ),
        ),
      );
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (_game == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: Colors.amber),
        ),
      );
    }
    final padding = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(child: GameWidget(game: _game!)),
          Positioned(
            top: padding.top + 12,
            left: padding.left + 12,
            right: padding.right + 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Left: Back button
                _HudButton(
                  icon: Icons.arrow_back_rounded,
                  onPressed: _returningToMap ? () {} : () => Navigator.pop(context),
                ),
                // Center: Key indicator
                _KeyIndicator(
                  key: const ValueKey('adventure-key-indicator'),
                  gateState: _game!.fsm.gateState,
                  hasKey: _game!.fsm.hasKey,
                  onTalkToUstadz: _handleGuardianTouched,
                  onOpenGatePuzzle: _showGatePuzzleDialog,
                ),
                // Right: Coins, Lives, Pause button
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _HudStatCapsule(
                      key: const ValueKey('adventure-coins'),
                      emoji: '🪙',
                      value: _koin,
                      label: 'Koin',
                      accent: Colors.amber[800]!,
                    ),
                    const SizedBox(width: 8),
                    _HudStatCapsule(
                      key: const ValueKey('adventure-lives'),
                      emoji: '❤️',
                      value: _nyawa,
                      label: 'Nyawa',
                      accent: Colors.red[700]!,
                    ),
                    const SizedBox(width: 8),
                    _HudButton(
                      icon: Icons.pause_circle_filled_rounded,
                      onPressed: _returningToMap || _pauseDialogOpen
                          ? () {}
                          : () => _showPauseDialog(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            bottom: padding.bottom + 18,
            left: padding.left + 18,
            child: IgnorePointer(
              ignoring: _returningToMap,
              child: Row(
                children: [
                  _HoldControl(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onStart: () => _game!.setMoveLeft(true),
                    onStop: () => _game!.setMoveLeft(false),
                  ),
                  const SizedBox(width: 14),
                  _HoldControl(
                    icon: Icons.arrow_forward_ios_rounded,
                    onStart: () => _game!.setMoveRight(true),
                    onStop: () => _game!.setMoveRight(false),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: padding.bottom + 18,
            right: padding.right + 18,
            child: IgnorePointer(
              ignoring: _returningToMap,
              child: _JumpControl(onPressed: _game!.jump),
            ),
          ),
          // Start overlay - game-style wooden banner
          if (_showStartOverlay)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: false,
                child: Container(
                  color: Colors.black.withValues(alpha: 0.55),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.92,
                        maxHeight: MediaQuery.of(context).size.height * 0.85,
                      ),
                      child: AdventureStartBanner(
                        pulauId: widget.pulauId,
                        namaPulau: widget.namaPulau,
                        onStart: _startAdventure,
                        onBack: _returnToMapFromStart,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HudButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _HudButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 52,
          height: 52,
          child: Icon(icon, color: Colors.teal[800]),
        ),
      ),
    );
  }
}

class _AdventureTimerCapsule extends StatefulWidget {
  final int remainingSeconds;
  final bool isUrgent;

  const _AdventureTimerCapsule({
    super.key,
    required this.remainingSeconds,
    required this.isUrgent,
  });

  @override
  State<_AdventureTimerCapsule> createState() => _AdventureTimerCapsuleState();
}

class _AdventureTimerCapsuleState extends State<_AdventureTimerCapsule>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant _AdventureTimerCapsule oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    if (widget.isUrgent) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeSeconds = math.max(0, widget.remainingSeconds);
    final minutes = (safeSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (safeSeconds % 60).toString().padLeft(2, '0');
    final accent = widget.isUrgent ? Colors.red[700]! : Colors.teal[800]!;
    final background = widget.isUrgent ? Colors.red[50]! : Colors.teal[50]!;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) => Opacity(
        opacity: widget.isUrgent ? 1 - _pulseController.value * 0.45 : 1,
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: accent.withValues(alpha: 0.48),
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              offset: Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Semantics(
          label: 'Waktu tersisa: $minutes:$seconds',
          excludeSemantics: true,
          child: Text(
            '⏱️ $minutes:$seconds',
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _KeyIndicator extends StatelessWidget {
  final GateState gateState;
  final bool hasKey;
  final VoidCallback? onTalkToUstadz;
  final VoidCallback? onOpenGatePuzzle;

  const _KeyIndicator({
    super.key,
    required this.gateState,
    required this.hasKey,
    this.onTalkToUstadz,
    this.onOpenGatePuzzle,
  });

  @override
  Widget build(BuildContext context) {
    String text;
    Color bgColor;
    Color textColor;
    IconData icon;
    bool isClickable = false;
    VoidCallback? clickCallback;

    switch (gateState) {
      case GateState.locked:
        text = '🔑 Belum Ada Kunci';
        bgColor = Colors.grey[100]!;
        textColor = Colors.grey[700]!;
        icon = Icons.lock_outline;
        isClickable = true; // Whole indicator clickable to start quiz
        clickCallback = onTalkToUstadz;
        break;
      case GateState.ustadzQuiz:
        text = '📝 Ujian Ustadz...';
        bgColor = Colors.blue[50]!;
        textColor = Colors.blue[700]!;
        icon = Icons.quiz_outlined;
        isClickable = true; // Clickable to re-open quiz if dismissed
        clickCallback = onTalkToUstadz;
        break;
      case GateState.hasKey:
        text = '🔑 Kunci Siap — Sentuh Gerbang!';
        bgColor = Colors.amber[50]!;
        textColor = Colors.amber[800]!;
        icon = Icons.key_rounded;
        isClickable = true; // Whole indicator clickable
        clickCallback = onOpenGatePuzzle;
        break;
      case GateState.gatePuzzle:
        text = '🔐 Susun Urutan Rukun';
        bgColor = Colors.purple[50]!;
        textColor = Colors.purple[700]!;
        icon = Icons.lock_open_rounded;
        isClickable = true; // Clickable to re-open puzzle if dismissed
        clickCallback = onOpenGatePuzzle;
        break;
      case GateState.unlocked:
        text = '🔓 Gerbang Terbuka';
        bgColor = Colors.green[50]!;
        textColor = Colors.green[700]!;
        icon = Icons.check_circle_rounded;
        break;
    }

    Widget indicator = Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: textColor.withValues(alpha: 0.42), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );

    // Make the whole indicator clickable when in locked, ustadzQuiz, hasKey, or gatePuzzle state
    if (isClickable && clickCallback != null) {
      return InkWell(
        onTap: clickCallback,
        borderRadius: BorderRadius.circular(999),
        child: indicator,
      );
    }

    return indicator;
  }
}

class _HudStatCapsule extends StatelessWidget {
  final String emoji;
  final int value;
  final String label;
  final Color accent;

  const _HudStatCapsule({
    super.key,
    required this.emoji,
    required this.value,
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.42), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: Text(
          '$emoji $value',
          style: TextStyle(
            color: accent,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
    );
  }
}

class _KeyObtainedChestVisual extends StatefulWidget {
  final int stars;
  final bool isPerfect;

  const _KeyObtainedChestVisual({
    super.key,
    required this.stars,
    required this.isPerfect,
  });

  @override
  State<_KeyObtainedChestVisual> createState() => _KeyObtainedChestVisualState();
}

class _KeyObtainedChestVisualState extends State<_KeyObtainedChestVisual>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final glow = _controller.value;
        return SizedBox(
          height: 160,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // Glow effect behind chest
              Positioned(
                bottom: 20,
                child: Container(
                  width: 120 + glow * 20,
                  height: 120 + glow * 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.amber.withValues(alpha: 0.3 + glow * 0.2),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Chest body
              CustomPaint(
                size: const Size(140, 120),
                painter: _OpenChestPainter(
                  glow: glow,
                  isPerfect: widget.isPerfect,
                ),
              ),
              // Key floating above chest
              Positioned(
                bottom: 110,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final floatOffset = math.sin(_controller.value * math.pi * 2) * 6;
                    return Transform.translate(
                      offset: Offset(0, floatOffset),
                      child: CustomPaint(
                        size: const Size(48, 48),
                        painter: _GoldKeyPainter(
                          glow: glow,
                          rotation: math.sin(_controller.value * math.pi * 4) * 0.15,
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Stars above
              if (widget.stars > 0)
                Positioned(
                  top: 0,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(3, (index) {
                      final isFilled = index < widget.stars;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Icon(
                          isFilled ? Icons.star_rounded : Icons.star_border_rounded,
                          color: isFilled ? Colors.amber[700] : Colors.grey[400],
                          size: 24,
                        ),
                      );
                    }),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _OpenChestPainter extends CustomPainter {
  final double glow;
  final bool isPerfect;

  _OpenChestPainter({required this.glow, required this.isPerfect});

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    // Chest base (bottom part)
    final chestRect = Rect.fromLTWH(
      width * 0.1,
      height * 0.3,
      width * 0.8,
      height * 0.65,
    );

    // Shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        chestRect.shift(const Offset(0, 4)),
        Radius.circular(height * 0.05),
      ),
      Paint()..color = const Color(0x66000000),
    );

    // Chest body gradient
    final chestGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isPerfect
          ? [
              const Color(0xFFFFF3B0),
              const Color(0xFFFFD700),
              const Color(0xFFFFA500),
            ]
          : [
              const Color(0xFFF5D76E),
              const Color(0xFFD4A843),
              const Color(0xFFB8860B),
            ],
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(chestRect, Radius.circular(height * 0.05)),
      Paint()..shader = chestGradient.createShader(chestRect),
    );

    // Chest border
    canvas.drawRRect(
      RRect.fromRectAndRadius(chestRect, Radius.circular(height * 0.05)),
      Paint()
        ..color = const Color(0xFFB8860B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Metal bands
    final bandPaint = Paint()
      ..color = isPerfect ? const Color(0xFFFFD700) : const Color(0xFFC0C0C0)
      ..strokeWidth = 3;

    for (var i = 0; i < 3; i++) {
      final x = chestRect.left + chestRect.width * (i + 1) / 4;
      canvas.drawLine(
        Offset(x, chestRect.top + height * 0.1),
        Offset(x, chestRect.bottom - height * 0.05),
        bandPaint,
      );
    }

    // Horizontal band
    canvas.drawLine(
      Offset(chestRect.left + width * 0.05, chestRect.top + height * 0.15),
      Offset(chestRect.right - width * 0.05, chestRect.top + height * 0.15),
      bandPaint,
    );

    // Open lid
    final lidRect = Rect.fromLTWH(
      chestRect.left + width * 0.03,
      chestRect.top - height * 0.2,
      chestRect.width * 0.94,
      height * 0.25,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(lidRect, Radius.circular(height * 0.04)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFFFF3B0),
            const Color(0xFFFFD700),
          ],
        ).createShader(lidRect),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(lidRect, Radius.circular(height * 0.04)),
      Paint()
        ..color = const Color(0xFFB8860B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Glowing particles inside chest
    for (var i = 0; i < 6; i++) {
      final angle = (glow * math.pi * 2) + i * math.pi / 3;
      final r = width * (0.15 + glow * 0.1);
      final x = chestRect.center.dx + math.cos(angle) * r;
      final y = chestRect.center.dy + math.sin(angle) * r * 0.6;
      _drawSparkle(canvas, Offset(x, y), width * (0.03 + glow * 0.015), glow * math.pi * 4);
    }

    // Perfect badge glow
    if (isPerfect) {
      final badgeGlow = 0.5 + glow * 0.5;
      canvas.drawCircle(
        Offset(chestRect.center.dx, chestRect.top - height * 0.05),
        width * (0.25 + glow * 0.05),
        Paint()..color = const Color(0xFFFFD700).withValues(alpha: 0.3 * badgeGlow),
      );
    }
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, double rotation) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final r = i.isEven ? radius : radius * 0.25;
      final point = Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFFFFF));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _GoldKeyPainter extends CustomPainter {
  final double glow;
  final double rotation;

  _GoldKeyPainter({required this.glow, required this.rotation});

  @override
  void paint(Canvas canvas, Size size) {
    final keySize = size.width * 0.8;
    final center = Offset(size.width / 2, size.height / 2);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    // Glow
    canvas.drawCircle(
      Offset.zero,
      keySize * (0.6 + glow * 0.2),
      Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.4 + glow * 0.3),
    );

    // Key body gradient
    final keyPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFFFFF),
          const Color(0xFFFFF3B0),
          const Color(0xFFFFD700),
          const Color(0xFFFFA500),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: keySize));

    // Key bow (top circle)
    canvas.drawCircle(
      Offset(0, -keySize * 0.18),
      keySize * 0.18,
      keyPaint,
    );
    canvas.drawCircle(
      Offset(0, -keySize * 0.18),
      keySize * 0.18,
      Paint()
        ..color = const Color(0xFFB8860B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    // Key hole in bow
    canvas.drawCircle(
      Offset(0, -keySize * 0.18),
      keySize * 0.06,
      Paint()..color = const Color(0xFF8B5A2B),
    );

    // Key shaft
    final shaftRect = Rect.fromLTWH(
      -keySize * 0.05,
      -keySize * 0.05,
      keySize * 0.1,
      keySize * 0.75,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(shaftRect, Radius.circular(keySize * 0.02)),
      keyPaint,
    );

    // Key teeth
    final tooth1 = Rect.fromLTWH(
      keySize * 0.05,
      keySize * 0.45,
      keySize * 0.18,
      keySize * 0.08,
    );
    final tooth2 = Rect.fromLTWH(
      keySize * 0.05,
      keySize * 0.58,
      keySize * 0.12,
      keySize * 0.08,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(tooth1, Radius.circular(keySize * 0.015)),
      keyPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(tooth2, Radius.circular(keySize * 0.015)),
      keyPaint,
    );

    // Sparkle on key
    final sparkleGlow = 0.5 + glow * 0.5;
    _drawSparkle(
      canvas,
      Offset(keySize * 0.08, -keySize * 0.12),
      keySize * 0.05,
      sparkleGlow * math.pi * 2,
    );

    canvas.restore();
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, double rotation) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final r = i.isEven ? radius : radius * 0.25;
      final point = Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFFFFF));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}


class _JumpControl extends StatelessWidget {
  final VoidCallback onPressed;

  const _JumpControl({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const ValueKey('adventure-jump'),
      color: Colors.amber[400],
      elevation: 9,
      shadowColor: Colors.amber[900],
      shape: CircleBorder(
        side: BorderSide(color: Colors.green[800]!, width: 3),
      ),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => onPressed(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 92,
            height: 92,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.keyboard_arrow_up_rounded,
                  color: Colors.green[900],
                  size: 40,
                ),
                Text(
                  'Lompat',
                  style: TextStyle(
                    color: Colors.green[900],
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HoldControl extends StatelessWidget {
  final IconData icon;
  final VoidCallback onStart;
  final VoidCallback onStop;

  const _HoldControl({
    required this.icon,
    required this.onStart,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => onStart(),
      onPointerUp: (_) => onStop(),
      onPointerCancel: (_) => onStop(),
      child: Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.teal[700]!, width: 3),
        ),
        child: Icon(icon, color: Colors.teal[800], size: 34),
      ),
    );
  }
}

enum AdventureQuizMode { treasureChest, finalGate }

class AdventureQuizResult {
  final bool passed;
  final int skor;
  final int nyawa;
  final int jumlahBenar;
  final int totalQuestions;
  final int stars;
  final bool completedAll;
  final bool perfect;

  const AdventureQuizResult({
    required this.passed,
    required this.skor,
    required this.nyawa,
    this.jumlahBenar = 0,
    this.totalQuestions = 9,
    this.stars = 0,
    this.completedAll = true,
    this.perfect = false,
  });
}

class AdventureQuizDialog extends StatefulWidget {
  final int pulauId;
  final String namaPulau;
  final int initialNyawa;
  final AdventureQuizMode mode;
  final List<Map<String, dynamic>>? questions;
  final ValueChanged<int>? onNyawaChanged;

  const AdventureQuizDialog({
    super.key,
    required this.pulauId,
    required this.namaPulau,
    required this.initialNyawa,
    this.mode = AdventureQuizMode.finalGate,
    this.questions,
    this.onNyawaChanged,
  });

  @override
  State<AdventureQuizDialog> createState() => _AdventureQuizDialogState();
}

class _AdventureQuizDialogState extends State<AdventureQuizDialog> {
  final StorageService _storage = StorageService();
  List<Map<String, dynamic>> _questions = [];
  int _index = 0;
  int _benar = 0;
  int _nyawa = StorageService.defaultNyawa;
  int? _selectedIndex;
  bool _answered = false;
  bool _finished = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nyawa = widget.initialNyawa;
    _loadQuestions();
  }

  void _loadQuestions() {
    try {
      final source = widget.questions ??
          BankSoal.getSoalPetualangan(widget.pulauId).skip(11).take(9).toList();
      _questions = FisherYatesShuffler.acakDaftarSoal(source);
      final validCount = widget.mode == AdventureQuizMode.treasureChest
          ? _questions.isNotEmpty && _questions.length <= 3
          : _questions.length == 9;
      _error = validCount ? null : 'Soal untuk ujian ini belum tersedia.';
    } catch (_) {
      _questions = [];
      _error = 'Soal tidak dapat dimuat. Silakan coba lagi.';
    }
    _index = 0;
    _benar = 0;
    _selectedIndex = null;
    _answered = false;
    _finished = false;
    if (mounted) setState(() {});
  }

  Future<void> _answer(int index) async {
    if (_answered || _finished || _questions.isEmpty) return;
    final question = _questions[_index];
    final qId = question['id']?.toString() ?? '';
    final isCorrect = index == question['jawabanBenar'] as int;
    setState(() {
      _answered = true;
      _selectedIndex = index;
      if (isCorrect) _benar++;
    });

    // Track wrong / mastered questions for adaptive session
    if (isCorrect && qId.isNotEmpty) {
      await _storage.removeMasteredQuestion(widget.pulauId, qId);
    } else if (!isCorrect && qId.isNotEmpty) {
      await _storage.recordWrongQuestion(widget.pulauId, qId);
    }

    final int nyawa;
    if (widget.mode == AdventureQuizMode.treasureChest) {
      nyawa = isCorrect ? await _storage.tambahNyawa(1) : _nyawa;
    } else {
      nyawa = isCorrect
          ? await _storage.tambahNyawa(1)
          : await _storage.kurangiNyawa(1);
    }
    if (!mounted) return;
    setState(() => _nyawa = nyawa);
    widget.onNyawaChanged?.call(nyawa);
    if (widget.mode == AdventureQuizMode.finalGate && _nyawa <= 0) {
      _finish();
    }
  }

  void _next() {
    if (_index < _questions.length - 1) {
      setState(() {
        _index++;
        _selectedIndex = null;
        _answered = false;
      });
    } else {
      _finish();
    }
  }

  void _finish() {
    final result = _makeResult(_passed);
    setState(() => _finished = true);
    if (widget.mode == AdventureQuizMode.treasureChest) {
      Navigator.pop(context, result);
    }
  }

  void _retry() {
    if (_nyawa <= 0) {
      _exitResult();
    } else {
      _loadQuestions();
    }
  }

  void _exitResult() => Navigator.pop(context, _makeResult(_passed));

  AdventureQuizResult _makeResult(bool passed) {
    return AdventureQuizResult(
      passed: passed,
      skor: _score,
      nyawa: _nyawa,
      jumlahBenar: _benar,
      totalQuestions:
          widget.mode == AdventureQuizMode.finalGate ? 9 : _questions.length,
      stars: _stars,
      completedAll: _completedAll,
      perfect: _perfect,
    );
  }

  bool get _completedAll =>
      _questions.isNotEmpty && _index == _questions.length - 1;

  bool get _passed =>
      _completedAll &&
      _nyawa > 0 &&
      (widget.mode == AdventureQuizMode.treasureChest ||
          _benar >= AdventureFSM.finalExamPassScore);

  bool get _perfect =>
      widget.mode == AdventureQuizMode.finalGate &&
      _completedAll &&
      _benar == 9 &&
      _nyawa > 0;

  int get _stars {
    if (widget.mode != AdventureQuizMode.finalGate || !_completedAll) return 0;
    if (_benar >= 9) return 3;
    if (_benar >= 6) return 2;
    if (_benar >= 3) return 1;
    return 0;
  }

  int get _score =>
      _questions.isEmpty ? 0 : (_benar / _questions.length * 100).round();

  @override
  Widget build(BuildContext context) {
    final question = _questions.isEmpty ? null : _questions[_index];
    final options = question == null
        ? <String>[]
        : (question['opsi'] as List).cast<String>();
    final correctIndex = question?['jawabanBenar'] as int?;
    final isCorrect =
        _answered && _selectedIndex != null && _selectedIndex == correctIndex;

    // Compact dialog - smaller max height to avoid scrolling
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.75;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: maxDialogHeight,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: _error != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Kembali'),
                    ),
                  ],
                )
              : _finished
                  ? _buildResult()
                  : _buildQuestion(options, correctIndex, isCorrect),
        ),
      ),
    );
  }

  Widget _buildQuestion(
    List<String> options,
    int? correctIndex,
    bool isCorrect,
  ) {
    final isTreasureChest = widget.mode == AdventureQuizMode.treasureChest;
    final feedback = isCorrect
        ? (isTreasureChest
            ? '✨ Benar! Harta Karun +2 ❤️ Nyawa'
            : '✨ MasyaAllah, Benar! +1 ❤️ Nyawa')
        : (isTreasureChest
            ? '💡 Belum tepat! Tenang, nyawamu aman di peti harta karun'
            : '❌ Kurang Tepat! -1 ❤️ Nyawa');
    final feedbackColor = isCorrect
        ? Colors.green[800]!
        : (isTreasureChest ? Colors.amber[900]! : Colors.red[800]!);
    final feedbackBackground = isCorrect
        ? Colors.green[50]
        : (isTreasureChest ? Colors.amber[50] : Colors.red[50]);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                isTreasureChest
                    ? 'Peti Harta Karun'
                    : 'Ujian Akhir ${widget.namaPulau}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Colors.teal,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.favorite_rounded,
                      color: Colors.red, size: 18),
                  const SizedBox(width: 4),
                  Text('$_nyawa',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text('Soal ${_index + 1}/${_questions.length}', style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 8),
        Text(
          _questions[_index]['pertanyaan'] as String,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: options.asMap().entries.map((entry) {
                final index = entry.key;
                final option = entry.value;
                Color? background;
                if (_answered) {
                  if (index == correctIndex) {
                    background = Colors.green[100];
                  } else if (index == _selectedIndex) {
                    background = Colors.red[100];
                  }
                }
                return SizedBox(
                  width: width,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _answered ? null : () => _answer(index),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: background ?? Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 1,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey[300]!),
                      ),
                    ),
                    child: Text(
                      option,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        if (_answered) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: feedbackBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              feedback,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: feedbackColor,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: _next,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 44),
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
            child: Text(
              _index == _questions.length - 1 ? 'Lihat Hasil' : 'Lanjut',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ],
    );
  }

Widget _buildResult() {
    final passed = _passed;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          passed
              ? Icons.emoji_events_rounded
              : Icons.sentiment_dissatisfied_rounded,
          size: 60,
          color: passed ? Colors.amber[700] : Colors.red[400],
        ),
        const SizedBox(height: 10),
        Text(
          passed ? 'LULUS!' : 'BELUM LULUS',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: passed ? Colors.green[800] : Colors.red[800],
          ),
        ),
        const SizedBox(height: 8),
        Text('Skor: $_score', style: const TextStyle(fontSize: 14)),
        Text('Benar: $_benar/9', style: const TextStyle(fontSize: 14)),
        Text('Nyawa: $_nyawa', style: const TextStyle(fontSize: 14)),
        if (_completedAll) ...[
          const SizedBox(height: 6),
          Text('Bintang Pulau: $_stars/3', style: const TextStyle(fontSize: 14)),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(
              3,
              (index) => Icon(
                Icons.star_rounded,
                color: index < _stars ? Colors.amber[700] : Colors.grey[300],
                size: 28,
              ),
            ),
          ),
        ],
        if (_perfect) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.amber[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '🏆 LUAR BIASA! 9/9 Benar Sempurna! Piala Penghargaan Pulau ${ProgressionFSM.displayIslandNumber(widget.pulauId)} Terbuka!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.amber[900]!,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
        ] else if (!passed && _completedAll && _nyawa > 0) ...[
          const SizedBox(height: 10),
          Text(
            'Kamu menjawab $_benar/9 benar. Minimal 3 benar untuk mendapatkan Kunci Gerbang!',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13),
          ),
        ],
        if (_nyawa <= 0) ...[
          const SizedBox(height: 8),
          const Text(
            _AdventureScreenState._pesanNyawaHabis,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13),
          ),
        ],
        const SizedBox(height: 14),
        if (!passed && _nyawa > 0)
          ElevatedButton(
            onPressed: _retry,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 44),
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
            child: const Text('Coba Lagi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: _exitResult,
          child: Text(
            passed ? 'Buka Gerbang' : 'Keluar dari Ujian',
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class _GatePuzzleDialog extends StatefulWidget {
  final int pulauId;
  final List<String> rukunSteps;
  final ValueChanged<bool> onCompleted;

  const _GatePuzzleDialog({
    required this.pulauId,
    required this.rukunSteps,
    required this.onCompleted,
  });

  @override
  State<_GatePuzzleDialog> createState() => _GatePuzzleDialogState();
}

class _GatePuzzleDialogState extends State<_GatePuzzleDialog> {
  late List<String> _shuffledSteps;
  // Slots at the top - filled in order as player selects correct steps
  late List<String?> _orderedSlots;
  // Track which shuffled steps have been used (moved to slots)
  late List<bool> _shuffledStepUsed;
  int _attemptsLeft = 3;
  bool _puzzleSolved = false;
  bool _puzzleFailed = false;
  String? _feedbackMessage;

  @override
  void initState() {
    super.initState();
    _shuffledSteps = List<String>.from(widget.rukunSteps)..shuffle();
    _orderedSlots = List<String?>.filled(widget.rukunSteps.length, null);
    _shuffledStepUsed = List<bool>.filled(widget.rukunSteps.length, false);
  }

  void _handleStepTap(int index) {
    if (_puzzleSolved || _puzzleFailed || _shuffledStepUsed[index]) return;
    final step = _shuffledSteps[index];
    final expectedStep = widget.rukunSteps[_orderedSlots.indexWhere((s) => s == null)];

    if (step == expectedStep) {
      setState(() {
        _shuffledStepUsed[index] = true;
        final slotIndex = _orderedSlots.indexWhere((s) => s == null);
        _orderedSlots[slotIndex] = step;
        _feedbackMessage = null;
      });
      // Check if all slots filled
      if (!_orderedSlots.contains(null)) {
        setState(() => _puzzleSolved = true);
        Future.delayed(const Duration(milliseconds: 600), () {
          widget.onCompleted(true);
        });
      }
    } else {
      setState(() {
        _attemptsLeft--;
        _feedbackMessage = 'Belum tertib! Coba perhatikan urutannya lagi.';
        // Reset all slots and re-shuffle
        _orderedSlots = List<String?>.filled(widget.rukunSteps.length, null);
        _shuffledStepUsed = List<bool>.filled(widget.rukunSteps.length, false);
        _shuffledSteps.shuffle();
      });
      if (_attemptsLeft <= 0) {
        setState(() => _puzzleFailed = true);
        Future.delayed(const Duration(milliseconds: 1000), () {
          widget.onCompleted(false);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: maxDialogHeight,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.teal[50],
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  color: Colors.teal,
                  size: 40,
                ),
                const SizedBox(height: 10),
                Text(
                  'Susun Urutan Rukun',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Colors.teal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pulau ${ProgressionFSM.displayIslandNumber(widget.pulauId)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.teal[900],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Sentuh langkah di bawah lalu susun ke slot di atas dengan benar!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.teal[700],
                  ),
                ),
                const SizedBox(height: 10),
                // Attempts indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _attemptsLeft,
                    (index) => const Icon(
                      Icons.favorite_rounded,
                      color: Colors.red,
                      size: 18,
                    ),
                  ),
                ),
                if (_feedbackMessage != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.amber[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber[200]!),
                    ),
                    child: Text(
                      _feedbackMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.amber[900],
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                // Ordered slots at the top (visual result) - use Wrap for responsiveness
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: List.generate(widget.rukunSteps.length, (slotIndex) {
                    final step = _orderedSlots[slotIndex];
                    final isFilled = step != null;
                    return Container(
                      width: 100,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isFilled ? Colors.green[100] : Colors.grey[100],
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isFilled ? Colors.green[600]! : Colors.teal[300]!,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          isFilled
                              ? '${slotIndex + 1}. $step'
                              : '${slotIndex + 1}.',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isFilled ? Colors.green[900] : Colors.grey[500],
                            fontWeight: FontWeight.w800,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                // Available shuffled steps at the bottom
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: List.generate(_shuffledSteps.length, (index) {
                    final isUsed = _shuffledStepUsed[index];
                    return GestureDetector(
                      onTap: isUsed ? null : () => _handleStepTap(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isUsed
                              ? Colors.grey[100]
                              : Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isUsed
                                ? Colors.grey[300]!
                                : Colors.teal[300]!,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          _shuffledSteps[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isUsed
                                ? Colors.grey[500]
                                : Colors.teal[900],
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8), // bottom padding
              ],
            ),
          ),
        ),
      ),
    );
  }
}
