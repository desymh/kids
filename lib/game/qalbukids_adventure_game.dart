import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:flame/game.dart';
import 'package:flame/parallax.dart';
import 'package:flutter/painting.dart'
    show Alignment, ImageRepeat, TextPainter, TextSpan, TextStyle;

import '../core/fsm/adventure_fsm.dart';

class QalbuKidsAdventureGame extends FlameGame {
  static const double worldWidth = 18500;
  static const double playerSpeed = 190;
  static const double cameraFocusRatio = 0.25;
  static const double cameraDamping = 12;
  static const double groundHeightRatio = 0.24;
  static const double surfaceDepthRatio = 0.68;
  static const double surfaceYRatio = 1 - groundHeightRatio * surfaceDepthRatio;
  // Kept as a compatibility alias for existing adventure callers.
  static const double groundYRatio = surfaceYRatio;
  static const double playerHeightRatio = 0.38;
  static const double guardianHeightRatio = 0.44;
  static const double gateHeightRatio = 0.64;
  static const double playerStartX = 130;
  static const double gateX = worldWidth - 600;
  static const double gateGroundOffset = 4;
  static const double actorGroundOffset = 0;
  static const double guardianCollisionDistance = 60;
  // Guardian positioned to the left of the gate so player touches guardian first
  // Distance from gate to guardian = 300px minimum to avoid hitbox overlap
  static const double guardianGateOffset = 300;
  static const double roadHeightRatio = groundHeightRatio;
  static const double roadTileOverlap = 16;
  static const double parallaxSpeed = 24;
  static const double parallaxDamping = 8;
  static const double walkStepTime = 0.18;
  static const double walkBobFrequency = 10;
  static const double walkBobAmplitudeRatio = 0.006;
  static const double jumpVelocity = -560.0;
  static const int maxJumps = 2;
  static const double floatingPlatformHeight = 140;
  static const double platformCoinHeight = 165;
  static const List<double> floatingPlatformPositions = [
    1350,
    3900,
    6550,
    9200,
    11850,
    14500,
    16850,
  ];
  static const double treasureChestMinSpacing = 380;
  static const List<double> treasureChestSlots = [
    2600,
    5250,
    7900,
    10550,
    13200,
    15850,
  ];
  static const List<double> posCheckpointPositions = [
    2600,
    5250,
    7900,
    10550,
    13200,
    15850,
  ];
  static const double floatingChestHeightRatio = 0.30;
  static const double lowCoinHeightRatio = 0.14;
  static const double jumpArcStartHeightRatio = 0.22;
  static const double jumpArcPeakHeightRatio = 0.38;
  static const int obstacleCount = 3;
  static const double obstacleStartClearance = 260;
  static const double obstacleGuardianClearance = 150;
  static const double obstacleChestClearance = 320;
  static const double obstaclePatrolMargin = 32;
  static const double obstacleMinSpacing = 180;
  static const double obstacleFallbackMinSpacing = 130;
  static const double rockWidth = 72;
  static const double rockHeight = 60;
  static const double rockGroundSink = 12;
  static const int rockCount = 13;
  static const double rockChestSpacing = 320;
  static const double rockMinSpacing = 380;
  static const double rockArcCoinPeakHeight = 135;
  static const double rockArcCoinSideHeight = 118;
  static const double rockHitImmunityDuration = 0.8;
  static const double movingPatrolRange = 240;
  static const double movingPatrolSpeed = 110;
  static const List<double> movingPatrolPositions = [
    2015,
    4569,
    7123,
    9677,
    12231,
    14785,
  ];
  static const List<double> energyPickupPositions = [
    1194,
    3376,
    5226,
    7076,
    8926,
    10776,
    17133,
  ];
  static const double energyPickupHeight = 70;
  static const double rockHitboxHorizontalMargin = 14;
  static const double rockHitboxMaxHeight = 28;
  static const double playerRockHitboxHorizontalMargin = 20;
  static const double layoutStartX = 420;
  static const double layoutEndX = worldWidth - 650;
  static const double layoutStep = 1850;
  static const double obstacleJumpGraceDuration = 0.12;
  static const double obstacleShakeDuration = 0.34;
  static const double obstacleShakeAmplitude = 4.5;
  static const double playerBodyWidthRatio = 0.38;
  static const double playerBodyHeightRatio = 0.50;
  static const int coinPatternCount = 4;
  static const int coinCount = 16;
  static const double skySeamBlendRatio = 0.10;
  static const String skyAsset = 'bg_langit_masjid.png';
  static const String skyAssetFallback = 'bg_langit_masjid.jpeg';
  static const String roadAsset = 'ground_jalan.png';

  static const int playerFrameCount = 4;
  static const double playerContentLeft = 12;
  static const double playerContentTop = 65;
  static const double playerContentWidth = 129;
  static const double playerContentHeight = 225;
  // Feet offset from bottom of content area (pixels) - Zaid's feet are at bottom
  static const double playerFeetOffsetBottom = 0;

  // Aisyah spritesheet constants - adjust based on actual spritesheet
  static const int aisyahFrameCount = 4;
  static const double aisyahContentLeft = 0;
  static const double aisyahContentTop = 0;
  // Feet offset from bottom of content area - adjust so Aisyah's feet touch ground
  static const double aisyahFeetOffsetBottom = 20;
  static const double guardianContentLeft = 65;
  static const double guardianContentTop = 90;
  static const double guardianContentWidth = 217;
  static const double guardianContentHeight = 498;
  static const double gateContentLeft = 202;
  static const double gateContentTop = 27;
  static const double gateContentWidth = 304;
  static const double gateContentHeight = 307;
  static const double roadContentTop = 146;
  static const double roadContentWidth = 677;
  static const double roadContentHeight = 149;
  static const double pulau2SurfaceYRatio = 1 - groundHeightRatio;
  static const double pulau3SurfaceOffsetRatio = 0.025;
  static const double pulau3SurfaceYRatio =
      surfaceYRatio + pulau3SurfaceOffsetRatio;
  static const double pulau4SurfaceOffsetRatio = 0.025;
  static const double pulau4SurfaceYRatio =
      surfaceYRatio + pulau4SurfaceOffsetRatio;

  // Kept for compatibility with existing adventure visual tests.
  static const int backgroundTileCount = 6;
  static const double backgroundTileOverlap = roadTileOverlap;

  final int pulauId;
  final String selectedAvatar;
  final void Function() onGateTriggered;
  final void Function()? onGateOpened;
  final void Function()? onCoinCollected;
  final void Function(TreasureChestComponent chest)? onTreasureChestTriggered;
  final void Function()? onObstacleHit;
  final void Function()? onEnergyCollected;
  final void Function(int posIndex)? onPosTriggered;
  final void Function(int posIndex)? onPosTouched;
  final void Function()? onGuardianReminder; // Called when touching guardian with hasKey
  final void Function()? onGateLocked; // Called when touching gate without key
  final void Function()? onGuardianTouched; // Called when touching guardian in locked state (triggers quiz)
  final bool obstaclesEnabled;
  final List<List<Map<String, dynamic>>> treasureQuestionGroups;
  final AdventureFSM fsm = AdventureFSM();

  double velocityY = 0.0;
  double gravity = 1150.0;
  bool isOnGround = true;

  bool _moveLeft = false;
  bool _moveRight = false;
  bool _loaded = false;
  bool _wasTouchingGuardian = false;
  bool _wasTouchingGate = false;
  bool _paused = false;
  double _walkClock = 0;
  double _cameraX = 0;
  double _parallaxVelocityX = 0;
  int _collectedCoins = 0;
  TreasureChestComponent? _activeTreasureChest;
  final List<ObstacleComponent> _obstacles = [];
  final List<_ObstacleRockComponent> _rockObstacles = [];
  final List<_MovingPatrolObstacleComponent> _movingPatrolObstacles = [];
  final List<_EnergyPickupComponent> _energyPickups = [];
  final List<_FloatingPlatformComponent> _floatingPlatforms = [];
  final List<_PosCheckpointComponent> _posCheckpoints = [];
  int _jumpCount = 0;
  _FloatingPlatformComponent? _standingPlatform;
  double _jumpGraceRemaining = 0;
  double _shakeRemaining = 0;
  double _rockHitImmunityRemaining = 0;

  late ParallaxComponent _skyParallax;
  late AdventureBackdropWash _backdropWash;
  ui.Image? _seamlessSkyImage;
  late Sprite _openGateSprite;
  late Sprite _roadSprite;
  late double _playerAspectRatio;
  late double _gateAspectRatio;
  late double _guardianAspectRatio;
  late double _playerFeetOffsetBottom;
  late int energy = 5;
  late AdventurePlayer _player;
  late AdventureGate _gate;
  late AdventureGuardian _guardian;
  final List<AdventureBackgroundTile> _backgroundTiles = [];
  final List<CoinComponent> _coins = [];
  final List<TreasureChestComponent> _treasureChests = [];
  GateTreasureChestComponent? _gateTreasureChest;
  FloatingKeyIconComponent? _floatingKeyIcon;

  List<({double x, double? arcHeight})> _coinPlan = [];
  late final ({
    List<double> posXs,
    List<double> rockXs,
    List<double> energyXs,
    List<double> patrolXs
  }) _levelLayout;

  QalbuKidsAdventureGame({
    this.pulauId = 1,
    this.selectedAvatar = 'zaid',
    required this.onGateTriggered,
    this.onGateOpened,
    this.onCoinCollected,
    this.onTreasureChestTriggered,
    this.onObstacleHit,
    this.onEnergyCollected,
    this.onPosTriggered,
    this.onPosTouched,
    this.onGuardianReminder,
    this.onGateLocked,
    this.onGuardianTouched,
    this.obstaclesEnabled = true,
    this.treasureQuestionGroups = const [],
  }) : super(camera: CameraComponent());

  AdventurePlayer get player => _player;
  AdventureGate get gate => _gate;
  AdventureGuardian get guardian => _guardian;
  ParallaxComponent get skyParallax => _skyParallax;
  AdventureBackdropWash get backdropWash => _backdropWash;
  Iterable<AdventureBackgroundTile> get backgroundTiles => _backgroundTiles;
  Iterable<CoinComponent> get coins => _coins;
  Iterable<TreasureChestComponent> get treasureChests => _treasureChests;
  GateTreasureChestComponent? get gateTreasureChest => _gateTreasureChest;
  FloatingKeyIconComponent? get floatingKeyIcon => _floatingKeyIcon;
  Iterable<ObstacleComponent> get obstacles => _obstacles;
  Iterable<PositionComponent> get rockObstacles => _rockObstacles;
  Iterable<PositionComponent> get movingPatrolObstacles =>
      _movingPatrolObstacles;
  Iterable<PositionComponent> get energyPickups => _energyPickups;
  Iterable<PositionComponent> get floatingPlatforms => _floatingPlatforms;
  int get jumpCount => _jumpCount;
  Iterable<PositionComponent> get posCheckpoints => _posCheckpoints;
  TreasureChestComponent? get activeTreasureChest => _activeTreasureChest;
  bool get isShaking => _shakeRemaining > 0;
  bool get isRockHitImmune => _rockHitImmunityRemaining > 0;
  int get collectedCoins => _collectedCoins;
  Iterable<AdventureCloud> get clouds => const [];
  int get cloudCount => 0;
  double get cameraBoundsWidth => worldWidth;

  String get selectedSkyAsset {
    if (pulauId == 2) return 'bg_pulau_2.jpeg';
    if (pulauId == 3) return 'bg_pulau_3.jpeg';
    if (pulauId == 4) return 'bg_pulau_4.jpeg';
    if (pulauId == 5) return 'bg_pulau_4.jpeg'; // fallback to pulau 4 bg
    if (pulauId == 6) return 'bg_pulau_4.jpeg'; // fallback to pulau 4 bg
    return skyAsset;
  }

  String get selectedSkyAssetFallback {
    if (pulauId == 2) return 'bg_petualangan.jpeg';
    if (pulauId == 3) return 'bg_petualangan.jpeg';
    if (pulauId == 4) return 'bg_petualangan.jpeg';
    if (pulauId == 5) return 'bg_petualangan.jpeg';
    if (pulauId == 6) return 'bg_petualangan.jpeg';
    return skyAssetFallback;
  }

  String get selectedRoadAsset {
    if (pulauId == 2) return 'ground_pulau_2.png';
    if (pulauId == 3) return 'ground_pulau_3.png';
    if (pulauId == 4) return 'ground_pulau_4.png';
    if (pulauId == 5) return 'ground_pulau_4.png'; // fallback to pulau 4 ground
    if (pulauId == 6) return 'ground_pulau_4.png'; // fallback to pulau 4 ground
    return roadAsset;
  }

  double get _screenHeight => size.y > 0 ? size.y : 540;
  double get groundHeight => _screenHeight * groundHeightRatio;
  double get surfaceY {
    if (pulauId == 2) return _screenHeight * pulau2SurfaceYRatio;
    if (pulauId == 3) return _screenHeight * pulau3SurfaceYRatio;
    if (pulauId == 4) return _screenHeight * pulau4SurfaceYRatio;
    return _screenHeight * surfaceYRatio;
  }

  double get groundY => surfaceY;

