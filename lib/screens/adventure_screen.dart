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
import '../widgets/adventure_pause_overlay.dart';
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

/// Bintang evaluasi 6 Pos (18 soal): kelipatan 3 benar per bintang.
/// 0-5 benar = 0 bintang, 6-11 = 1, 12-17 = 2, 18 = 3 (piala sempurna).
int posStarsForTotalBenar(int totalBenar) {
  if (totalBenar >= 18) return 3;
  if (totalBenar >= 12) return 2;
  if (totalBenar >= 6) return 1;
  return 0;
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
  final bool autoStart;

  const AdventureScreen({
    super.key,
    required this.pulauId,
    required this.namaPulau,
    this.timeLimit = const Duration(seconds: 180),
    this.obstaclesEnabled = false,
    this.autoStart = false,
  });

  @override
  State<AdventureScreen> createState() => _AdventureScreenState();
}

class _AdventureScreenState extends State<AdventureScreen> {
  static const _pesanNyawaHabis =
      'Nyawamu habis (0 ❤️)! Yuk baca materi di Menu Belajar atau selesaikan Simulasi Praktik untuk menambah nyawa.';

  final StorageService _storage = StorageService();
  late final List<List<Map<String, dynamic>>> _posQuestionGroups;
  final List<int> _posCorrectCounts = List.filled(6, 0);
  final List<bool> _posCompleted = List.filled(6, false);
  QalbuKidsAdventureGame? _game;
  late final Future<void> _walletReady;
  Future<void> _coinSaveQueue = Future<void>.value();
  int _koin = StorageService.defaultKoin;
  int _nyawa = StorageService.defaultNyawa;
  int _energy = 5;
  int _tabunganEnergi = 0;
  String _avatar = 'zaid';
  int _pendingCoinSaves = 0;
  // Hasil evaluasi 6 Pos (18 soal) untuk alur bintang vs kunci gerbang.
  int _posStars = 0;
  int _posTotalBenar = 0;
  int _posSkor = 0;
  bool _showingQuiz = false;
  bool _quizDialogVisible = false;
  bool _returningToMap = false;
  bool _timerExpired = false;
  bool _timeoutDialogOpen = false;
  bool _energyDialogOpen = false;
  bool _pauseDialogOpen = false;
  bool _isPaused = false;
  bool _isGameStarted = false;
  bool _gatePuzzleDialogOpen = false;
  bool _showStartOverlay = true;
  late int _remainingSeconds;
  late Timer _timer;
  bool _isGameOver = false;

  int get _displayPulauId => ProgressionFSM.displayIslandNumber(widget.pulauId);

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) {
      _showStartOverlay = false;
      _isGameStarted = true;
      _isPaused = false;
    }
    unawaited(SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]));
    _loadAdventureSession();
    _remainingSeconds = math.max(1, widget.timeLimit.inSeconds);
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (!_isGameStarted || _isPaused || _isGameOver || !mounted) return;
        _handleCountdownTick();
      },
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
    final pool = <Map<String, dynamic>>[];
    final seenQuestions = <String>{};
    void addQuestions(List<dynamic> questions) {
      for (final question in questions) {
        final map = Map<String, dynamic>.from(question as Map);
        final key = map['pertanyaan'] as String? ?? '';
        if (key.isNotEmpty && seenQuestions.add(key)) {
          pool.add(map);
        }
      }
    }

    addQuestions((session['soalPerjalanan'] as List?) ?? const []);
    addQuestions((session['soalUjianUstadz'] as List?) ?? const []);
    if (pool.length < 18) {
      addQuestions(BankSoal.bank);
    }
    final eighteen = pool.take(18).toList();
    _posQuestionGroups = [
      for (var i = 0; i < 6; i++) eighteen.skip(i * 3).take(3).toList(),
    ];
    _avatar = await _storage.getAvatar();
    if (!mounted) return;
    setState(() {
      _game = QalbuKidsAdventureGame(
        pulauId: widget.pulauId,
        selectedAvatar: _avatar,
        onGateTriggered: _handleGateTriggered,
        onGateLocked: _showGateLockedMessage,
        onGateOpened: _handleGateOpened,
        onTreasureChestTriggered: _handleTreasureChestTriggered,
        onObstacleHit: _handleObstacleHit,
        onEnergyCollected: _handleEnergyCollected,
        onPosTouched: _handlePosTriggered,
        onCoinCollected: _handleCoinCollected,
        obstaclesEnabled: widget.obstaclesEnabled,
      );
    });
    _game?.energy = _energy;
    if (!_isGameStarted) {
      _game?.pauseEngine();
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _game?.stopMoving();
    super.dispose();
  }

  Future<void> _loadWallet() async {
    final koin = await _storage.getKoin();
    final nyawa = await _storage.getNyawa();
    final tabungan = await _storage.getTabunganEnergi();
    if (!mounted) return;
    setState(() {
      _koin = koin + _pendingCoinSaves;
      _nyawa = nyawa;
      _tabunganEnergi = tabungan;
    });
  }

