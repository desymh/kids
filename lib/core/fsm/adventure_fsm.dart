enum PlayerState { idle, walk, interact }

enum GateState {
  locked,
  ustadzQuiz,
  hasKey,
  gatePuzzle,
  unlocked,
}

class AdventureFSM {
  PlayerState _playerState = PlayerState.idle;
  GateState _gateState;
  bool _hasKey = false;
  int _gateAttemptsLeft = 3;

  AdventureFSM({GateState initialGateState = GateState.locked})
      : _gateState = initialGateState;

  PlayerState get playerState => _playerState;
  GateState get gateState => _gateState;
  bool get hasKey => _hasKey;
  int get gateAttemptsLeft => _gateAttemptsLeft;

  bool get canMove =>
      _gateState != GateState.ustadzQuiz &&
      _gateState != GateState.gatePuzzle &&
      _playerState != PlayerState.interact;

  void updateMovement(bool moving) {
    if (!canMove) return;
    _playerState = moving ? PlayerState.walk : PlayerState.idle;
  }

  bool beginUstadzQuiz() {
    if (_gateState != GateState.locked) return false;
    _gateState = GateState.ustadzQuiz;
    _playerState = PlayerState.interact;
    return true;
  }

  bool finishQuiz({required int skor, int? jumlahBenar}) {
    if (_gateState != GateState.ustadzQuiz) return false;
    final passed = jumlahBenar == null
        ? skor >= passScore
        : jumlahBenar >= finalExamPassScore;
    if (passed) {
      _hasKey = true;
      _gateState = GateState.hasKey;
      _gateAttemptsLeft = 3;
    } else {
      _gateState = GateState.locked;
      _hasKey = false;
      _gateAttemptsLeft = 3;
    }
    _playerState = PlayerState.idle;
    return _gateState == GateState.hasKey;
  }

  void cancelQuiz() {
    if (_gateState != GateState.ustadzQuiz) return;
    _gateState = GateState.locked;
    _playerState = PlayerState.idle;
  }

  bool beginGatePuzzle() {
    if (_gateState != GateState.hasKey) return false;
    _gateState = GateState.gatePuzzle;
    _playerState = PlayerState.interact;
    return true;
  }

  bool finishGatePuzzle({required bool passed}) {
    if (_gateState != GateState.gatePuzzle) return false;
    if (passed) {
      _gateState = GateState.hasKey;
    } else {
      // Puzzle failed - reset attempts for next try, keep key
      _gateAttemptsLeft = 3;
      _gateState = GateState.hasKey;
    }
    _playerState = PlayerState.idle;
    return _gateState == GateState.unlocked;
  }

  bool claimGateKey() {
    if (_gateState != GateState.gatePuzzle) return false;
    _gateState = GateState.hasKey;
    _playerState = PlayerState.idle;
    return true;
  }

  bool openGate() {
    if (_gateState != GateState.hasKey) return false;
    _gateState = GateState.unlocked;
    _playerState = PlayerState.idle;
    return true;
  }

  void cancelGatePuzzle() {
    if (_gateState != GateState.gatePuzzle) return;
    _gateState = GateState.hasKey;
    _playerState = PlayerState.idle;
  }

  void resetGateAttempts() {
    _gateAttemptsLeft = 3;
  }

  static const int passScore = 60;
  static const int finalExamPassScore = 6;
}