  @override
  Future<void> onLoad() async {
    _levelLayout = _generateLayout(math.Random());
    await super.onLoad();

    // Load sky with fallback
    final skyPath = await _resolveSkyAssetPath();
    final sky = await Parallax.load(
      [ParallaxImageData(skyPath)],
      repeat: ImageRepeat.repeatX,
      fill: LayerFill.height,
      filterQuality: ui.FilterQuality.medium,
    );
    final skyRenderer = sky.layers.single.parallaxRenderer;
    _seamlessSkyImage = await _createSeamlessSkyImage(skyRenderer.image);
    sky.layers[0] = AdventureSkyParallaxLayer(
      ParallaxImage(
        _seamlessSkyImage!,
        repeat: ImageRepeat.repeatX,
        alignment: Alignment.bottomLeft,
        fill: LayerFill.height,
        filterQuality: ui.FilterQuality.medium,
      ),
      velocityMultiplier: Vector2(0.25, 0),
    );
    _skyParallax = ParallaxComponent(parallax: sky, priority: 0);
    _backdropWash = AdventureBackdropWash();
    camera.backdrop = Component()..addAll([_skyParallax, _backdropWash]);

    // Load player spritesheet with fallback
    final isFemaleAvatar = selectedAvatar.toLowerCase().contains('aisyah') ||
        selectedAvatar.toLowerCase().contains('perempuan') ||
        selectedAvatar.toLowerCase().contains('cewek') ||
        selectedAvatar.toLowerCase().contains('girl');
    final avatarAsset = isFemaleAvatar ? 'aisyah_spritesheet.png' : 'zaid_spritesheet.png';
    ui.Image playerSheet;
    try {
      playerSheet = await Flame.images.load(avatarAsset);
    } catch (_) {
      playerSheet = await Flame.images.load('zaid_spritesheet.png');
    }

    // Determine spritesheet layout constants based on avatar
    final int frameCount;
    final double contentLeft;
    final double contentTop;
    final double contentWidth;
    final double contentHeight;
    final double feetOffsetBottom;
    if (isFemaleAvatar) {
      // Aisyah spritesheet constants - adjust based on actual spritesheet
      frameCount = aisyahFrameCount;
      contentLeft = aisyahContentLeft;
      contentTop = aisyahContentTop;
      contentWidth = playerSheet.width / frameCount;
      contentHeight = playerSheet.height.toDouble();
      feetOffsetBottom = aisyahFeetOffsetBottom;
    } else {
      // Zaid spritesheet constants (original)
      frameCount = playerFrameCount;
      contentLeft = playerContentLeft;
      contentTop = playerContentTop;
      contentWidth = playerContentWidth;
      contentHeight = playerContentHeight;
      feetOffsetBottom = playerFeetOffsetBottom;
    }

    _playerFeetOffsetBottom = feetOffsetBottom;

    // Load gate sprites with fallback
    ui.Image closedGate, openGate, guardianImg;
    try {
      closedGate = await Flame.images.load('gerbang_tertutup.png');
    } catch (_) {
      closedGate = await Flame.images.load('gerbang_tertutup.png');
    }
    try {
      openGate = await Flame.images.load('gerbang_terbuka.png');
    } catch (_) {
      openGate = await Flame.images.load('gerbang_terbuka.png');
    }
    try {
      guardianImg = await Flame.images.load('ustadz_penjaga.png');
    } catch (_) {
      guardianImg = await Flame.images.load('ustadz_penjaga.png');
    }

    // Load road with fallback
    final roadPath = await _resolveRoadAssetPath();
    ui.Image road;
    try {
      road = await Flame.images.load(roadPath);
    } catch (_) {
      road = await Flame.images.load('ground_jalan.png');
    }

    _openGateSprite = _croppedSprite(
      openGate,
      const ui.Rect.fromLTWH(
        gateContentLeft,
        gateContentTop,
        gateContentWidth,
        gateContentHeight,
      ),
    );
    _roadSprite = _croppedSprite(
      road,
      const ui.Rect.fromLTWH(
        0,
        roadContentTop,
        roadContentWidth,
        roadContentHeight,
      ),
    );
    _gateAspectRatio = gateContentWidth / gateContentHeight;
    _guardianAspectRatio = guardianContentWidth / guardianContentHeight;

    // Calculate player aspect ratio from actual spritesheet content
    final frameWidth = playerSheet.width / frameCount;
    // Use dynamic content area based on avatar
    final effectiveContentWidth = (contentWidth > 0 && contentWidth <= frameWidth
        ? contentWidth
        : frameWidth).toDouble();
    final effectiveContentHeight = (contentHeight > 0
        ? contentHeight
        : playerSheet.height).toDouble();
    _playerAspectRatio = effectiveContentWidth / effectiveContentHeight;

    final playerFrames = List.generate(frameCount, (index) {
      return _croppedSprite(
        playerSheet,
        ui.Rect.fromLTWH(
          index * frameWidth + contentLeft,
          contentTop,
          effectiveContentWidth,
          effectiveContentHeight,
        ),
      );
    });
    final idleAnimation = SpriteAnimation.spriteList(
      [playerFrames.first],
      stepTime: walkStepTime,
      loop: false,
    );
    final walkAnimation = SpriteAnimation.spriteList(
      playerFrames,
      stepTime: walkStepTime,
      loop: true,
    );

    _gate = AdventureGate(
      sprite: _croppedSprite(
        closedGate,
        const ui.Rect.fromLTWH(
          gateContentLeft,
          gateContentTop,
          gateContentWidth,
          gateContentHeight,
        ),
      ),
      position: Vector2(gateX, surfaceY + gateGroundOffset),
    );
    // Initialize player with a reasonable default size based on aspect ratio
    final defaultPlayerHeight = 200.0;
    _player = AdventurePlayer(
      idleAnimation: idleAnimation,
      walkAnimation: walkAnimation,
      position: Vector2(playerStartX, surfaceY),
      groundY: surfaceY,
    );
    // Set initial size so player is visible before first _layoutScene call
    _player.size.setValues(
      defaultPlayerHeight * _playerAspectRatio,
      defaultPlayerHeight,
    );
    _guardian = AdventureGuardian(
      sprite: _croppedSprite(
        guardianImg,
        const ui.Rect.fromLTWH(
          guardianContentLeft,
          guardianContentTop,
          guardianContentWidth,
          guardianContentHeight,
        ),
      ),
      // Position guardian to the left of the gate so player touches guardian first
      position: Vector2(gateX - guardianGateOffset, surfaceY),
    );

    world.add(_gate);
    world.add(_guardian);
    world.add(_player);
    _player.add(_PlayerEnergyBadge());

    // Gate treasure chest (near guardian)
    _gateTreasureChest = GateTreasureChestComponent(
      gateState: fsm.gateState,
      position: Vector2(gateX - guardianGateOffset, surfaceY),
      size: Vector2.all(1),
    );
    world.add(_gateTreasureChest!);

    // Floating key icon (follows player when hasKey)
    _floatingKeyIcon = FloatingKeyIconComponent(
      gateState: fsm.gateState,
      playerPosition: _player.position.clone(),
      position: Vector2.zero(),
      size: Vector2(60, 60),
    );
    world.add(_floatingKeyIcon!);

    _spawnCoins();

    camera.viewfinder.anchor = Anchor.topLeft;
    _layoutScene();
    _spawnPosCheckpoints();
    _layoutTreasureChests();
    _spawnObstacles();
    _layoutObstacles();
    _spawnRockObstacles();
    _spawnMovingPatrolObstacles();
    _spawnEnergyPickups();
    _spawnFloatingPlatforms();
    _loaded = true;
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (_loaded) _layoutScene();
  }

  @override
  void onRemove() {
    _seamlessSkyImage?.dispose();
    _seamlessSkyImage = null;
    super.onRemove();
  }

  void setMoveLeft(bool value) {
    _moveLeft = value;
    if (!value && !_moveRight) fsm.updateMovement(false);
  }

  void setMoveRight(bool value) {
    _moveRight = value;
    if (!value && !_moveLeft) fsm.updateMovement(false);
  }

  void stopMoving() {
    _moveLeft = false;
    _moveRight = false;
    fsm.updateMovement(false);
    if (_loaded) _player.setMovementState(fsm.playerState);
  }

  bool get isPaused => _paused;

  @override
  void pauseEngine() {
    _paused = true;
    super.pauseEngine();
    stopMoving();
  }

  @override
  void resumeEngine() {
    _paused = false;
    super.resumeEngine();
  }

  void jump() {
    if (_paused || !fsm.canMove || _jumpCount >= maxJumps) {
      return;
    }
    velocityY = _jumpCount == 0 ? -560 : -500;
    _jumpCount++;
    isOnGround = false;
    _standingPlatform = null;
    _jumpGraceRemaining = obstacleJumpGraceDuration;
  }

  void _landPlayer() {
    velocityY = 0;
    isOnGround = true;
    _jumpCount = 0;
    _standingPlatform = null;
    _jumpGraceRemaining = 0;
    _player.groundY = surfaceY + _playerFeetOffsetBottom;
    _player.position.y = surfaceY + _playerFeetOffsetBottom;
    _player.setWalkBob(0);
  }

  void completeQuiz(int skor, {int? jumlahBenar}) {
    final wasQuizActive = fsm.gateState == GateState.ustadzQuiz;
    final gotKey = fsm.finishQuiz(skor: skor, jumlahBenar: jumlahBenar);
    if (gotKey) {
      _landPlayer();
    } else if (wasQuizActive) {
      _resetPlayerToStart();
    }
    _player.setMovementState(fsm.playerState);
  }

  void completeGatePuzzle(bool passed) {
    final wasPuzzleActive = fsm.gateState == GateState.gatePuzzle;
    final opened = fsm.finishGatePuzzle(passed: passed);
    if (opened) {
      _gate.sprite = _openGateSprite;
      _landPlayer();
      onGateOpened?.call();
    } else if (wasPuzzleActive) {
      // Push player back slightly from gate so they can retry without running from start
      _pushPlayerBackFromGate();
    }
    _player.setMovementState(fsm.playerState);
  }

  void _pushPlayerBackFromGate() {
    stopMoving();
    // Push player back by ~150 pixels from gate position
    final pushBackDistance = 150.0;
    _player.position.setValues(
      (_gate.position.x - pushBackDistance).clamp(playerStartX, worldWidth).toDouble(),
      _player.groundY,
    );
    _landPlayer();
  }

  void _resetPlayerToStart() {
    stopMoving();
    _player.position.setValues(playerStartX, _player.groundY);
    velocityY = 0;
    isOnGround = true;
    _jumpGraceRemaining = 0;
    _player.faceDirection(1);
    _player.setWalkBob(0);
    _walkClock = 0;
    _parallaxVelocityX = 0;
    _shakeRemaining = 0;
    _rockHitImmunityRemaining = 0;
    _jumpCount = 0;
    _standingPlatform = null;
    _player.paint.color = const ui.Color.fromARGB(255, 255, 255, 255);
    _skyParallax.parallax?.baseVelocity.setValues(0, 0);
    _wasTouchingGuardian = false;
    _updateCamera(0, true);
  }

  void cancelQuiz() {
    stopMoving();
    fsm.cancelQuiz();
    _landPlayer();
    _player.setMovementState(fsm.playerState);
  }

  void completeTreasureChest(TreasureChestComponent chest) {
    if (!identical(_activeTreasureChest, chest)) return;
    chest.open();
    _activeTreasureChest = null;
    stopMoving();
    _player.setMovementState(PlayerState.idle);
  }

  void cancelTreasureChest(TreasureChestComponent chest) {
    if (!identical(_activeTreasureChest, chest)) return;
    _activeTreasureChest = null;
    stopMoving();
    _player.setMovementState(PlayerState.idle);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_loaded || _paused) return;
    if (_shakeRemaining > 0) {
      _shakeRemaining = math.max(0.0, _shakeRemaining - dt);
    }
    if (_jumpGraceRemaining > 0) {
      _jumpGraceRemaining = math.max(0.0, _jumpGraceRemaining - dt);
    }
    if (_rockHitImmunityRemaining > 0) {
      _rockHitImmunityRemaining =
          math.max(0.0, _rockHitImmunityRemaining - dt);
      final blinkPhase = (_rockHitImmunityRemaining / 0.1).floor();
      _player.paint.color =
          ui.Color.fromARGB(blinkPhase.isEven ? 90 : 255, 255, 255, 255);
      if (_rockHitImmunityRemaining <= 0) {
        _player.paint.color = const ui.Color.fromARGB(255, 255, 255, 255);
      }
    }

    final moveDirection = (_moveRight ? 1.0 : 0.0) - (_moveLeft ? 1.0 : 0.0);
    final targetParallaxVelocity = moveDirection * parallaxSpeed;
    final parallaxBlend = dt > 0 ? 1 - math.exp(-parallaxDamping * dt) : 1;
    _parallaxVelocityX +=
        (targetParallaxVelocity - _parallaxVelocityX) * parallaxBlend;
    _skyParallax.parallax?.baseVelocity.setValues(_parallaxVelocityX, 0);

    if (fsm.gateState == GateState.ustadzQuiz ||
        fsm.gateState == GateState.gatePuzzle ||
        _activeTreasureChest != null) {
      stopMoving();
      _player.setMovementState(PlayerState.interact);
      _updateCamera(dt);
      return;
    }

    final moving = moveDirection != 0 && fsm.canMove;
    fsm.updateMovement(moving);
    _player.setMovementState(fsm.playerState);

    if (moving) {
      _walkClock += dt;
      _player.position.x =
          (_player.position.x + moveDirection * playerSpeed * dt)
              .clamp(48, worldWidth - 48)
              .toDouble();
      _player.faceDirection(moveDirection.toInt());
    } else {
      _walkClock = 0;
    }
    _player.setWalkBob(
      moving && isOnGround
          ? math.sin(_walkClock * walkBobFrequency).abs() *
              walkBobAmplitudeRatio
          : 0,
    );

    _updateJumpPhysics(dt);
    _updateCamera(dt);
    // Update floating key icon's player position reference
    if (_floatingKeyIcon != null) {
      _floatingKeyIcon!.playerPosition.setFrom(_player.position);
    }
    // Update gate treasure chest state
    if (_gateTreasureChest != null) {
      _gateTreasureChest!.gateState = fsm.gateState;
    }
    _collectTouchedCoins();
    _collectEnergyPickups();
    _triggerTouchedTreasureChest();
    if (_activeTreasureChest != null) return;
    if (_checkObstacleCollision()) return;
    _checkRockObstacleCollision();
    _checkMovingPatrolCollision();
    _checkPosCheckpointBlocking();