void _handleCoinCollected() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _koin++);
    });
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _returningToMap) return;
      setState(() => _energy = (_energy - 1).clamp(0, 5));
      _game?.energy = _energy;
      if (_energy <= 0 && !_energyDialogOpen) {
        _game?.pauseEngine();
        _isPaused = true;
        unawaited(_showEnergyEmptyDialog());
      }
    });
  }

  void _handleEnergyCollected() {
    if (!mounted || _returningToMap) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _energy = (_energy + 1).clamp(0, 5));
      _game?.energy = _energy;
    });
  }

  Future<void> _showEnergyEmptyDialog() async {
    if (_energyDialogOpen || !mounted) return;
    _energyDialogOpen = true;
    _game?.pauseEngine();
    _isPaused = true;
    final tabungan = await _storage.getTabunganEnergi();
    if (!mounted) {
      _energyDialogOpen = false;
      return;
    }
    if (tabungan > 0) {
      await _showEnergyCadanganDialog(tabungan);
    } else {
      await _showEnergyDaruratDialog();
    }
    _energyDialogOpen = false;
  }

  Future<void> _showEnergyCadanganDialog(int tabungan) async {
    final ambil = tabungan >= 5 ? 5 : tabungan;
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: 360, maxHeight: maxDialogHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Container(
              key: const ValueKey('adventure-energy-cadangan-dialog'),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E7),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF5D3A1A),
                  width: 3,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66000000),
                    offset: Offset(0, 5),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: Color(0x33000000),
                    offset: Offset(0, 8),
                    blurRadius: 14,
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        '⚡',
                        style: TextStyle(fontSize: 34),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'ENERGI HABIS!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF5D3A1A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tabungan Energi: $tabungan ⚡',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF5D3A1A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    key: const ValueKey('energy-cadangan-use'),
                    onPressed: () async {
                      Navigator.of(dialogContext).pop();
                      final ambilNow = ambil;
                      final newTabungan = (tabungan - ambilNow).clamp(0, 100000);
                      await _storage.setTabunganEnergi(newTabungan);
                      if (!mounted) return;
                      setState(() {
                        _energy = (_energy + ambilNow).clamp(0, 5);
                        _tabunganEnergi = newTabungan;
                      });
                      _game?.energy = _energy;
                      _energyDialogOpen = false;
                      _isPaused = false;
                      _game?.resumeEngine();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shadowColor: const Color(0xFF2E7D32),
                      minimumSize: const Size(double.infinity, 44),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(
                            color: Color(0xFF2E7D32), width: 2.5),
                      ),
                    ),
                    child: Text(
                      'GUNAKAN CADANGAN (+$ambil ⚡)',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    key: const ValueKey('energy-cadangan-exit'),
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      _energyDialogOpen = false;
                      _returnToMap();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shadowColor: const Color(0xFFC23B2A),
                      minimumSize: const Size(double.infinity, 44),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(
                            color: Color(0xFFC23B2A), width: 2.5),
                      ),
                    ),
                    child: const Text(
                      'KELUAR',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showEnergyDaruratDialog() async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: 360, maxHeight: maxDialogHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Container(
              key: const ValueKey('adventure-energy-empty-dialog'),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E7),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF5D3A1A),
                  width: 3,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66000000),
                    offset: Offset(0, 5),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: Color(0x33000000),
                    offset: Offset(0, 8),
                    blurRadius: 14,
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        '⚡',
                        style: TextStyle(fontSize: 34),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'ENERGI HABIS!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF5D3A1A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color(0xFF5D3A1A), width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🪙 ', style: TextStyle(fontSize: 12)),
                        Text(
                          '$_koin',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(width: 14),
                        const Text('❤️ ', style: TextStyle(fontSize: 12)),
                        Text(
                          '$_nyawa',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Isi Ulang Energi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF5D3A1A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: _energiDaruratButton(
                          label: '+1 ⚡ (60 🪙)',
                          enabled: _koin >= 60,
                          color: const Color(0xFF2196F3),
                          onPressed: () => _energiDaruratExchange(
                            dialogContext: dialogContext,
                            koin: 60,
                            nyawa: 0,
                            energi: 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _energiDaruratButton(
                          label: '+1 ⚡ (4 ❤️)',
                          enabled: _nyawa >= 5,
                          color: const Color(0xFF009688),
                          onPressed: () => _energiDaruratExchange(
                            dialogContext: dialogContext,
                            koin: 0,
                            nyawa: 4,
                            energi: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _energiDaruratButton(
                          label: '+3 ⚡ (180 🪙)',
                          enabled: _koin >= 180,
                          color: const Color(0xFF2196F3),
                          onPressed: () => _energiDaruratExchange(
                            dialogContext: dialogContext,
                            koin: 180,
                            nyawa: 0,
                            energi: 3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _energiDaruratButton(
                          label: '+3 ⚡ (10 ❤️)',
                          enabled: _nyawa >= 11,
                          color: const Color(0xFF009688),
                          onPressed: () => _energiDaruratExchange(
                            dialogContext: dialogContext,
                            koin: 0,
                            nyawa: 10,
                            energi: 3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          key: const ValueKey('energy-empty-restart'),
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            _energyDialogOpen = false;
                            setState(() => _energy = 5);
                            _game?.energy = 5;
                            _isPaused = false;
                            _game?.resumeEngine();
                            _restartIsland();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4CAF50),
                            foregroundColor: Colors.white,
                            elevation: 4,
                            shadowColor: const Color(0xFF2E7D32),
                            minimumSize: const Size(double.infinity, 40),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(
                                  color: Color(0xFF2E7D32), width: 2.5),
                            ),
                          ),
                          child: const Text(
                            'MULAI ULANG',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          key: const ValueKey('energy-empty-exit'),
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            _energyDialogOpen = false;
                            _returnToMap();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE53935),
                            foregroundColor: Colors.white,
                            elevation: 4,
                            shadowColor: const Color(0xFFC23B2A),
                            minimumSize: const Size(double.infinity, 40),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(
                                  color: Color(0xFFC23B2A), width: 2.5),
                            ),
                          ),
                          child: const Text(
                            'KELUAR',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    _energyDialogOpen = false;
  }

  Future<void> _energiDaruratExchange({
    required BuildContext dialogContext,
    required int koin,
    required int nyawa,
    required int energi,
  }) async {
    Navigator.of(dialogContext).pop();
    _energyDialogOpen = false;
    if (!mounted) return;
    setState(() {
      _koin = (_koin - koin).clamp(0, 100000);
      _nyawa = (_nyawa - nyawa).clamp(0, 5);
      _energy = (_energy + energi).clamp(0, 5);
    });
    _game?.energy = _energy;
    await _storage.setKoin(_koin);
    await _storage.setNyawa(_nyawa);
    if (!mounted) return;
    _isPaused = false;
    _game?.resumeEngine();
  }

  Widget _energiDaruratButton({
    required String label,
    required bool enabled,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: enabled ? onPressed : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: enabled ? color : Colors.grey.shade400,
        foregroundColor: enabled ? Colors.white : Colors.grey.shade700,
        elevation: enabled ? 4 : 0,
        shadowColor: color.withValues(alpha: 0.35),
        minimumSize: const Size(double.infinity, 40),
        padding: const EdgeInsets.symmetric(vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: enabled ? color : Colors.grey.shade500,
            width: 2,
          ),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  void _handleCountdownTick() {
        if (_game == null ||
            !_isGameStarted ||
            _isPaused ||
            _isGameOver || !mounted ||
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
    _isGameOver = true;
    _returningToMap = true;
    _timer.cancel();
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
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 340,
              maxHeight: maxDialogHeight,
            ),
            child: SingleChildScrollView(
              child: Container(
                key: const ValueKey('adventure-timeout-dialog'),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E7),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xFF5D3A1A),
                    width: 3.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66000000),
                      offset: Offset(0, 6),
                      blurRadius: 0,
                    ),
                    BoxShadow(
                      color: Color(0x33000000),
                      offset: Offset(0, 10),
                      blurRadius: 18,
                    ),
                  ],
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '⏰',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 40),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'WAKTU HABIS!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF5D3A1A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tetap semangat! Yuk coba petualangan ini lagi!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, height: 1.35),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            key: const ValueKey('timeout-retry'),
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              _restartIsland();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF43A047),
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: const Color(0xFF2E7D32),
                              minimumSize: const Size(double.infinity, 48),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(
                                    color: Color(0xFF2E7D32), width: 2.5),
                              ),
                            ),
                            child: const Text(
                              'COBA LAGI',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    color: Color(0x66000000),
                                    offset: Offset(0, 1.5),
                                    blurRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                        child: ElevatedButton(
                          key: const ValueKey('timeout-exit'),
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            if (mounted &&
                                Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else if (mounted) {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                    builder: (_) => const PetaScreen()),
                              );
                            }
                          },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF2543F),
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: const Color(0xFFC23B2A),
                              minimumSize: const Size(double.infinity, 48),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(
                                    color: Color(0xFFC23B2A), width: 2.5),
                              ),
                            ),
                            child: const Text(
                              'KELUAR',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    color: Color(0x66000000),
                                    offset: Offset(0, 1.5),
                                    blurRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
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
      _isGameStarted = true;
      _isPaused = false;
    });
    if (_game?.fsm.gateState == GateState.ustadzQuiz) {
      _game!.cancelQuiz();
    }
    _game?.resumeEngine();
  }

  void _returnToMapFromStart() {
    if (!mounted || _returningToMap) return;
    _returningToMap = true;
    _timer.cancel();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      _returnToMap();
    }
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
          autoStart: true,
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
        _showGateLockedMessage();
      } else if (gateState == GateState.hasKey || gateState == GateState.gatePuzzle) {
        unawaited(_showGatePuzzleDialog());
      }
    });
  }

  void _handlePosTriggered(int posIndex) {
    if (!mounted ||
        _showingQuiz ||
        _returningToMap ||
        _pauseDialogOpen ||
        posIndex < 1 ||
        posIndex > 6 ||
        _posCompleted[posIndex - 1]) {
      return;
    }
    unawaited(
      _showQuiz(
        mode: AdventureQuizMode.treasureChest,
        questions: _posQuestionGroups[posIndex - 1],
        posIndex: posIndex,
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
            'Gerbang terkunci! Selesaikan 6 Pos Ilmu untuk mendapatkan Kunci Gerbang.'),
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
    _game?.pauseEngine();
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
            if (passed) {
              // Gerbang belum unlocked (baru hasKey): timer tidak dibatalkan
              // di sini; berhenti saat gerbang terbuka atau waktu habis.
              _game!.claimGateKey();
              unawaited(_showKeyIconPopup());
            } else {
              unawaited(_showGatePuzzleFailedDialog(effectiveRukunList));
            }
          },
        ),
      );
    } finally {
      _gatePuzzleDialogOpen = false;
      _isPaused = false;
      _game?.resumeEngine();
      _game?.relocateCrabsNearPlayer();
    }
  }

  Future<void> _showKeyIconPopup() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: 360, maxHeight: MediaQuery.of(context).size.height * 0.85),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.vpn_key_rounded,
                color: Color(0xFFFFD700),
                size: 128,
              ),
              const SizedBox(height: 24),
              const Text(
                'Kunci Tersedia!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF5D3A1A),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'AMBIL',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ignore: unused_element
  Future<void> _showGatePuzzleSuccessDialog(List<String> rukunSteps) async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 360,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
                      Flexible(
                        child: Text(
                          'Kunci Gerbang Terpakai!',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Colors.amber[800],
                          ),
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
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 360,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
        skor: _posSkor,
        nyawa: _nyawa,
        jumlahBenar: _posTotalBenar,
        totalQuestions: 18,
        stars: _posStars,
        completedAll: true,
        perfect: _posStars == 3,
      ),
    );
    if (!mounted) return;
    _game!.stopMoving();
    setState(() => _returningToMap = true);
    await _showCompletionAndContinue(
      AdventureQuizResult(
        passed: true,
        skor: _posSkor,
        nyawa: _nyawa,
        jumlahBenar: _posTotalBenar,
        totalQuestions: 18,
        stars: _posStars,
        completedAll: true,
        perfect: _posStars == 3,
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
    int? posIndex,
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
          posIndex: posIndex,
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
      _game!.relocateCrabsNearPlayer();

      if (posIndex != null) {
        if (result != null) {
          setState(() => _nyawa = result.nyawa);
          if (result.completedAll && !_posCompleted[posIndex - 1]) {
            _posCompleted[posIndex - 1] = true;
            _posCorrectCounts[posIndex - 1] = result.jumlahBenar;
            _game!.completePosCheckpoint(posIndex);
            if (posIndex == 6) {
              await _finishPosSix(result);
            } else {
              _game!.cancelQuiz();
            }
          } else {
            _game!.cancelQuiz();
          }
        } else {
          _game!.cancelQuiz();
        }
        return;
      }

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
        if (result.completedAll) {
          await _showQuizFailedDialog(result);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              key: const ValueKey('adventure-quiz-failed-notification'),
              backgroundColor: Colors.red[700],
              content: Text(_pesanNyawaHabis),
            ),
          );
        }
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
      _isPaused = false;
    }
  }

  Future<void> _finishPosSix(AdventureQuizResult lastResult) async {
    var totalBenar = 0;
    for (final count in _posCorrectCounts) {
      totalBenar += count;
    }
    final stars = posStarsForTotalBenar(totalBenar);
    final passed = totalBenar >= 6;
    final skor = (totalBenar * 100 / 18).round();
    final result = AdventureQuizResult(
      passed: passed,
      skor: skor,
      nyawa: lastResult.nyawa,
      jumlahBenar: totalBenar,
      totalQuestions: 18,
      stars: stars,
      completedAll: true,
      perfect: totalBenar == 18,
    );
    _posStars = stars;
    _posTotalBenar = totalBenar;
    _posSkor = skor;
    _game!.fsm.beginUstadzQuiz();
    _game!.completeQuiz(result.skor, jumlahBenar: totalBenar);
    // Simpan perolehan bintang/piala (kunci belum diberikan pada tahap ini;
    // status FSM membuka akses tantangan Susun Urutan Rukun di gerbang).
    await _storage.saveBestIslandStars(widget.pulauId, stars);
    if (!mounted) return;
    if (!passed) {
      _isGameOver = true;
      _isPaused = true;
      _timer.cancel();
      _game?.pauseEngine();
      await _showPosFailedDialog(totalBenar, stars);
      return;
    }
    // Lulus Pos ke-6: jam waktu tetap berjalan menuju Peti Harta Karun.
    // Pengakhiran permainan hanya untuk gagal (< 6), waktu habis,
    // atau gerbang akhir sudah terbuka (unlocked).
    _isGameOver = false;
    _isPaused = false;
    _game!.stopMoving();
    if (!mounted) return;
    _game?.pauseEngine();
    if (stars == 3) await _showPerfectTrophyDialog();
    if (!mounted) return;
    await _showBintangDiraihDialog(stars);
    if (!mounted || _timerExpired || _returningToMap) return;
    _isGameOver = false;
    _isPaused = false;
    _game?.resumeEngine();
  }

  Future<void> _showBintangDiraihDialog(int stars) async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: ConstrainedBox(
            constraints:
                BoxConstraints(maxWidth: 360, maxHeight: maxDialogHeight),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Column(
                key: const ValueKey('adventure-bintang-diraih-dialog'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '⭐',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 34),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Selamat! Kamu meraih $stars Bintang!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF5D3A1A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Selamat! Raih $stars Bintang! Ayo buka Peti Harta Karun di depan!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, height: 1.35),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'MENGERTI',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        _game?.resumeEngine();
        _game?.relocateCrabsNearPlayer();
      }
    }
  }

  Future<void> _showPosFailedDialog(int totalBenar, int stars) async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: 360, maxHeight: maxDialogHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Column(
              key: const ValueKey('adventure-pos-failed-dialog'),
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '💪',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 34),
                ),
                const SizedBox(height: 8),
                const Text(
                  'UPSS, GAGAL!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFC62828),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Skor: $totalBenar / 18',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF4E342E),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Minimal 6 jawaban benar (1 Bintang) untuk membuka Peti Harta Karun!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        key: const ValueKey('pos-failed-restart'),
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          _restartIsland();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF43A047),
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: const Color(0xFF2E7D32),
                          minimumSize: const Size(double.infinity, 48),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(
                                color: Color(0xFF2E7D32), width: 2.5),
                          ),
                        ),
                        child: const Text(
                          'ULANGI PULAU',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                    child: ElevatedButton(
                      key: const ValueKey('pos-failed-exit'),
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        if (mounted && Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else if (mounted) {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                                builder: (_) => const PetaScreen()),
                          );
                        }
                      },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF9800),
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: const Color(0xFFE65100),
                          minimumSize: const Size(double.infinity, 48),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(
                                color: Color(0xFFE65100), width: 2.5),
                          ),
                        ),
                        child: const Text(
                          'KELUAR',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showQuizFailedDialog(AdventureQuizResult result) async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 360,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Column(
              key: const ValueKey('adventure-quiz-failed-notification'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Skor: ${result.jumlahBenar}/9 Benar',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFC62828),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Minimal 3 benar untuk dapat kunci. Ayo coba lagi!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  key: const ValueKey('quiz-failed-retry'),
                  onPressed: () => Navigator.pop(dialogContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF9800),
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shadowColor: const Color(0xFFE65100),
                    minimumSize: const Size(double.infinity, 48),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(
                          color: Color(0xFFE65100), width: 2.5),
                    ),
                  ),
                  child: const Text(
                    'COBA LAGI',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showKeyObtainedDialog(AdventureQuizResult result) async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 360,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Column(
              key: const ValueKey('adventure-key-obtained-dialog'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '⭐' * (result.stars == 0 ? 1 : result.stars),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 28),
                ),
                const SizedBox(height: 6),
                const Text(
                  '🔑 Kunci Gerbang',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFEF6C00),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Skor: ${result.jumlahBenar}/18 Benar',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFEF6C00),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Kunci didapat! Ayo buka Pintu Gerbang!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  key: const ValueKey('key-obtained-take-key'),
                  onPressed: () => Navigator.pop(dialogContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF43A047),
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shadowColor: const Color(0xFF2E7D32),
                    minimumSize: const Size(double.infinity, 48),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(
                          color: Color(0xFF2E7D32), width: 2.5),
                    ),
                  ),
                  child: const Text(
                    'AMBIL KUNCI',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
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
    _isPaused = true;
    _game!.pauseEngine();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AdventurePauseOverlay(
          key: const ValueKey('adventure-pause-dialog'),
          onResume: () {
            Navigator.of(dialogContext).pop();
            _pauseDialogOpen = false;
            _isPaused = false;
            _game!.resumeEngine();
          },
          onRestart: () {
            Navigator.of(dialogContext).pop();
            _pauseDialogOpen = false;
            _isPaused = false;
            _game!.resumeEngine();
            _restartIsland();
          },
          onExit: () {
            Navigator.of(dialogContext).pop();
            _pauseDialogOpen = false;
            _isPaused = false;
            _game!.resumeEngine();
            if (mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else if (mounted) {
              _returnToMap();
            }
          },
        ),
      ),
    ).whenComplete(() {
      if (mounted) {
        _pauseDialogOpen = false;
        _isPaused = false;
      }
    });
  }

  Future<void> _showNyawaHabisDialog() async {
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 360,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 360,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
                '🏆 LUAR BIASA! 18/18 Benar Sempurna! Piala Penghargaan Pulau $_displayPulauId Terbuka!',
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
    _isGameOver = true;
    _timer.cancel();
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.85;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 360,
            maxHeight: maxDialogHeight,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Column(
              key: const ValueKey('adventure-island-success-notification'),
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '🏆⭐',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 34),
                ),
                const SizedBox(height: 8),
                const Text(
                  'PULAU SELESAI!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2E7D32),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Gerbang terbuka! Pulau berikutnya siap dijelajahi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
                const SizedBox(height: 4),
                Text(
                  '🔑 Kunci Gerbang Didapat!   ⭐ Bintang: ${result.stars}/3',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF5D3A1A),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        key:
                            const ValueKey('adventure-completion-map-button'),
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          Navigator.of(context).popUntil(
                            (route) => route is! ModalRoute || route.opaque,
                          );
                          _game?.pauseEngine();
                          if (mounted && Navigator.of(context).canPop()) {
                            Navigator.of(context).pop(true);
                          } else if (mounted) {
                            _returnToMap();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF9800),
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: const Color(0xFFE65100),
                          minimumSize: const Size(double.infinity, 48),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(
                                color: Color(0xFFE65100), width: 2.5),
                          ),
                        ),
                        child: const Text(
                          'PETA PULAU',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        key:
                            const ValueKey('adventure-completion-next-button'),
                        onPressed: () async {
                          Navigator.of(dialogContext).pop();
                          Navigator.of(context).popUntil(
                            (route) => route is! ModalRoute || route.opaque,
                          );
                          _game?.pauseEngine();
                          if (!mounted) return;
                          if (widget.pulauId >= 6) {
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop(true);
                            } else {
                              _returnToMap();
                            }
                            return;
                          }
                          await Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => AdventureScreen(
                                pulauId: widget.pulauId + 1,
                                namaPulau:
                                    BankSoal.islandName(widget.pulauId + 1),
                                obstaclesEnabled: widget.obstaclesEnabled,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF43A047),
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: const Color(0xFF2E7D32),
                          minimumSize: const Size(double.infinity, 48),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(
                                color: Color(0xFF2E7D32), width: 2.5),
                          ),
                        ),
                        child: const Text(
                          'LANJUT',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
                  onPressed: _returningToMap || _pauseDialogOpen
                      ? () {}
                      : () {
                          _isPaused = true;
                          _game?.pauseEngine();
                          _showPauseDialog();
                        },
                ),
                // Right: Energy, Coins, Lives
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _HudStatCapsule(
                      key: const ValueKey('adventure-tabungan'),
                      emoji: '⚡',
                      value: _tabunganEnergi,
                      valueSuffix: '',
                      label: 'Cadangan',
                      accent: Colors.orange[800]!,
                    ),
                    const SizedBox(width: 8),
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
                   ],
                 ),
              ],
            ),
          ),
          Positioned(
            top: padding.top + 12,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: _AdventureTimerCapsule(
                  key: const ValueKey('adventure-timer'),
                  remainingSeconds: _remainingSeconds,
                  isUrgent: _remainingSeconds < 30,
                ),
              ),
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
          if (_showStartOverlay)
            Positioned.fill(
              child: Container(
                color: Colors.black54,
                child: AdventureStartBanner(
                  pulauId: widget.pulauId,
                  namaPulau: widget.namaPulau,
                  onStart: _startAdventure,
                  onBack: _returnToMapFromStart,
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

class _HudStatCapsule extends StatelessWidget {
  final String emoji;
  final int value;
  final String valueSuffix;
  final String label;
  final Color accent;

  const _HudStatCapsule({
    super.key,
    required this.emoji,
    required this.value,
    this.valueSuffix = '',
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
        label: '$label: $value$valueSuffix',
        excludeSemantics: true,
        child: Text(
          '$emoji $value$valueSuffix',
          style: TextStyle(
            color: accent,
            fontWeight: FontWeight.w900,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _JumpControl extends StatefulWidget {
  final VoidCallback onPressed;

  const _JumpControl({required this.onPressed});

  @override
  State<_JumpControl> createState() => _JumpControlState();
}

class _JumpControlState extends State<_JumpControl> {
  int? _activePointerId;

  void _handlePointerDown(PointerDownEvent event) {
    if (_activePointerId != null) return;
    _activePointerId = event.pointer;
    widget.onPressed();
  }

  void _handlePointerEnd(PointerEvent event) {
    if (event.pointer == _activePointerId) {
      _activePointerId = null;
    }
  }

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
        onPointerDown: _handlePointerDown,
        onPointerUp: _handlePointerEnd,
        onPointerCancel: _handlePointerEnd,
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
    );
  }
}

class _HoldControl extends StatefulWidget {
  final IconData icon;
  final VoidCallback onStart;
  final VoidCallback onStop;

  const _HoldControl({
    required this.icon,
    required this.onStart,
    required this.onStop,
  });

  @override
  State<_HoldControl> createState() => _HoldControlState();
}

class _HoldControlState extends State<_HoldControl> {
  int? _activePointerId;

  void _handlePointerDown(PointerDownEvent event) {
    if (_activePointerId != null) return;
    _activePointerId = event.pointer;
    widget.onStart();
  }

  void _handlePointerEnd(PointerEvent event) {
    if (event.pointer == _activePointerId) {
      _activePointerId = null;
      widget.onStop();
    }
  }

  @override
  void dispose() {
    if (_activePointerId != null) {
      widget.onStop();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _handlePointerDown,
      onPointerUp: _handlePointerEnd,
      onPointerCancel: _handlePointerEnd,
      child: Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.teal[700]!, width: 3),
        ),
        child: Icon(widget.icon, color: Colors.teal[800], size: 34),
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
  final int? posIndex;
  final List<Map<String, dynamic>>? questions;
  final ValueChanged<int>? onNyawaChanged;

  const AdventureQuizDialog({
    super.key,
    required this.pulauId,
    required this.namaPulau,
    required this.initialNyawa,
    this.mode = AdventureQuizMode.finalGate,
    this.posIndex,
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

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 620),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF5D3A1A), width: 3.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              offset: Offset(0, 6),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Color(0x33000000),
              offset: Offset(0, 10),
              blurRadius: 18,
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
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
    final badgeText = isTreasureChest
        ? 'Soal ${_index + 1} / ${_questions.length}'
        : 'Ujian Ustadz ${_index + 1} / 9';
    final title = isTreasureChest
        ? (widget.posIndex != null
            ? 'Pos Ilmu ${widget.posIndex}'
            : 'Peti Harta Karun')
        : 'Ujian Akhir ${widget.namaPulau}';
    final isLastQuestion = _index == _questions.length - 1;

    Widget optionButton(int index) {
      final option = options[index];
      const letters = ['A', 'B', 'C', 'D'];
      final letter =
          index < letters.length ? letters[index] : '${index + 1}';
      final isCorrectOption = index == correctIndex;
      final isSelected = index == _selectedIndex;
      Color background;
      Color foreground;
      Color edge;
      Color badgeBackground;
      Color badgeForeground;
      if (_answered && isCorrectOption) {
        background = const Color(0xFF43A047);
        foreground = Colors.white;
        edge = const Color(0xFF2E7D32);
        badgeBackground = Colors.white;
        badgeForeground = const Color(0xFF2E7D32);
      } else if (_answered && isSelected) {
        background = const Color(0xFFEF9A9A);
        foreground = const Color(0xFF7B1F1F);
        edge = const Color(0xFFC62828);
        badgeBackground = Colors.white;
        badgeForeground = const Color(0xFFC62828);
      } else if (_answered) {
        background = const Color(0xFFF3E8CF);
        foreground = const Color(0xFF8A7A63);
        edge = const Color(0xFFD8C7A3);
        badgeBackground = const Color(0xFFE8DCC0);
        badgeForeground = const Color(0xFF8A7A63);
      } else {
        background = Colors.white;
        foreground = const Color(0xFF4E342E);
        edge = const Color(0xFF8D5A2B);
        badgeBackground = const Color(0xFF8D5A2B);
        badgeForeground = Colors.white;
      }
      return ElevatedButton(
        onPressed: _answered ? null : () => _answer(index),
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          disabledBackgroundColor: background,
          foregroundColor: foreground,
          disabledForegroundColor: foreground,
          elevation: _answered ? 0 : 3,
          shadowColor: edge,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: edge, width: 2),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeBackground,
                shape: BoxShape.circle,
                border: Border.all(color: edge, width: 1.5),
              ),
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: badgeForeground,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                option,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.left,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final optionRows = <Widget>[];
    for (var i = 0; i < options.length; i += 2) {
      if (optionRows.isNotEmpty) {
        optionRows.add(const SizedBox(height: 10));
      }
      final rowChildren = <Widget>[Expanded(child: optionButton(i))];
      if (i + 1 < options.length) {
        rowChildren.add(const SizedBox(width: 10));
        rowChildren.add(Expanded(child: optionButton(i + 1)));
      }
      optionRows.add(Row(children: rowChildren));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF8D5A2B),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badgeText,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF5D3A1A),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFECB3),
                borderRadius: BorderRadius.circular(999),
                border:
                    Border.all(color: const Color(0xFF8D5A2B), width: 1.2),
              ),
              child: const Text(
                '+1 ❤️',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF6D4C00),
                ),
              ),
            ),
            const SizedBox(width: 6),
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
                  Text(
                    '$_nyawa',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3D6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFD8B36A), width: 1.5),
          ),
          child: Text(
            _questions[_index]['pertanyaan'] as String,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF4E342E),
            ),
          ),
        ),
        const SizedBox(height: 10),
        ...optionRows,
        if (_answered) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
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
                fontSize: 12.5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _next,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF43A047),
              foregroundColor: Colors.white,
              elevation: 4,
              shadowColor: const Color(0xFF2E7D32),
              minimumSize: const Size(double.infinity, 48),
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side:
                    BorderSide(color: const Color(0xFF2E7D32), width: 2.5),
              ),
            ),
            child: Text(
              isLastQuestion ? 'SELESAI' : 'LANJUT',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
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