    final touchesGuardian = _touchesGuardian();
    if (!touchesGuardian) _wasTouchingGuardian = false;
    if (fsm.gateState == GateState.locked &&
        touchesGuardian &&
        !_wasTouchingGuardian) {
      _wasTouchingGuardian = true;
      stopMoving();
      onGuardianTouched?.call();
    } else if (fsm.gateState == GateState.hasKey &&
        touchesGuardian &&
        !_wasTouchingGuardian) {
      _wasTouchingGuardian = true;
      onGuardianReminder?.call();
    }

    final touchesGate = _touchesGate();
    if (!touchesGate) _wasTouchingGate = false;
    if (fsm.gateState == GateState.locked &&
        touchesGate &&
        !_wasTouchingGate) {
      _wasTouchingGate = true;
      onGateLocked?.call();
    } else if (fsm.gateState == GateState.hasKey &&
        touchesGate &&
        !_wasTouchingGate) {
      _wasTouchingGate = true;
      stopMoving();
      if (fsm.beginGatePuzzle()) {
        _player.setMovementState(PlayerState.interact);
        onGateTriggered();
      }
    }

    if (fsm.gateState == GateState.unlocked) {
      _gate.sprite = _openGateSprite;
    }
  }

  void _updateJumpPhysics(double dt) {
    if (isOnGround && velocityY >= 0) {
      if (_standingPlatform != null) {
        final platform = _standingPlatform!;
        final halfBody = _playerBodyBounds().width / 2;
        final left =
            platform.position.x - platform.size.x / 2 - halfBody;
        final right =
            platform.position.x + platform.size.x / 2 + halfBody;
        if (_player.position.x < left || _player.position.x > right) {
          _standingPlatform = null;
          isOnGround = false;
          velocityY = 0;
          return;
        }
        _player.position.y =
            platform.position.y + _playerFeetOffsetBottom;
      } else {
        _player.position.y = surfaceY + _playerFeetOffsetBottom;
      }
      velocityY = 0;
      return;
    }

    final previousY = _player.position.y;
    velocityY += gravity * dt;
    _player.position.y += velocityY * dt;
    if (velocityY >= 0) {
      for (final platform in _floatingPlatforms) {
        final topY = platform.position.y + _playerFeetOffsetBottom;
        final halfBody = _playerBodyBounds().width / 2;
        final withinX = _player.position.x >=
                platform.position.x - platform.size.x / 2 - halfBody &&
            _player.position.x <=
                platform.position.x + platform.size.x / 2 + halfBody;
        if (withinX &&
            previousY <= topY &&
            _player.position.y >= topY) {
          _landOnPlatform(platform);
          return;
        }
      }
    }
    final groundLevel = surfaceY + _playerFeetOffsetBottom;
    if (velocityY >= 0 && _player.position.y >= groundLevel) {
      _landPlayer();
    }
  }

  void _landOnPlatform(_FloatingPlatformComponent platform) {
    _player.position.y = platform.position.y + _playerFeetOffsetBottom;
    velocityY = 0;
    isOnGround = true;
    _standingPlatform = platform;
    _jumpCount = 0;
    _jumpGraceRemaining = 0;
    _player.setWalkBob(0);
  }

  void _spawnCoins() {
    final plan = _layoutPlan();
    final objects = [
      ...plan.posXs,
      ...plan.rockXs,
      ...plan.energyXs,
      ...plan.patrolXs,
    ]..sort();
    final defs = <({double x, double? arcHeight})>[];
    for (var i = 0; i + 1 < objects.length; i++) {
      final mid = (objects[i] + objects[i + 1]) / 2;
      for (final offset in [-50.0, 0.0, 50.0]) {
        defs.add((x: mid + offset, arcHeight: null));
      }
    }
    for (final rockX in plan.rockXs) {
      defs.add((x: rockX - 55, arcHeight: rockArcCoinSideHeight));
      defs.add((x: rockX, arcHeight: rockArcCoinPeakHeight));
      defs.add((x: rockX + 55, arcHeight: rockArcCoinSideHeight));
    }
    for (final platformX in floatingPlatformPositions) {
      for (final offset in [-30.0, 0.0, 30.0]) {
        defs.add((x: platformX + offset, arcHeight: platformCoinHeight));
      }
    }
    _coinPlan = defs;

    final diameter = (_screenHeight * 0.075).clamp(30.0, 42.0).toDouble();
    for (var i = 0; i < defs.length; i++) {
      final def = defs[i];
      final heightAboveGround =
          def.arcHeight ?? _screenHeight * lowCoinHeightRatio;
      final coin = CoinComponent(
        basePosition: Vector2(def.x, surfaceY - heightAboveGround),
        heightRatio: def.arcHeight == null
            ? lowCoinHeightRatio
            : def.arcHeight! / _screenHeight,
        heightAboveGround: heightAboveGround,
        phase: i * 0.83,
        size: Vector2.all(diameter),
      );
      _coins.add(coin);
      world.add(coin);
    }
  }

  void _layoutCoins() {
    final diameter = (_screenHeight * 0.075).clamp(30.0, 42.0).toDouble();
    for (var i = 0; i < _coins.length; i++) {
      final coin = _coins[i];
      final def = _coinPlan[i];
      coin.size.setAll(diameter);
      coin.basePosition.x = def.x;
      coin.position.x = def.x;
      coin.heightAboveGround =
          def.arcHeight ?? _screenHeight * lowCoinHeightRatio;
      coin.basePosition.y = surfaceY - coin.heightAboveGround;
      coin.position.y = coin.basePosition.y;
      coin.scale.setAll(1);
    }
  }

  ({List<double> posXs, List<double> rockXs, List<double> energyXs, List<double> patrolXs})
      _layoutPlan() => _levelLayout;

  ({
    List<double> posXs,
    List<double> rockXs,
    List<double> energyXs,
    List<double> patrolXs
  }) _generateLayout(math.Random rng) {
    const posXs = posCheckpointPositions;
    final rockXs = <double>[];
    final energyXs = <double>[];
    final patrolXs = <double>[];
    final boundaries = <double>[playerStartX, ...posXs, gateX];
    for (var s = 0; s + 1 < boundaries.length; s++) {
      final from = boundaries[s] + 380;
      final to = boundaries[s + 1] - 380;
      if (to <= from) continue;
      final isLastSegment = s == boundaries.length - 2;
      final anchors = isLastSegment ? [0.3, 0.7] : [0.16, 0.4, 0.64, 0.88];
      final placed = <double>[];
      for (final fraction in anchors) {
        final center = from + (to - from) * fraction;
        final jitter = (rng.nextDouble() * 2 - 1) * (to - from) * 0.06;
        var x = (center + jitter).clamp(from, to).toDouble();
        for (final other in placed) {
          if ((x - other).abs() < 320) {
            x = other + 320;
            if (x > to) x = other - 320;
          }
        }
        placed.add(x);
      }
      placed.sort();
      if (placed.isNotEmpty) rockXs.add(placed[0]);
      if (placed.length > 1) energyXs.add(placed[1]);
      if (placed.length > 2) rockXs.add(placed[2]);
      if (placed.length > 3) patrolXs.add(placed[3]);
    }
    rockXs.sort();
    energyXs.sort();
    patrolXs.sort();
    return (
      posXs: posXs,
      rockXs: rockXs,
      energyXs: energyXs,
      patrolXs: patrolXs,
    );
  }

  void _spawnPosCheckpoints() {
    final plan = _layoutPlan();
    for (var i = 0; i < plan.posXs.length; i++) {
      final pos = _PosCheckpointComponent(
        posIndex: i + 1,
        x: plan.posXs[i],
        groundY: surfaceY,
      );
      _posCheckpoints.add(pos);
      world.add(pos);
    }
  }

  void _layoutPosCheckpoints() {
    for (final pos in _posCheckpoints) {
      pos.position.y = surfaceY;
    }
  }

  void completePosCheckpoint(int posIndex) {
    for (final pos in _posCheckpoints) {
      if (pos.posIndex == posIndex) {
        pos.isCompleted = true;
      }
    }
  }

  void relocateCrabsNearPlayer() {
    for (final crab in _movingPatrolObstacles) {
      if ((crab.position.x - _player.position.x).abs() < 350) {
        crab.position.x = _player.position.x + 850;
      }
    }
  }

  void _layoutTreasureChests() {
    final height = (_screenHeight * 0.15).clamp(58.0, 92.0).toDouble();
    for (final chest in _treasureChests) {
      chest.size.setValues(height * 1.24, height);
      chest.heightAboveGround = _screenHeight * chest.heightRatio;
      chest.basePosition.y = surfaceY - chest.heightAboveGround;
      chest.position.setFrom(chest.basePosition);
    }
  }

  void _spawnObstacles() {
    if (!obstaclesEnabled) return;

    final random = math.Random();
    final minX = playerStartX + obstacleStartClearance;
    final maxX =
        _guardian.position.x - _guardian.size.x / 2 - obstacleGuardianClearance;
    if (maxX <= minX) return;

    final blockedIntervals = <({double start, double end})>[];
    for (final chest in _treasureChests) {
      blockedIntervals.add((
        start: chest.position.x - obstacleChestClearance - obstaclePatrolMargin,
        end: chest.position.x + obstacleChestClearance + obstaclePatrolMargin,
      ));
    }

    final candidates = <double>[];
    for (var x = minX; x <= maxX; x += 10) {
      final blocked = blockedIntervals.any(
        (interval) => x >= interval.start && x <= interval.end,
      );
      if (!blocked) candidates.add(x);
    }
    if (candidates.length < obstacleCount) return;

    List<double> selectObstacles(double spacing) {
      List<double>? bestPath;
      var bestBalance = -1.0;
      for (var start = 0; start < candidates.length; start++) {
        final path = <double>[candidates[start]];
        for (var i = start + 1;
            i < candidates.length && path.length < obstacleCount;
            i++) {
          if (candidates[i] - path.last >= spacing) {
            path.add(candidates[i]);
          }
        }
        if (path.length < obstacleCount) continue;

        final balance = math.min(path.first - minX, maxX - path.last);
        if (bestPath == null ||
            path.length > bestPath.length ||
            (path.length == bestPath.length && balance > bestBalance)) {
          bestPath = path;
          bestBalance = balance;
        }
      }
      return bestPath ?? const [];
    }

    var selected = <double>[];
    for (var spacing = obstacleMinSpacing;
        spacing >= obstacleFallbackMinSpacing;
        spacing -= 10) {
      selected = selectObstacles(spacing);
      if (selected.length >= obstacleCount) break;
    }
    if (selected.length < obstacleCount) return;

    const obstacleKinds = [
      ObstacleKind.rollingLantern,
      ObstacleKind.thornyBush,
      ObstacleKind.gardenRock,
    ];
    final kinds = List<ObstacleKind>.generate(
      selected.length,
      (index) => obstacleKinds[index % obstacleKinds.length],
    )..shuffle(random);

    for (var i = 0; i < selected.length; i++) {
      final kind = kinds[i];
      final moving = kind == ObstacleKind.rollingLantern;
      final obstacle = ObstacleComponent(
        kind: kind,
        basePosition: Vector2(selected[i], surfaceY),
        size: Vector2.all(1),
        patrolRange: moving ? 26 + random.nextDouble() * 4 : 0,
        speed: 0.75 + random.nextDouble() * 0.45,
        phase: random.nextDouble() * math.pi * 2,
      );
      _obstacles.add(obstacle);
      world.add(obstacle);
    }
  }

  void _layoutObstacles() {
    for (final obstacle in _obstacles) {
      final heightRatio =
          obstacle.kind == ObstacleKind.thornyBush ? 0.085 : 0.075;
      final height = (_screenHeight * heightRatio).clamp(30.0, 46.0).toDouble();
      final widthRatio = obstacle.kind == ObstacleKind.gardenRock ? 1.28 : 1.12;
      obstacle.size.setValues(height * widthRatio, height);
      obstacle.basePosition.y = surfaceY;
      obstacle.position.y = surfaceY;
    }
  }

  void _layoutRockObstacles() {
    for (final rock in _rockObstacles) {
      rock.size.setValues(rockWidth, rockHeight);
      rock.position.y = surfaceY - rockHeight + rockGroundSink;
    }
  }

  void _spawnRockObstacles() {
    for (final x in _layoutPlan().rockXs) {
      final rock = _ObstacleRockComponent(
        position: Vector2(x, surfaceY - rockHeight + rockGroundSink),
      );
      _rockObstacles.add(rock);
      world.add(rock);
    }
  }

  void _spawnMovingPatrolObstacles() {
    for (final x in _layoutPlan().patrolXs) {
      final patrol = _MovingPatrolObstacleComponent(
        startX: x,
        groundY: surfaceY,
        playerX: () => _player.position.x,
      );
      _movingPatrolObstacles.add(patrol);
      world.add(patrol);
    }
  }

  void _layoutMovingPatrolObstacles() {
    for (final patrol in _movingPatrolObstacles) {
      patrol.position.y = surfaceY;
    }
  }


  void _spawnEnergyPickups() {
    for (final x in _layoutPlan().energyXs) {
      final pickup = _EnergyPickupComponent(x: x, groundY: surfaceY);
      _energyPickups.add(pickup);
      world.add(pickup);
    }
    for (final x in [
      floatingPlatformPositions[1],
      floatingPlatformPositions[3],
      floatingPlatformPositions[5],
    ]) {
      final pickup = _EnergyPickupComponent(
        x: x,
        groundY: surfaceY,
        onPlatform: true,
      );
      _energyPickups.add(pickup);
      world.add(pickup);
    }
  }

  void _spawnFloatingPlatforms() {
    for (final x in floatingPlatformPositions) {
      final platform = _FloatingPlatformComponent(
        x: x,
        topY: surfaceY - floatingPlatformHeight,
      );
      _floatingPlatforms.add(platform);
      world.add(platform);
    }
  }

  void _layoutFloatingPlatforms() {
    for (final platform in _floatingPlatforms) {
      platform.position.y = surfaceY - floatingPlatformHeight;
    }
  }

  void _layoutEnergyPickups() {
    for (final pickup in _energyPickups) {
      pickup.layoutAt(surfaceY);
    }
  }

  void _collectEnergyPickups() {
    final playerBounds = _playerBodyBounds();
    for (final pickup in _energyPickups) {
      if (pickup.collected) continue;
      if (!playerBounds.overlaps(pickup.hitBounds)) continue;
      pickup.collected = true;
      pickup.removeFromParent();
      world.add(
        _CoinLossTextComponent(
          position: Vector2(_player.position.x, _player.position.y - 25),
          text: '+1 ⚡',
          fillColor: const ui.Color(0xFF00C853),
        ),
      );
      onEnergyCollected?.call();
    }
  }

  bool _checkObstacleCollision() {
    if (!obstaclesEnabled ||
        fsm.gateState != GateState.locked ||
        _jumpGraceRemaining > 0) {
      return false;
    }
    final playerBounds = _playerBodyBounds();
    for (final obstacle in _obstacles) {
      if (!playerBounds.overlaps(obstacle.hitBounds)) continue;
      final obstacleTop = obstacle.hitBounds.top;
      if (_player.position.y <= obstacleTop + 8) continue;

      _resetPlayerToStart();
      _shakeRemaining = obstacleShakeDuration;
      _updateCamera();
      onObstacleHit?.call();
      return true;
    }
    return false;
  }

  ui.Rect _forgivingCorePlayerBounds() {
    final bodyBounds = _playerBodyBounds();
    return ui.Rect.fromLTWH(
      bodyBounds.left + playerRockHitboxHorizontalMargin,
      bodyBounds.top,
      math.max(
        0.0,
        bodyBounds.width - playerRockHitboxHorizontalMargin * 2,
      ),
      bodyBounds.height,
    );
  }

void _checkRockObstacleCollision() {
    final bodyBounds = _playerBodyBounds();
    final playerBounds = _forgivingCorePlayerBounds();
    for (final rock in _rockObstacles) {
      if (!playerBounds.overlaps(rock.hitBounds)) continue;
      final playerBottomY = bodyBounds.bottom;
      if (playerBottomY <= rock.hitBounds.top) continue;
      final fromLeft = _player.position.x <= rock.position.x;
      final holdX = fromLeft
          ? rock.position.x - bodyBounds.width - 4
          : rock.position.x + bodyBounds.width + 4;
      if (fromLeft && _player.position.x > holdX) {
        _player.position.x = holdX;
      } else if (!fromLeft && _player.position.x < holdX) {
        _player.position.x = holdX;
      }
      if (_rockHitImmunityRemaining > 0) continue;
      _player.position.x = (_player.position.x + (fromLeft ? -50 : 50))
          .clamp(48, worldWidth - 48)
          .toDouble();
      _rockHitImmunityRemaining = rockHitImmunityDuration;
      _player.paint.color = const ui.Color.fromARGB(90, 255, 255, 255);
      world.add(
        _CoinLossTextComponent(
          position: Vector2(_player.position.x, _player.position.y - 25),
        ),
      );
      _shakeRemaining = obstacleShakeDuration;
      onObstacleHit?.call();
      return;
    }
  }

  void _checkMovingPatrolCollision() {
    if (_rockHitImmunityRemaining > 0) return;
    final playerBounds = _forgivingCorePlayerBounds();
    for (final patrol in _movingPatrolObstacles) {
      if (!playerBounds.overlaps(patrol.hitBounds)) continue;
      if (_player.position.y <= patrol.hitBounds.top + 8) continue;
      _player.position.x = (_player.position.x - 75)
          .clamp(48, worldWidth - 48)
          .toDouble();
      _rockHitImmunityRemaining = rockHitImmunityDuration;
      _player.paint.color = const ui.Color.fromARGB(90, 255, 255, 255);
      world.add(
        _CoinLossTextComponent(
          position: Vector2(_player.position.x, _player.position.y - 25),
        ),
      );
      _shakeRemaining = obstacleShakeDuration;
      onObstacleHit?.call();
      return;
    }
  }

  void _checkPosCheckpointBlocking() {
    for (final pos in _posCheckpoints) {
      if (pos.isCompleted) continue;
      if (_player.position.x >= pos.position.x - 48 &&
          _player.position.x < pos.position.x + 200) {
        _player.position.x = pos.position.x - 48;
        fsm.beginUstadzQuiz();
        onPosTouched?.call(pos.posIndex);
        onPosTriggered?.call(pos.posIndex);
        return;
      }
    }
  }

  ui.Rect _playerBodyBounds() {
    final width = _player.size.x * playerBodyWidthRatio;
    final height =
        _player.size.y * playerBodyHeightRatio * _player.scale.y.abs();
    final bottom = _player.position.y - _player.size.y * 0.02;
    return ui.Rect.fromLTWH(
      _player.position.x - width / 2,
      bottom - height,
      width,
      height,
    );
  }

  ui.Rect _treasureChestBounds(TreasureChestComponent chest) {
    if (chest.isFloating) {
      return ui.Rect.fromCenter(
        center: ui.Offset(
          chest.position.x,
          chest.position.y - chest.size.y * 0.5,
        ),
        width: chest.size.x * 0.72,
        height: chest.size.y * 0.52,
      );
    }
    return ui.Rect.fromLTWH(
      chest.position.x - chest.size.x * 0.42,
      chest.position.y - chest.size.y * 0.94,
      chest.size.x * 0.84,
      chest.size.y * 0.94,
    );
  }

  void _triggerTouchedTreasureChest() {
    if (_activeTreasureChest != null ||
        fsm.gateState != GateState.locked ||
        onTreasureChestTriggered == null) {
      return;
    }
    final playerBounds = _playerBodyBounds();
    for (final chest in _treasureChests) {
      if (chest.state != TreasureChestState.closed) continue;
      if (!playerBounds.overlaps(_treasureChestBounds(chest))) continue;

      _activeTreasureChest = chest;
      stopMoving();
      _player.setMovementState(PlayerState.interact);
      onTreasureChestTriggered!(chest);
      return;
    }
  }

  void _collectTouchedCoins() {
    final playerBounds = _playerBodyBounds();
    for (final coin in _coins) {
      if (coin.isCollected) continue;
      final radius = coin.size.x * 0.36;
      final coinBounds = ui.Rect.fromCircle(
        center: ui.Offset(coin.position.x, coin.position.y),
        radius: radius,
      );
      if (!playerBounds.overlaps(coinBounds)) continue;

      _collectedCoins++;
      coin.collect();
      onCoinCollected?.call();
    }
  }

  Future<String> _resolveSkyAssetPath() {
    return _resolveAssetPath(
      preferred: selectedSkyAsset,
      fallback: selectedSkyAssetFallback,
    );
  }

  Future<String> _resolveRoadAssetPath() {
    return _resolveAssetPath(
      preferred: selectedRoadAsset,
      fallback: roadAsset,
    );
  }

  Future<String> _resolveAssetPath({
    required String preferred,
    required String fallback,
  }) async {
    try {
      await Flame.bundle.load('${Flame.images.prefix}$preferred');
      return preferred;
    } catch (_) {
      if (fallback == preferred) rethrow;
      await Flame.bundle.load('${Flame.images.prefix}$fallback');
      return fallback;
    }
  }

  void _layoutScene() {
    final screenHeight = _screenHeight;
    final surfaceY = this.surfaceY;
    final groundLevel = surfaceY + _playerFeetOffsetBottom;

    _player.groundY = groundLevel;
    if (_standingPlatform != null) {
      _player.position.y =
          _standingPlatform!.position.y + _playerFeetOffsetBottom;
    } else if (isOnGround) {
      velocityY = 0;
      _player.position.y = groundLevel;
    }
    _player.resizeToHeight(
      screenHeight * playerHeightRatio,
      aspectRatio: _playerAspectRatio,
    );

    _gate.position.setValues(gateX, surfaceY + gateGroundOffset);
    _gate.resizeToHeight(
      screenHeight * gateHeightRatio,
      aspectRatio: _gateAspectRatio,
    );

    _guardian.resizeToHeight(
      screenHeight * guardianHeightRatio,
      aspectRatio: _guardianAspectRatio,
    );
    // Position guardian to the left of the gate so player touches guardian first
    _guardian.position.setValues(
      gateX - guardianGateOffset,
      surfaceY,
    );

    // Layout gate treasure chest (near guardian)
    if (_gateTreasureChest != null) {
      final chestHeight = (screenHeight * 0.18).clamp(70.0, 110.0).toDouble();
      _gateTreasureChest!.size.setValues(chestHeight * 0.85, chestHeight);
      _gateTreasureChest!.position.setValues(
        gateX - guardianGateOffset,
        surfaceY,
      );
    }

    _layoutRockObstacles();
    _layoutPosCheckpoints();
    _layoutMovingPatrolObstacles();
    _layoutEnergyPickups();
    _layoutFloatingPlatforms();
    _layoutCoins();
    _layoutTreasureChests();
    _layoutObstacles();

    for (final tile in _backgroundTiles) {
      tile.removeFromParent();
    }
    _backgroundTiles.clear();

    final roadHeight = groundHeight;
    final roadAspectRatio = _roadSprite.srcSize.x / _roadSprite.srcSize.y;
    final tileWidth = roadHeight * roadAspectRatio;
    final tileStride = tileWidth - roadTileOverlap;
    final tileCount = ((worldWidth - roadTileOverlap) / tileStride).ceil();

    for (var i = 0; i < tileCount; i++) {
      final tile = AdventureBackgroundTile(
        tileIndex: i,
        sprite: _roadSprite,
        position: Vector2(i * tileStride, screenHeight),
        size: Vector2(tileWidth, roadHeight),
        anchor: Anchor.bottomLeft,
        scale: Vector2.all(1),
        priority: 5,
        seamBlendWidth: roadTileOverlap,
      );
      _backgroundTiles.add(tile);
      world.add(tile);
    }

    _updateCamera(0, true);
  }

  void _updateCamera([double dt = 0, bool snap = false]) {
    final targetCamX = (_player.position.x - size.x * cameraFocusRatio)
        .clamp(0.0, worldWidth - size.x)
        .toDouble();
    if (snap) {
      _cameraX = targetCamX;
    } else if (dt > 0) {
      final blend = 1 - math.exp(-cameraDamping * dt);
      _cameraX += (targetCamX - _cameraX) * blend;
    }
    final shakeRatio = _shakeRemaining / obstacleShakeDuration;
    final shakeX = shakeRatio > 0
        ? math.sin(_shakeRemaining * 92) * obstacleShakeAmplitude * shakeRatio
        : 0.0;
    final shakeY = shakeRatio > 0
        ? math.cos(_shakeRemaining * 74) *
            obstacleShakeAmplitude *
            0.55 *
            shakeRatio
        : 0.0;
    camera.viewfinder.position = Vector2(_cameraX + shakeX, shakeY);
  }

  bool _touchesGuardian() {
    // Check X collision: player approaching from left
    final xCollision = _player.position.x >=
        _guardian.position.x - guardianCollisionDistance;
    // Check Y alignment: player should be on ground (within reasonable tolerance)
    final groundLevel = surfaceY + _playerFeetOffsetBottom;
    final yAligned = (_player.position.y - groundLevel).abs() < 20;
    return xCollision && yAligned && isOnGround;
  }

  bool _touchesGate() {
    return _player.position.x >=
        _gate.position.x - _gate.size.x * 0.5 - guardianCollisionDistance;
  }
}

Sprite _croppedSprite(ui.Image image, ui.Rect source) {
  return Sprite(
    image,
    srcPosition: Vector2(source.left, source.top),
    srcSize: Vector2(source.width, source.height),
  );
}

Future<ui.Image> _createSeamlessSkyImage(ui.Image image) async {
  final blendWidth = (image.width * QalbuKidsAdventureGame.skySeamBlendRatio)
      .round()
      .clamp(1, image.width ~/ 2)
      .toInt();
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint()..filterQuality = ui.FilterQuality.medium;
  final fullImage = ui.Rect.fromLTWH(
    0,
    0,
    image.width.toDouble(),
    image.height.toDouble(),
  );
  final leftStrip = ui.Rect.fromLTWH(
    0,
    0,
    blendWidth.toDouble(),
    image.height.toDouble(),
  );
  final rightStrip = ui.Rect.fromLTWH(
    (image.width - blendWidth).toDouble(),
    0,
    blendWidth.toDouble(),
    image.height.toDouble(),
  );

  canvas.drawImageRect(image, fullImage, fullImage, paint);
  canvas.save();
  canvas.translate(blendWidth.toDouble(), 0);
  canvas.scale(-1, 1);
  canvas.drawImageRect(image, rightStrip, leftStrip, paint);
  canvas.restore();

  canvas.saveLayer(leftStrip, ui.Paint());
  canvas.drawImageRect(image, leftStrip, leftStrip, paint);
  final fade = ui.Paint()
    ..blendMode = ui.BlendMode.dstIn
    ..shader = ui.Gradient.linear(
      ui.Offset.zero,
      ui.Offset(blendWidth.toDouble(), 0),
      const [ui.Color(0x00000000), ui.Color(0xFF000000)],
    );
  canvas.drawRect(leftStrip, fade);
  canvas.restore();

  return recorder.endRecording().toImage(image.width, image.height);
}

class _CoinLossTextComponent extends TextComponent<TextPaint> {
  static const double _lifeSeconds = 0.8;
  static const double _risePixels = 45;
  final ui.Color _fillColor;
  double _elapsed = 0;

  _CoinLossTextComponent({
    required super.position,
    String text = '-1 ⚡',
    ui.Color fillColor = const ui.Color(0xFFFF5722),
  })  : _fillColor = fillColor,
        super(
          text: text,
          anchor: Anchor.center,
          priority: 60,
          textRenderer: TextPaint(style: _textStyle(fillColor, 1)),
        );

  static TextStyle _textStyle(ui.Color fillColor, double alpha) {
    final fill = fillColor.withValues(alpha: alpha);
    final edge = ui.Color(0xFF000000).withValues(alpha: alpha);
    return TextStyle(
      color: fill,
      fontSize: 22,
      fontWeight: ui.FontWeight.w900,
      shadows: [
        ui.Shadow(color: edge, offset: const ui.Offset(2, 0)),
        ui.Shadow(color: edge, offset: const ui.Offset(-2, 0)),
        ui.Shadow(color: edge, offset: const ui.Offset(0, 2)),
        ui.Shadow(color: edge, offset: const ui.Offset(0, -2)),
        ui.Shadow(color: edge, offset: const ui.Offset(2, 2)),
        ui.Shadow(color: edge, offset: const ui.Offset(-2, -2)),
        ui.Shadow(color: edge, offset: const ui.Offset(2, -2)),
        ui.Shadow(color: edge, offset: const ui.Offset(-2, 2)),
      ],
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    position.y -= _risePixels * dt / _lifeSeconds;
    final progress = (_elapsed / _lifeSeconds).clamp(0.0, 1.0);
    if (progress >= 1) {
      removeFromParent();
      return;
    }
    textRenderer = TextPaint(style: _textStyle(_fillColor, 1 - progress));
  }
}

class _PosCheckpointComponent extends PositionComponent {
  final int posIndex;
  bool isCompleted = false;

  _PosCheckpointComponent({
    required this.posIndex,
    required double x,
    required double groundY,
  }) : super(
          position: Vector2(x, groundY),
          anchor: Anchor.bottomCenter,
          priority: 20,
          size: Vector2(84, 124),
        );

  ui.Rect get hitBounds => ui.Rect.fromLTWH(
        position.x - size.x / 2 + 12,
        position.y - size.y + 14,
        size.x - 24,
        size.y - 14,
      );

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    final width = size.x;
    final height = size.y;
    final statusColor =
        isCompleted ? const ui.Color(0xFF43A047) : const ui.Color(0xFFE53935);

    // Ground shadow
    canvas.drawOval(
      ui.Rect.fromLTWH(width * 0.05, height * 0.93, width * 0.9, height * 0.06),
      ui.Paint()..color = const ui.Color(0x33000000),
    );

    // Pillars
    final pillarPaint = ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset(0, height * 0.2),
        ui.Offset(0, height),
        const [ui.Color(0xFFA1887F), ui.Color(0xFF6D4C41)],
      );
    for (final pillarX in [width * 0.08, width * 0.72]) {
      final pillar = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(pillarX, height * 0.24, width * 0.2, height * 0.76),
        const ui.Radius.circular(6),
      );
      canvas.drawRRect(pillar, pillarPaint);
      canvas.drawRRect(
        pillar,
        ui.Paint()
          ..color = const ui.Color(0xFF4E342E)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Top beam
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(width * 0.02, height * 0.16, width * 0.96, height * 0.16),
        const ui.Radius.circular(8),
      ),
      ui.Paint()..color = const ui.Color(0xFF8D5A2B),
    );

    // Roof trapezoid
    final roof = ui.Path()
      ..moveTo(width * 0.5, 0)
      ..lineTo(width * 0.98, height * 0.18)
      ..lineTo(width * 0.02, height * 0.18)
      ..close();
    canvas.drawPath(roof, ui.Paint()..color = const ui.Color(0xFF00897B));
    canvas.drawPath(
      roof,
      ui.Paint()
        ..color = const ui.Color(0xFF004D40)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Banner board with POS label, colored by status
    final banner = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(width * 0.16, height * 0.34, width * 0.68, height * 0.22),
      const ui.Radius.circular(8),
    );
    canvas.drawRRect(banner, ui.Paint()..color = statusColor);
    canvas.drawRRect(
      banner,
      ui.Paint()
        ..color = const ui.Color(0xFF3E2723)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final labelPainter = TextPainter(
      text: TextSpan(
        text: 'POS $posIndex',
        style: TextStyle(
          color: const ui.Color(0xFFFFFFFF),
          fontSize: 15,
          fontWeight: ui.FontWeight.w900,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    labelPainter.paint(
      canvas,
      ui.Offset(
        width / 2 - labelPainter.width / 2,
        height * 0.37,
      ),
    );

    // Status lamp: red lock before answering, green check after.
    final lampCenter = ui.Offset(width / 2, height * 0.68);
    canvas.drawCircle(
      lampCenter,
      11,
      ui.Paint()..color = statusColor.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      lampCenter,
      11,
      ui.Paint()
        ..color = const ui.Color(0xFF3E2723)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    if (isCompleted) {
      final check = ui.Path()
        ..moveTo(lampCenter.dx - 6, lampCenter.dy)
        ..lineTo(lampCenter.dx - 2, lampCenter.dy + 4)
        ..lineTo(lampCenter.dx + 6, lampCenter.dy - 5);
      canvas.drawPath(
        check,
        ui.Paint()
          ..color = const ui.Color(0xFFFFFFFF)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = ui.StrokeCap.round,
      );
    } else {
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(lampCenter.dx - 4.5, lampCenter.dy - 1, 9, 7),
          const ui.Radius.circular(2),
        ),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
      final shackle = ui.Path()
        ..moveTo(lampCenter.dx - 3.5, lampCenter.dy - 1)
        ..lineTo(lampCenter.dx - 3.5, lampCenter.dy - 5)
        ..quadraticBezierTo(
          lampCenter.dx,
          lampCenter.dy - 8,
          lampCenter.dx + 3.5,
          lampCenter.dy - 5,
        )
        ..lineTo(lampCenter.dx + 3.5, lampCenter.dy - 1);
      canvas.drawPath(
        shackle,
        ui.Paint()
          ..color = const ui.Color(0xFFFFFFFF)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }
}

class _MovingPatrolObstacleComponent extends PositionComponent {
  final double startX;
  final double Function() _playerX;
  double _clock = 0;
  bool facingRight = false;

  _MovingPatrolObstacleComponent({
    required this.startX,
    required double groundY,
    required double Function() playerX,
  })  : _playerX = playerX,
        super(
          position: Vector2(startX, groundY),
          anchor: Anchor.bottomCenter,
          priority: 19,
          size: Vector2(56, 42),
        );

  ui.Rect get hitBounds => ui.Rect.fromLTWH(
        position.x - size.x / 2 + 10,
        position.y - 26,
        size.x - 20,
        26,
      );

  @override
  void update(double dt) {
    super.update(dt);
    final game = findGame();
    if (game is QalbuKidsAdventureGame &&
        (game.isPaused || !game.fsm.canMove)) {
      return;
    }
    _clock += dt;
    final playerX = _playerX();
    if (position.x < playerX - 500) {
      final aheadX = playerX + 1100;
      final limit = QalbuKidsAdventureGame.worldWidth - 650;
      if (aheadX < limit) {
        position.x = aheadX;
      }
    }
    if (position.x <= playerX + 1100) {
      position.x -= QalbuKidsAdventureGame.movingPatrolSpeed * dt;
    }
    facingRight = false;
  }

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    final width = size.x;
    final height = size.y;
    final direction = facingRight ? 1.0 : -1.0;
    final step = math.sin(_clock * 10);

    // Ground shadow
    canvas.drawOval(
      ui.Rect.fromLTWH(width * 0.08, height * 0.82, width * 0.84, height * 0.16),
      ui.Paint()..color = const ui.Color(0x33000000),
    );

    // Animated legs (3 per side)
    final legPaint = ui.Paint()
      ..color = const ui.Color(0xFF8D5A2B)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = ui.StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final sway = step * 3 * (i.isEven ? 1 : -1);
      final hipY = height * (0.62 + i * 0.08);
      canvas.drawLine(
        ui.Offset(width * 0.22, hipY),
        ui.Offset(width * 0.08, hipY + height * 0.24 + sway),
        legPaint,
      );
      canvas.drawLine(
        ui.Offset(width * 0.78, hipY),
        ui.Offset(width * 0.92, hipY + height * 0.24 - sway),
        legPaint,
      );
    }

    // Claws (bigger at the front)
    final frontX = width * (direction > 0 ? 0.88 : 0.12);
    final backX = width * (direction > 0 ? 0.12 : 0.88);
    canvas.drawCircle(
      ui.Offset(backX, height * 0.52),
      7,
      ui.Paint()..color = const ui.Color(0xFFFB8C00),
    );
    canvas.drawCircle(
      ui.Offset(frontX, height * 0.48),
      9,
      ui.Paint()..color = const ui.Color(0xFFFFA726),
    );
    canvas.drawCircle(
      ui.Offset(frontX, height * 0.48),
      9,
      ui.Paint()
        ..color = const ui.Color(0xFF8D5A2B)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Shell body
    final shell = ui.Rect.fromLTWH(
      width * 0.18,
      height * 0.30,
      width * 0.64,
      height * 0.54,
    );
    canvas.drawOval(
      shell,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(shell.left, shell.top),
          ui.Offset(shell.right, shell.bottom),
          const [ui.Color(0xFFFFB74D), ui.Color(0xFFFB8C00)],
        ),
    );
    canvas.drawOval(
      shell,
      ui.Paint()
        ..color = const ui.Color(0xFF8D5A2B)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Shell ridge lines
    final ridgePaint = ui.Paint()
      ..color = const ui.Color(0xFF8D5A2B)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final fraction in [0.38, 0.5, 0.62]) {
      canvas.drawLine(
        ui.Offset(width * fraction, height * 0.36),
        ui.Offset(width * fraction, height * 0.78),
        ridgePaint,
      );
    }

    // Eye stalks + expressive eyes looking toward travel direction
    final eyeCenterX = width * (direction > 0 ? 0.60 : 0.40);
    for (final offsetX in [-7.0, 7.0]) {
      final eyeX = eyeCenterX + offsetX;
      canvas.drawLine(
        ui.Offset(eyeX, height * 0.34),
        ui.Offset(eyeX, height * 0.16),
        legPaint,
      );
      canvas.drawCircle(
        ui.Offset(eyeX, height * 0.16),
        5.5,
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
      canvas.drawCircle(
        ui.Offset(eyeX + direction * 2, height * 0.16),
        2.5,
        ui.Paint()..color = const ui.Color(0xFF3E2723),
      );
    }

    // Smile
    final smile = ui.Path()
      ..moveTo(eyeCenterX - 6, height * 0.62)
      ..quadraticBezierTo(
        eyeCenterX,
        height * 0.70,
        eyeCenterX + 6,
        height * 0.62,
      );
    canvas.drawPath(
      smile,
      ui.Paint()
        ..color = const ui.Color(0xFF6D4C41)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = ui.StrokeCap.round,
    );
  }
}

class _FloatingPlatformComponent extends PositionComponent {
  _FloatingPlatformComponent({
    required double x,
    required double topY,
  }) : super(
          position: Vector2(x, topY),
          anchor: Anchor.topCenter,
          priority: 17,
          size: Vector2(120, 20),
        );

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    final width = size.x;
    final height = size.y;

    // Soft shadow below the floating plank
    canvas.drawOval(
      ui.Rect.fromLTWH(width * 0.1, height * 0.9, width * 0.8, height * 0.35),
      ui.Paint()..color = const ui.Color(0x33000000),
    );

    // Wooden plank body
    final plank = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(0, height * 0.3, width, height * 0.7),
      const ui.Radius.circular(10),
    );
    canvas.drawRRect(
      plank,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(0, height * 0.3),
          ui.Offset(0, height),
          const [ui.Color(0xFFBCAAA4), ui.Color(0xFF8D6E63)],
        ),
    );
    canvas.drawRRect(
      plank,
      ui.Paint()
        ..color = const ui.Color(0xFF5D4037)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Grassy top
    final grass = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(0, 0, width, height * 0.42),
      const ui.Radius.circular(10),
    );
    canvas.drawRRect(
      grass,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(0, 0),
          ui.Offset(0, height * 0.42),
          const [ui.Color(0xFF81C784), ui.Color(0xFF43A047)],
        ),
    );

    // Bolts
    final boltPaint = ui.Paint()..color = const ui.Color(0xFF5D4037);
    canvas.drawCircle(ui.Offset(width * 0.12, height * 0.65), 2.5, boltPaint);
    canvas.drawCircle(ui.Offset(width * 0.88, height * 0.65), 2.5, boltPaint);

    // Hanging vines with leaves
    final vinePaint = ui.Paint()
      ..color = const ui.Color(0xFF388E3C)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = ui.StrokeCap.round;
    for (final vineX in [width * 0.2, width * 0.5, width * 0.8]) {
      canvas.drawLine(
        ui.Offset(vineX, height),
        ui.Offset(vineX + 3, height + 12),
        vinePaint,
      );
      canvas.drawCircle(
        ui.Offset(vineX + 3, height + 14),
        3.5,
        ui.Paint()..color = const ui.Color(0xFF66BB6A),
      );
    }
  }
}

class _EnergyPickupComponent extends PositionComponent {
  final bool _onPlatform;
  double _baseY;
  double _clock = 0;
  bool collected = false;

  _EnergyPickupComponent({
    required double x,
    required double groundY,
    bool onPlatform = false,
  })  : _onPlatform = onPlatform,
        _baseY = onPlatform
            ? groundY -
                QalbuKidsAdventureGame.floatingPlatformHeight -
                20
            : groundY - QalbuKidsAdventureGame.energyPickupHeight,
        super(
          position: Vector2(
            x,
            onPlatform
                ? groundY -
                    QalbuKidsAdventureGame.floatingPlatformHeight -
                    20
                : groundY - QalbuKidsAdventureGame.energyPickupHeight,
          ),
          anchor: Anchor.center,
          priority: 18,
          size: Vector2(36, 36),
        );

  ui.Rect get hitBounds => ui.Rect.fromCenter(
        center: ui.Offset(position.x, position.y),
        width: size.x * 0.9,
        height: size.y * 0.9,
      );

  void layoutAt(double groundY) {
    _baseY = _onPlatform
        ? groundY - QalbuKidsAdventureGame.floatingPlatformHeight - 20
        : groundY - QalbuKidsAdventureGame.energyPickupHeight;
    position.y = _baseY;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _clock += dt;
    position.y = _baseY + math.sin(_clock * 3) * 4;
  }

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    final width = size.x;
    final height = size.y;
    final pulse = 0.5 + 0.5 * math.sin(_clock * 3);

    // Glow
    canvas.drawCircle(
      ui.Offset(width / 2, height / 2),
      width * (0.52 + pulse * 0.08),
      ui.Paint()
        ..color = ui.Color(0xFFFFD54F).withValues(alpha: 0.25 + pulse * 0.2),
    );

    // Battery body
    final body = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(width * 0.12, height * 0.28, width * 0.68, height * 0.44),
      const ui.Radius.circular(6),
    );
    canvas.drawRRect(
      body,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(0, height * 0.28),
          ui.Offset(0, height * 0.72),
          const [ui.Color(0xFFFFE082), ui.Color(0xFFFFB300)],
        ),
    );
    canvas.drawRRect(
      body,
      ui.Paint()
        ..color = const ui.Color(0xFF8D5A2B)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Battery cap
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(width * 0.80, height * 0.40, width * 0.10, height * 0.20),
        const ui.Radius.circular(3),
      ),
      ui.Paint()..color = const ui.Color(0xFF8D5A2B),
    );

    // Lightning bolt
    final bolt = ui.Path()
      ..moveTo(width * 0.52, height * 0.30)
      ..lineTo(width * 0.38, height * 0.54)
      ..lineTo(width * 0.48, height * 0.54)
      ..lineTo(width * 0.42, height * 0.72)
      ..lineTo(width * 0.62, height * 0.46)
      ..lineTo(width * 0.51, height * 0.46)
      ..close();
    canvas.drawPath(bolt, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
    canvas.drawPath(
      bolt,
      ui.Paint()
        ..color = const ui.Color(0xFFB7791F)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }
}

class _PlayerEnergyBadge extends PositionComponent {
  _PlayerEnergyBadge()
      : super(
          anchor: Anchor.bottomCenter,
          priority: 31,
        );

  @override
  void update(double dt) {
    super.update(dt);
    final parentPlayer = parent as AdventurePlayer?;
    if (parentPlayer == null) return;
    position = Vector2(parentPlayer.size.x / 2, 4);
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final game = findGame() as QalbuKidsAdventureGame?;
    final energy = game?.energy ?? 0;
    final text = '⚡ $energy';
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: ui.Color(0xFFFFD54F),
          fontSize: 12,
          fontWeight: ui.FontWeight.w900,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    );
    tp.layout();
    final rect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromCenter(
        center: ui.Offset(0, 0),
        width: tp.width + 12,
        height: tp.height + 6,
      ),
      const ui.Radius.circular(12),
    );
    canvas.drawRRect(rect, ui.Paint()..color = const ui.Color(0xA6000000));
    tp.paint(canvas, ui.Offset(-tp.width / 2, -tp.height / 2));
  }
}

class AdventurePlayer extends SpriteAnimationComponent {
  double groundY;
  late final SpriteAnimation _idleAnimation;
  late final SpriteAnimation _walkAnimation;
  bool _facingRight = true;

  AdventurePlayer({
    required SpriteAnimation idleAnimation,
    required SpriteAnimation walkAnimation,
    required super.position,
    required this.groundY,
  })  : _idleAnimation = idleAnimation,
        _walkAnimation = walkAnimation,
        super(
          animation: idleAnimation,
          playing: false,
          size: Vector2.zero(),
          anchor: Anchor.bottomCenter,
          priority: 30,
        );

  void setMovementState(PlayerState state) {
    final walking = state == PlayerState.walk;
    animation = walking ? _walkAnimation : _idleAnimation;
    playing = walking;
  }

  void faceDirection(int direction) {
    final facingRight = direction >= 0;
    if (facingRight == _facingRight) return;
    flipHorizontallyAroundCenter();
    _facingRight = facingRight;
  }

  void setWalkBob(double amount) {
    scale.y = 1 - amount.clamp(0.0, 0.02).toDouble();
  }

  void resizeToHeight(double height, {required double aspectRatio}) {
    size.setValues(height * aspectRatio, height);
  }
}

enum TreasureChestState { closed, opened }

class TreasureChestComponent extends PositionComponent {
  final List<Map<String, dynamic>> questions;
  final double heightRatio;
  double heightAboveGround;
  final double phase;
  Vector2 basePosition;
  TreasureChestState _state = TreasureChestState.closed;
  double _clock = 0;

  TreasureChestComponent({
    required this.questions,
    required Vector2 basePosition,
    required this.heightRatio,
    required this.heightAboveGround,
    required this.phase,
    required super.size,
  })  : basePosition = basePosition.clone(),
        super(
          position: basePosition.clone(),
          anchor: Anchor.bottomCenter,
          priority: 15,
        );

  TreasureChestState get state => _state;
  bool get isOpened => _state == TreasureChestState.opened;
  bool get isFloating => heightRatio > 0;

  void open() {
    _state = TreasureChestState.opened;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _clock += dt;
  }

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;

    final width = size.x;
    final height = size.y;
    final glow = (math.sin(_clock * 3.4 + phase) + 1) / 2;
    canvas.save();

    // Lentera Ilmu glow background
    canvas.drawCircle(
      ui.Offset(width / 2, height * 0.5),
      width * (0.42 + glow * 0.08),
      ui.Paint()
        ..color = const ui.Color(0xFFFFE082)
            .withAlpha((60 + glow * 40).round()),
    );

    // Gulungan (scroll) body
    final scrollRect = ui.Rect.fromLTWH(
      width * 0.15,
      height * 0.28,
      width * 0.70,
      height * 0.44,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        scrollRect,
        ui.Radius.circular(height * 0.08),
      ),
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(scrollRect.left, scrollRect.top),
          ui.Offset(scrollRect.right, scrollRect.bottom),
          const [ui.Color(0xFFFFF3E0), ui.Color(0xFFFFE0B2)],
        ),
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        scrollRect,
        ui.Radius.circular(height * 0.08),
      ),
      ui.Paint()
        ..color = const ui.Color(0xFF8D6E63)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Wooden rollers (top and bottom of scroll)
    final rollerPaint = ui.Paint()..color = const ui.Color(0xFF795548);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          width * 0.10,
          height * 0.22,
          width * 0.80,
          height * 0.06,
        ),
        ui.Radius.circular(height * 0.03),
      ),
      rollerPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          width * 0.10,
          height * 0.72,
          width * 0.80,
          height * 0.06,
        ),
        ui.Radius.circular(height * 0.03),
      ),
      rollerPaint,
    );

    // Ribbon tying the scroll
    final ribbonPaint = ui.Paint()..color = const ui.Color(0xFFD32F2F);
    canvas.drawRect(
      ui.Rect.fromLTWH(
        width * 0.46,
        height * 0.30,
        width * 0.08,
        height * 0.40,
      ),
      ribbonPaint,
    );

    // Ilmu book icon
    final iconPaint = ui.Paint()..color = const ui.Color(0xFF1976D2);
    final iconSize = height * 0.14;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          width / 2 - iconSize / 2,
          height / 2 - iconSize / 2,
          iconSize,
          iconSize,
        ),
        ui.Radius.circular(iconSize * 0.2),
      ),
      iconPaint,
    );

    _drawSparkle(
      canvas,
      ui.Offset(width * 0.82, height * 0.22 + glow * height * 0.04),
      height * (0.055 + glow * 0.015),
      _clock * 0.4,
      ui.Paint()..color = const ui.Color(0xFFFFF8D6),
    );
    canvas.restore();
  }
}

enum ObstacleKind { gardenRock, thornyBush, rollingLantern }

class ObstacleComponent extends PositionComponent {
  final ObstacleKind kind;
  final double patrolRange;
  final double speed;
  final double phase;
  Vector2 basePosition;
  double _clock = 0;
  double _roll = 0;

  ObstacleComponent({
    required this.kind,
    required Vector2 basePosition,
    required this.patrolRange,
    required this.speed,
    required this.phase,
    required super.size,
  })  : basePosition = basePosition.clone(),
        super(
          position: Vector2(
            basePosition.x + math.sin(phase) * patrolRange,
            basePosition.y,
          ),
          anchor: Anchor.bottomCenter,
          priority: 21,
        );

  bool get isMoving => kind == ObstacleKind.rollingLantern;

  ui.Rect get hitBounds => ui.Rect.fromLTWH(
        position.x - size.x * 0.32,
        position.y - size.y * 0.78,
        size.x * 0.64,
        size.y * 0.72,
      );

  @override
  void update(double dt) {
    super.update(dt);
    _clock += dt;
    if (!isMoving || patrolRange <= 0) return;

    final previousX = position.x;
    position.x =
        basePosition.x + math.sin(_clock * speed + phase) * patrolRange;
    _roll += (position.x - previousX) / math.max(size.x * 0.42, 1);
  }

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;

    canvas.save();
    if (!isMoving) {
      canvas.drawOval(
        ui.Rect.fromLTWH(
          size.x * 0.08,
          size.y * 0.86,
          size.x * 0.84,
          size.y * 0.16,
        ),
        ui.Paint()..color = const ui.Color(0x553B2A16),
      );
    }

    switch (kind) {
      case ObstacleKind.gardenRock:
        _renderGardenRock(canvas);
        break;
      case ObstacleKind.thornyBush:
        _renderThornyBush(canvas);
        break;
      case ObstacleKind.rollingLantern:
        _renderRollingLantern(canvas);
        break;
    }
    canvas.restore();
  }

  void _renderGardenRock(ui.Canvas canvas) {
    final width = size.x;
    final height = size.y;
    final rock = ui.Path()
      ..moveTo(width * 0.08, height * 0.84)
      ..quadraticBezierTo(
          width * 0.02, height * 0.58, width * 0.24, height * 0.42)
      ..quadraticBezierTo(
          width * 0.38, height * 0.12, width * 0.60, height * 0.18)
      ..quadraticBezierTo(
          width * 0.88, height * 0.24, width * 0.94, height * 0.62)
      ..quadraticBezierTo(
          width * 0.98, height * 0.86, width * 0.82, height * 0.90)
      ..close();
    canvas.drawPath(
      rock,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(width * 0.2, height * 0.16),
          ui.Offset(width * 0.8, height * 0.92),
          const [ui.Color(0xFFB8C2B4), ui.Color(0xFF778477)],
        ),
    );
    canvas.drawPath(
      rock,
      ui.Paint()
        ..color = const ui.Color(0xFF59665A)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawOval(
      ui.Rect.fromLTWH(
          width * 0.12, height * 0.72, width * 0.52, height * 0.18),
      ui.Paint()..color = const ui.Color(0xFF6F9B58),
    );
    canvas.drawCircle(
      ui.Offset(width * 0.36, height * 0.40),
      width * 0.055,
      ui.Paint()..color = const ui.Color(0xFFD7DFD2),
    );
    canvas.drawCircle(
      ui.Offset(width * 0.70, height * 0.57),
      width * 0.035,
      ui.Paint()..color = const ui.Color(0xFF657166),
    );
  }

  void _renderThornyBush(ui.Canvas canvas) {
    final width = size.x;
    final height = size.y;
    final leafPaint = ui.Paint()..color = const ui.Color(0xFF4F8F4B);
    final lightLeafPaint = ui.Paint()..color = const ui.Color(0xFF73B85D);
    for (final center in [
      ui.Offset(width * 0.28, height * 0.62),
      ui.Offset(width * 0.50, height * 0.48),
      ui.Offset(width * 0.72, height * 0.64),
    ]) {
      canvas.drawCircle(center, height * 0.30, leafPaint);
      canvas.drawCircle(
        center + ui.Offset(-width * 0.05, -height * 0.08),
        height * 0.18,
        lightLeafPaint,
      );
    }

    final thornPaint = ui.Paint()..color = const ui.Color(0xFFD8E68B);
    for (final x in [0.20, 0.40, 0.60, 0.80]) {
      final thorn = ui.Path()
        ..moveTo(width * x, height * 0.44)
        ..lineTo(width * (x + 0.045), height * 0.20)
        ..lineTo(width * (x + 0.09), height * 0.46)
        ..close();
      canvas.drawPath(thorn, thornPaint);
    }

    for (final flower in [
      ui.Offset(width * 0.30, height * 0.36),
      ui.Offset(width * 0.68, height * 0.40),
    ]) {
      canvas.drawCircle(flower, height * 0.065,
          ui.Paint()..color = const ui.Color(0xFFFFD1DC));
      canvas.drawCircle(flower, height * 0.025,
          ui.Paint()..color = const ui.Color(0xFFFFC857));
    }
  }

  void _renderRollingLantern(ui.Canvas canvas) {
    final width = size.x;
    final height = size.y;
    final center = ui.Offset(width / 2, height / 2);
    final radius = width * 0.40;
    final glow = (math.sin(_clock * 3 + phase) + 1) / 2;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(_roll);
    canvas.drawCircle(
      ui.Offset.zero,
      radius * (1.22 + glow * 0.08),
      ui.Paint()
        ..color =
            const ui.Color(0xFFFFD54F).withAlpha(28 + (glow * 22).round()),
    );
    canvas.drawCircle(
      ui.Offset.zero,
      radius + 2,
      ui.Paint()..color = const ui.Color(0xFF9A6416),
    );
    canvas.drawCircle(
      ui.Offset.zero,
      radius,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          ui.Offset(-radius * 0.35, -radius * 0.40),
          radius * 1.35,
          const [
            ui.Color(0xFFFFF3B0),
            ui.Color(0xFFFFC857),
            ui.Color(0xFFE89B2E),
          ],
          const [0, 0.58, 1],
        ),
    );
    canvas.drawCircle(
      ui.Offset.zero,
      radius * 0.78,
      ui.Paint()
        ..color = const ui.Color(0xFFA86B1D)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final ribPaint = ui.Paint()
      ..color = const ui.Color(0xFFB77A24)
      ..strokeWidth = 2;
    canvas.drawLine(
      ui.Offset(-radius * 0.72, 0),
      ui.Offset(radius * 0.72, 0),
      ribPaint,
    );
    canvas.drawLine(
      ui.Offset(0, -radius * 0.72),
      ui.Offset(0, radius * 0.72),
      ribPaint,
    );
    canvas.drawPath(
      _starPath(radius * 0.34, radius * 0.15, 5),
      ui.Paint()..color = const ui.Color(0xFFFFF7D6),
    );
    canvas.restore();
  }
}

class CoinComponent extends PositionComponent {
  final double heightRatio;
  double heightAboveGround;
  final double phase;
  Vector2 basePosition;
  double _clock = 0;
  bool _collected = false;

  CoinComponent({
    required Vector2 basePosition,
    required this.heightRatio,
    required this.heightAboveGround,
    required this.phase,
    required super.size,
  })  : basePosition = basePosition.clone(),
        super(
          position: basePosition.clone(),
          anchor: Anchor.center,
          priority: 12,
        );

  bool get isCollected => _collected;

  @override
  void update(double dt) {
    super.update(dt);
    if (_collected) return;

    _clock += dt;
    position.y = basePosition.y + math.sin(_clock * 3.2 + phase) * 4;
    final pulse = 1 + math.sin(_clock * 4.5 + phase) * 0.045;
    scale.setAll(pulse);
  }

  void collect() {
    if (_collected) return;
    _collected = true;
    parent?.add(
      CoinCollectionEffect(
        position: position.clone(),
        size: Vector2(size.x * 3, size.y * 3),
      ),
    );
    removeFromParent();
  }

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;

    final center = ui.Offset(size.x / 2, size.y / 2);
    final radius = size.x * 0.40;
    final shimmer = (math.sin(_clock * 5 + phase) + 1) / 2;
    canvas.save();
    canvas.translate(center.dx, center.dy);

    canvas.drawCircle(
      ui.Offset.zero,
      radius * 1.32,
      ui.Paint()
        ..color =
            const ui.Color(0xFFFFD54F).withAlpha(35 + (shimmer * 35).round()),
    );
    canvas.drawCircle(
      ui.Offset.zero,
      radius + 2.5,
      ui.Paint()..color = const ui.Color(0xFFB86F00),
    );
    canvas.drawCircle(
      ui.Offset.zero,
      radius,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          ui.Offset(-radius * 0.35, -radius * 0.40),
          radius * 1.30,
          const [
            ui.Color(0xFFFFF6B0),
            ui.Color(0xFFFFD54F),
            ui.Color(0xFFF2A900),
          ],
          const [0, 0.58, 1],
        ),
    );
    canvas.drawCircle(
      ui.Offset.zero,
      radius * 0.76,
      ui.Paint()
        ..color = const ui.Color(0xFFFFE98A)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawPath(
      _starPath(radius * 0.46, radius * 0.21, 5),
      ui.Paint()..color = const ui.Color(0xFFC47B00),
    );
    canvas.drawPath(
      _starPath(radius * 0.46, radius * 0.21, 5),
      ui.Paint()
        ..color = const ui.Color(0xFFFFE59A)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawArc(
      ui.Rect.fromCircle(center: ui.Offset.zero, radius: radius * 0.84),
      -math.pi * 0.88,
      math.pi * 0.34,
      false,
      ui.Paint()
        ..color = const ui.Color(0xFFFFFDE0)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = ui.StrokeCap.round,
    );
    _drawSparkle(
      canvas,
      ui.Offset(radius * 0.62, -radius * 0.66),
      size.x * (0.075 + shimmer * 0.025),
      shimmer * 0.5,
      ui.Paint()..color = const ui.Color(0xFFFFFFFF),
    );
    _drawSparkle(
      canvas,
      ui.Offset(-radius * 0.62, radius * 0.48),
      size.x * (0.040 + shimmer * 0.015),
      -shimmer * 0.4,
      ui.Paint()..color = const ui.Color(0xFFFFF8D6),
    );
    canvas.restore();
  }
}

class CoinCollectionEffect extends PositionComponent {
  static const double duration = 0.45;
  final List<_CoinSpark> _sparks = [];
  double _elapsed = 0;

  CoinCollectionEffect({
    required super.position,
    required super.size,
  }) : super(anchor: Anchor.center, priority: 35) {
    for (var i = 0; i < 10; i++) {
      _sparks.add(
        _CoinSpark(
          angle: math.pi * 2 * i / 10,
          distance: size.x * (0.34 + (i % 3) * 0.035),
          radius: size.x * (i.isEven ? 0.052 : 0.034),
          delay: i * 0.006,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= duration) removeFromParent();
  }

  @override
  void render(ui.Canvas canvas) {
    final center = ui.Offset(size.x / 2, size.y / 2);
    final progress = (_elapsed / duration).clamp(0.0, 1.0);
    final opacity = 1 - progress;
    canvas.save();
    canvas.translate(center.dx, center.dy);

    canvas.drawCircle(
      ui.Offset.zero,
      size.x * (0.10 + progress * 0.24),
      ui.Paint()
        ..color = const ui.Color(0xFFFFE082).withAlpha((180 * opacity).round())
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.5 * opacity + 0.5,
    );
    for (final spark in _sparks) {
      final localProgress =
          ((progress - spark.delay) / (1 - spark.delay)).clamp(0.0, 1.0);
      if (localProgress <= 0) continue;
      final travel = 1 - math.pow(1 - localProgress, 2).toDouble();
      final sparkOpacity = opacity * (1 - localProgress * 0.35);
      _drawSparkle(
        canvas,
        ui.Offset(
          math.cos(spark.angle) * spark.distance * travel,
          math.sin(spark.angle) * spark.distance * travel,
        ),
        spark.radius * (1 - localProgress * 0.25),
        spark.angle + progress,
        ui.Paint()
          ..color = const ui.Color(0xFFFFD54F)
              .withAlpha((255 * sparkOpacity).round()),
      );
    }
    canvas.restore();
  }
}

class _CoinSpark {
  final double angle;
  final double distance;
  final double radius;
  final double delay;

  const _CoinSpark({
    required this.angle,
    required this.distance,
    required this.radius,
    required this.delay,
  });
}

ui.Path _starPath(double outerRadius, double innerRadius, int points) {
  final path = ui.Path();
  for (var i = 0; i < points * 2; i++) {
    final angle = -math.pi / 2 + i * math.pi / points;
    final radius = i.isEven ? outerRadius : innerRadius;
    final point = ui.Offset(math.cos(angle) * radius, math.sin(angle) * radius);
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  path.close();
  return path;
}

void _drawSparkle(
  ui.Canvas canvas,
  ui.Offset center,
  double radius,
  double rotation,
  ui.Paint paint,
) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(rotation);
  canvas.drawPath(_starPath(radius, radius * 0.22, 4), paint);
  canvas.restore();
}

enum GateTreasureChestState { closed, open, glowing }

class GateTreasureChestComponent extends PositionComponent {
  GateState gateState;
  GateTreasureChestState _state = GateTreasureChestState.closed;
  double _clock = 0;
  double _glowPhase = 0;

  GateTreasureChestComponent({
    required this.gateState,
    required super.position,
    required super.size,
  }) : super(anchor: Anchor.bottomCenter, priority: 18);

  @override
  void update(double dt) {
    super.update(dt);
    _clock += dt;
    _glowPhase += dt * 2;

    // Update state based on gateState
    switch (gateState) {
      case GateState.locked:
      case GateState.ustadzQuiz:
        _state = GateTreasureChestState.closed;
        break;
      case GateState.hasKey:
      case GateState.gatePuzzle:
        _state = GateTreasureChestState.open;
        break;
      case GateState.unlocked:
        _state = GateTreasureChestState.glowing;
        break;
    }
  }

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;

    final width = size.x;
    final height = size.y;
    final isOpen = _state != GateTreasureChestState.closed;
    final isGlowing = _state == GateTreasureChestState.glowing;

    canvas.save();
    canvas.translate(width / 2, height);

    // Chest body
    final chestRect = ui.Rect.fromLTWH(
      -width * 0.45,
      -height * 0.95,
      width * 0.9,
      height * 0.9,
    );

    // Shadow
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        chestRect.shift(ui.Offset(0, height * 0.03)),
        ui.Radius.circular(height * 0.06),
      ),
      ui.Paint()..color = const ui.Color(0x66000000),
    );

    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(chestRect, ui.Radius.circular(height * 0.06)),
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(chestRect.left, chestRect.top),
          ui.Offset(chestRect.right, chestRect.bottom),
          isOpen
              ? const [
                  ui.Color(0xFFF5D76E),
                  ui.Color(0xFFD4A843),
                  ui.Color(0xFFB8860B),
                ]
              : const [
                  ui.Color(0xFFA06B3D),
                  ui.Color(0xFF8B5A2B),
                  ui.Color(0xFF6B4226),
                ],
          const [0.0, 0.5, 1.0],
        ),
    );

    // Chest border
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(chestRect, ui.Radius.circular(height * 0.06)),
      ui.Paint()
        ..color = isOpen
            ? const ui.Color(0xFFB8860B)
            : const ui.Color(0xFF5D3A1A)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Metal reinforcements (vertical bands)
    final bandPaint = ui.Paint()
      ..color = isOpen
          ? const ui.Color(0xFFFFD700)
          : const ui.Color(0xFFC0C0C0)
      ..strokeWidth = 3;

    for (var i = 0; i < 3; i++) {
      final x = chestRect.left + chestRect.width * (i + 1) / 4;
      canvas.drawLine(
        ui.Offset(x, chestRect.top + height * 0.15),
        ui.Offset(x, chestRect.bottom - height * 0.1),
        bandPaint,
      );
    }

    // Horizontal band
    canvas.drawLine(
      ui.Offset(chestRect.left + width * 0.1, chestRect.top + height * 0.35),
      ui.Offset(chestRect.right - width * 0.1, chestRect.top + height * 0.35),
      bandPaint,
    );

    // Lock/Keyhole area
    final lockCenterY = chestRect.top + height * 0.55;
    if (!isOpen) {
      // Draw lock
      final lockRect = ui.Rect.fromLTWH(
        -width * 0.12,
        lockCenterY - height * 0.12,
        width * 0.24,
        height * 0.24,
      );
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(lockRect, ui.Radius.circular(width * 0.04)),
        ui.Paint()..color = const ui.Color(0xFF4A4A4A),
      );
      // Keyhole
      canvas.drawCircle(
        ui.Offset(0, lockCenterY),
        width * 0.025,
        ui.Paint()..color = const ui.Color(0xFF1A1A1A),
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(
          -width * 0.015,
          lockCenterY,
          width * 0.03,
          height * 0.06,
        ),
        ui.Paint()..color = const ui.Color(0xFF1A1A1A),
      );
    } else {
      // Draw open lid - slightly lifted
      final lidRect = ui.Rect.fromLTWH(
        chestRect.left + width * 0.05,
        chestRect.top - height * 0.15,
        chestRect.width * 0.9,
        height * 0.25,
      );
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(lidRect, ui.Radius.circular(height * 0.04)),
        ui.Paint()
          ..shader = ui.Gradient.linear(
            ui.Offset(lidRect.left, lidRect.top),
            ui.Offset(lidRect.right, lidRect.bottom),
            [
              const ui.Color(0xFFF5D76E),
              const ui.Color(0xFFD4A843),
            ],
          ),
      );
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(lidRect, ui.Radius.circular(height * 0.04)),
        ui.Paint()
          ..color = const ui.Color(0xFFB8860B)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // Glowing effect when open/glowing
      final glow = (math.sin(_glowPhase) + 1) / 2;
      final glowIntensity = isGlowing ? 0.6 + glow * 0.4 : 0.3 + glow * 0.2;

      // Inner glow from chest
      canvas.drawCircle(
        ui.Offset(0, chestRect.top + height * 0.3),
        width * (0.35 + glow * 0.1),
        ui.Paint()
          ..color = const ui.Color(0xFFFFF8D6)
              .withAlpha((80 * glowIntensity).round()),
      );

      // Sparkles
      for (var i = 0; i < 5; i++) {
        final angle = _clock * 0.8 + i * math.pi * 2 / 5;
        final r = width * (0.25 + glow * 0.15);
        final sparkleX = math.cos(angle) * r;
        final sparkleY = chestRect.top + height * 0.3 + math.sin(angle) * r * 0.5;
        _drawSparkle(
          canvas,
          ui.Offset(sparkleX, sparkleY),
          width * (0.035 + glow * 0.015),
          _clock * 1.5,
          ui.Paint()..color = const ui.Color(0xFFFFFFFF),
        );
      }

      // Key icon floating above chest when hasKey
      if (_state == GateTreasureChestState.open) {
        final keyFloat = math.sin(_clock * 2.5) * height * 0.03;
        _drawKeyIcon(canvas, ui.Offset(0, chestRect.top - height * 0.25 + keyFloat), width * 0.28);
      }
    }

    canvas.restore();
  }

  void _drawKeyIcon(ui.Canvas canvas, ui.Offset center, double size) {
    final keyPaint = ui.Paint()
      ..shader = ui.Gradient.radial(
        center,
        size * 0.7,
        const [ui.Color(0xFFFFF3B0), ui.Color(0xFFFFD700), ui.Color(0xFFFFA500)],
        const [0, 0.5, 1],
      );

    // Key bow (top circle)
    canvas.drawCircle(
      ui.Offset(center.dx, center.dy - size * 0.15),
      size * 0.12,
      keyPaint,
    );
    canvas.drawCircle(
      ui.Offset(center.dx, center.dy - size * 0.15),
      size * 0.12,
      ui.Paint()
        ..color = const ui.Color(0xFFB8860B)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Key hole in bow
    canvas.drawCircle(
      ui.Offset(center.dx, center.dy - size * 0.15),
      size * 0.04,
      ui.Paint()..color = const ui.Color(0xFF8B5A2B),
    );

    // Key shaft
    final shaftRect = ui.Rect.fromLTWH(
      center.dx - size * 0.035,
      center.dy - size * 0.03,
      size * 0.07,
      size * 0.55,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(shaftRect, ui.Radius.circular(size * 0.02)),
      keyPaint,
    );

    // Key teeth
    final tooth1 = ui.Rect.fromLTWH(
      center.dx + size * 0.035,
      center.dy + size * 0.35,
      size * 0.12,
      size * 0.06,
    );
    final tooth2 = ui.Rect.fromLTWH(
      center.dx + size * 0.035,
      center.dy + size * 0.46,
      size * 0.08,
      size * 0.06,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(tooth1, ui.Radius.circular(size * 0.01)),
      keyPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(tooth2, ui.Radius.circular(size * 0.01)),
      keyPaint,
    );

    // Sparkle on key
    final sparkleGlow = (math.sin(_clock * 4) + 1) / 2;
    _drawSparkle(
      canvas,
      ui.Offset(center.dx + size * 0.08, center.dy - size * 0.1),
      size * 0.05,
      _clock * 2,
      ui.Paint()..color = const ui.Color(0xFFFFFFFF).withAlpha((180 * sparkleGlow).round()),
    );
  }
}

class FloatingKeyIconComponent extends PositionComponent {
  final GateState gateState;
  final Vector2 playerPosition;
  double _clock = 0;
  double _floatOffset = 0;

  FloatingKeyIconComponent({
    required this.gateState,
    required this.playerPosition,
    required super.position,
    required super.size,
  }) : super(anchor: Anchor.center, priority: 30);

  @override
  void update(double dt) {
    super.update(dt);
    _clock += dt;
    _floatOffset = math.sin(_clock * 2) * 8;

    // Only visible when gateState == hasKey
    if (gateState == GateState.hasKey) {
      // Follow player with offset above head
      position.setFrom(playerPosition);
      position.y -= size.y * 0.8 + _floatOffset;
    }
  }

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    if (gateState != GateState.hasKey) return;

    final center = ui.Offset(size.x / 2, size.y / 2);
    final keySize = size.x * 0.6;
    final pulse = 1 + math.sin(_clock * 3) * 0.1;
    final rotation = math.sin(_clock * 1.5) * 0.15;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(pulse, pulse);
    canvas.rotate(rotation);

    // Glow behind key
    final glow = (math.sin(_clock * 4) + 1) / 2;
    canvas.drawCircle(
      ui.Offset.zero,
      keySize * (0.7 + glow * 0.2),
      ui.Paint()
        ..color = const ui.Color(0xFFFFF3B0).withAlpha((40 + glow * 30).round()),
    );

    // Key body
    final keyPaint = ui.Paint()
      ..shader = ui.Gradient.radial(
        ui.Offset.zero,
        keySize,
        const [ui.Color(0xFFFFFFFF), ui.Color(0xFFFFF3B0), ui.Color(0xFFFFD700), ui.Color(0xFFFFA500)],
        const [0, 0.3, 0.7, 1],
      );

    // Key bow (top circle)
    canvas.drawCircle(
      ui.Offset(0, -keySize * 0.15),
      keySize * 0.18,
      keyPaint,
    );
    canvas.drawCircle(
      ui.Offset(0, -keySize * 0.15),
      keySize * 0.18,
      ui.Paint()
        ..color = const ui.Color(0xFFB8860B)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    // Key hole in bow
    canvas.drawCircle(
      ui.Offset(0, -keySize * 0.15),
      keySize * 0.06,
      ui.Paint()..color = const ui.Color(0xFF8B5A2B),
    );

    // Key shaft
    final shaftRect = ui.Rect.fromLTWH(
      -keySize * 0.05,
      -keySize * 0.03,
      keySize * 0.1,
      keySize * 0.7,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(shaftRect, ui.Radius.circular(keySize * 0.03)),
      keyPaint,
    );

    // Key teeth
    final tooth1 = ui.Rect.fromLTWH(
      keySize * 0.05,
      keySize * 0.45,
      keySize * 0.18,
      keySize * 0.08,
    );
    final tooth2 = ui.Rect.fromLTWH(
      keySize * 0.05,
      keySize * 0.58,
      keySize * 0.12,
      keySize * 0.08,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(tooth1, ui.Radius.circular(keySize * 0.015)),
      keyPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(tooth2, ui.Radius.circular(keySize * 0.015)),
      keyPaint,
    );

    // Sparkle trail
    for (var i = 0; i < 3; i++) {
      final trailAngle = _clock * 2 + i * math.pi * 2 / 3;
      final trailR = keySize * (0.5 + i * 0.15);
      _drawSparkle(
        canvas,
        ui.Offset(math.cos(trailAngle) * trailR, math.sin(trailAngle) * trailR * 0.6),
        keySize * (0.04 - i * 0.01),
        _clock * 2.5,
        ui.Paint()
          ..color = const ui.Color(0xFFFFFFFF).withAlpha((200 - i * 50).round()),
      );
    }

    canvas.restore();
  }
}

class AdventureGate extends SpriteComponent {
  AdventureGate({
    required super.sprite,
    required super.position,
  }) : super(
          size: Vector2.zero(),
          anchor: Anchor.bottomCenter,
          priority: 10,
        );

  void resizeToHeight(double height, {required double aspectRatio}) {
    size.setValues(height * aspectRatio, height);
  }
}

class AdventureGuardian extends SpriteComponent {
  AdventureGuardian({
    required super.sprite,
    required super.position,
  }) : super(
          size: Vector2.zero(),
          anchor: Anchor.bottomCenter,
          scale: Vector2(-1, 1),
          priority: 20,
        );

  void resizeToHeight(double height, {required double aspectRatio}) {
    size.setValues(height * aspectRatio, height);
  }
}

class AdventureBackgroundTile extends SpriteComponent {
  final int tileIndex;
  final double seamBlendWidth;

  AdventureBackgroundTile({
    required this.tileIndex,
    required super.sprite,
    required super.position,
    required super.size,
    required super.anchor,
    required super.scale,
    required super.priority,
    this.seamBlendWidth = 0,
  });

  bool get isMirrored => scale.x < 0;
  double get visualLeft => position.x - (isMirrored ? size.x : 0);
  double get visualRight => visualLeft + size.x;

  @override
  void render(ui.Canvas canvas) {
    if (tileIndex == 0 || seamBlendWidth <= 0) {
      super.render(canvas);
      return;
    }

    final bounds = ui.Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.saveLayer(bounds, ui.Paint());
    super.render(canvas);
    final fade = ui.Paint()
      ..blendMode = ui.BlendMode.dstIn
      ..shader = ui.Gradient.linear(
        ui.Offset.zero,
        ui.Offset(seamBlendWidth, 0),
        const [ui.Color(0x00000000), ui.Color(0xFF000000)],
      );
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, seamBlendWidth, size.y),
      fade,
    );
    canvas.restore();
  }
}

class AdventureSkyParallaxLayer extends ParallaxLayer {
  AdventureSkyParallaxLayer(
    super.parallaxRenderer, {
    required super.velocityMultiplier,
  });
}

class AdventureBackdropWash extends PositionComponent {
  AdventureBackdropWash() : super(priority: 1);

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size.setFrom(size);
  }

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    final paint = ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset.zero,
        ui.Offset(0, size.y),
        const [
          ui.Color(0x66EAF2F4),
          ui.Color(0x40F7F3EA),
        ],
      );
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, size.x, size.y),
      paint,
    );
  }
}

class AdventureCloud extends PositionComponent {
  final double driftSpeed;
  final double parallaxFactor;

  AdventureCloud({
    required super.position,
    required super.size,
    required this.driftSpeed,
    required this.parallaxFactor,
  }) : super(priority: -6);

  @override
  void update(double dt) {
    super.update(dt);
    position.x -= driftSpeed * dt;
  }

  @override
  void render(ui.Canvas canvas) {
    final paint = ui.Paint()
      ..color = const ui.Color(0xFFFFFFFF).withAlpha(145)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 7);
    final width = size.x;
    final height = size.y;
    canvas.drawOval(
      ui.Rect.fromLTWH(0, height * 0.34, width, height * 0.52),
      paint,
    );
    canvas.drawCircle(
      ui.Offset(width * 0.28, height * 0.38),
      height * 0.30,
      paint,
    );
    canvas.drawCircle(
      ui.Offset(width * 0.50, height * 0.27),
      height * 0.42,
      paint,
    );
    canvas.drawCircle(
      ui.Offset(width * 0.73, height * 0.40),
      height * 0.29,
      paint,
    );
  }
}
class _ObstacleRockComponent extends PositionComponent {
  _ObstacleRockComponent({required super.position})
      : super(anchor: Anchor.topCenter, priority: 21, size: Vector2(72, 60));

  ui.Rect get hitBounds => ui.Rect.fromLTWH(
        position.x -
            size.x / 2 +
            QalbuKidsAdventureGame.rockHitboxHorizontalMargin,
        position.y +
            size.y -
            QalbuKidsAdventureGame.rockGroundSink -
            QalbuKidsAdventureGame.rockHitboxMaxHeight,
        size.x - QalbuKidsAdventureGame.rockHitboxHorizontalMargin * 2,
        QalbuKidsAdventureGame.rockHitboxMaxHeight,
      );

  @override
  void render(ui.Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    final width = size.x;
    final height = size.y;

    // Dark base shadow grounding the rock on the road surface.
    canvas.drawOval(
      ui.Rect.fromLTWH(
        width * 0.04,
        height * 0.80,
        width * 0.92,
        height * 0.18,
      ),
      ui.Paint()..color = const ui.Color(0x66000000),
    );

    final rock = ui.Path()
      ..moveTo(width * 0.08, height * 0.92)
      ..quadraticBezierTo(width * 0.02, height * 0.55, width * 0.22, height * 0.38)
      ..quadraticBezierTo(width * 0.38, height * 0.08, width * 0.62, height * 0.16)
      ..quadraticBezierTo(width * 0.92, height * 0.28, width * 0.94, height * 0.62)
      ..quadraticBezierTo(width * 0.96, height * 0.84, width * 0.84, height * 0.92)
      ..close();
    canvas.drawPath(
      rock,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(width * 0.15, height * 0.05),
          ui.Offset(width * 0.85, height * 0.95),
          const [ui.Color(0xFFA89173), ui.Color(0xFF6E5B43)],
        ),
    );
    // Crisp cartoon outline.
    canvas.drawPath(
      rock,
      ui.Paint()
        ..color = const ui.Color(0xFF3D2817)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // Top-left highlight facet.
    final highlight = ui.Path()
      ..moveTo(width * 0.24, height * 0.42)
      ..quadraticBezierTo(width * 0.38, height * 0.14, width * 0.58, height * 0.20)
      ..quadraticBezierTo(width * 0.46, height * 0.36, width * 0.30, height * 0.48)
      ..close();
    canvas.drawPath(
      highlight,
      ui.Paint()..color = const ui.Color(0x33FFFFFF),
    );
    // Cracks / facet lines.
    final crackPaint = ui.Paint()
      ..color = const ui.Color(0x553D2817)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawLine(
      ui.Offset(width * 0.30, height * 0.48),
      ui.Offset(width * 0.42, height * 0.72),
      crackPaint,
    );
    canvas.drawLine(
      ui.Offset(width * 0.42, height * 0.72),
      ui.Offset(width * 0.62, height * 0.80),
      crackPaint,
    );
    canvas.drawLine(
      ui.Offset(width * 0.64, height * 0.30),
      ui.Offset(width * 0.68, height * 0.55),
      crackPaint,
    );
    // Speckles.
    canvas.drawCircle(
      ui.Offset(width * 0.36, height * 0.38),
      width * 0.045,
      ui.Paint()..color = const ui.Color(0xFFD8C9A8),
    );
    canvas.drawCircle(
      ui.Offset(width * 0.72, height * 0.62),
      width * 0.04,
      ui.Paint()..color = const ui.Color(0xFF57452F),
    );
    canvas.drawCircle(
      ui.Offset(width * 0.55, height * 0.80),
      width * 0.035,
      ui.Paint()..color = const ui.Color(0xFFD8C9A8),
    );
    // Moss patch at the base.
    canvas.drawOval(
      ui.Rect.fromLTWH(
        width * 0.10,
        height * 0.74,
        width * 0.34,
        height * 0.16,
      ),
      ui.Paint()..color = const ui.Color(0xFF6F9B58),
    );
  }
}
