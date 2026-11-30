extends Node2D

signal waveStarted(waveNumber: int)
signal waveCleared(waveNumber: int)
signal cleanupPhaseStarted(waveNumber: int)

@export var enemyUnitScene: PackedScene
@export var arrowRainScene: PackedScene
@export var waveConfigs: Array[WaveConfig] = []

@export_group("Default Monster Pool (Auto Wave)")
@export var gruntEnemyData: EnemyData
@export var rusherEnemyData: EnemyData
@export var bruteEnemyData: EnemyData
@export var rangedEnemyData: EnemyData

@export_group("Map & Camera Settings")
@export var mapWidth: float = 3600.0
@export var rallyLineX: float = 950.0
@export var cameraScrollSpeed: float = 950.0
@export var edgeScrollMargin: float = 55.0
@export var enableEdgeScroll: bool = true

@export_group("Castle Skill - Arrow Rain")
@export var arrowRainCooldownMax: float = 15.0
@export var arrowRainMinX: float = 240.0

@export_group("Wave Timing & Transition")
@export var postWaveDelay: float = 2.5
@export var fadeDuration: float = 0.6
@export var blackHoldDuration: float = 0.4

@export_group("Arena Bounds & Debug")
@export var laneTopY: float = 510.0
@export var laneBottomY: float = 845.0
@export var enableDebugClickDamage: bool = true
@export var debugTimeScale: float = 1.0

var currentWave: int = 1
var currentConfig: WaveConfig = null
var waveTimeRemaining: float = 180.0
var spawnTimer: float = 0.0
var isSpawningPhase: bool = false
var isCleanupPhase: bool = false
var isTransitioning: bool = false
var isGameOver: bool = false

var arrowRainCooldown: float = 0.0
var isTargetingArrowRain: bool = false

var isDraggingCamera: bool = false
var dragStartMouseX: float = 0.0
var dragStartCameraX: float = 0.0
var viewportHalfWidth: float = 960.0

@onready var background: TextureRect = $background
@onready var laneArea: ColorRect = $laneArea
@onready var battleCamera: Camera2D = $battleCamera
@onready var ySortEntities: Node2D = $ySortEntities
@onready var playerCastle: Node2D = $ySortEntities/playerCastle
@onready var targetReticle: Node2D = $targetReticle
@onready var waveLabel: Label = $uiLayer/hudRoot/waveLabel
@onready var enemyCounterLabel: Label = $uiLayer/hudRoot/enemyCounterLabel
@onready var arrowRainButton: Button = $uiLayer/hudRoot/arrowRainButton
@onready var arrowRainCooldownBar: ProgressBar = $uiLayer/hudRoot/arrowRainButton/arrowRainCooldownBar
@onready var cooldownLabel: Label = $uiLayer/hudRoot/arrowRainButton/cooldownLabel
@onready var transitionOverlay: ColorRect = $uiLayer/transitionOverlay
@onready var gameOverPanel: Panel = $uiLayer/gameOverPanel
@onready var resultLabel: Label = $uiLayer/gameOverPanel/resultLabel
@onready var restartButton: Button = $uiLayer/gameOverPanel/restartButton

func _ready() -> void:
	setupMapDimensions()

	transitionOverlay.color = Color(0.0, 0.0, 0.0, 0.0)
	transitionOverlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	arrowRainCooldownBar.max_value = arrowRainCooldownMax
	arrowRainCooldownBar.value = 0.0
	targetReticle.visible = false

	playerCastle.castleDestroyed.connect(onCastleDestroyed)
	arrowRainButton.pressed.connect(onArrowRainButtonPressed)
	restartButton.pressed.connect(onRestartPressed)

	if waveConfigs.is_empty():
		setupDefaultWaves()

	startWave(1)

func setupMapDimensions() -> void:
	viewportHalfWidth = get_viewport_rect().size.x * 0.5
	if is_instance_valid(background):
		background.size.x = mapWidth
	if is_instance_valid(laneArea):
		laneArea.size.x = mapWidth
	if is_instance_valid(battleCamera):
		battleCamera.limit_left = 0
		battleCamera.limit_right = int(mapWidth)
		battleCamera.limit_top = 0
		battleCamera.limit_bottom = 1080
		battleCamera.position = Vector2(viewportHalfWidth, 540.0)

func _process(delta: float) -> void:
	if isGameOver or isTransitioning:
		return

	updateCameraMovement(delta)
	updateArrowRainUI(delta)

	var scaledDelta: float = delta * debugTimeScale

	if isSpawningPhase:
		waveTimeRemaining = max(0.0, waveTimeRemaining - scaledDelta)
		updateTimerDisplay()

		if waveTimeRemaining <= 0.0:
			enterCleanupPhase()
			return

		spawnTimer -= scaledDelta
		if spawnTimer <= 0.0:
			spawnEnemyBatch()
			spawnTimer = randf_range(currentConfig.spawnIntervalMin, currentConfig.spawnIntervalMax)

	elif isCleanupPhase:
		var remainingEnemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
		enemyCounterLabel.text = "Sapu Bersih! Musuh Tersisa: %d" % remainingEnemies.size()
		if remainingEnemies.is_empty():
			finishCurrentWave()

func updateCameraMovement(delta: float) -> void:
	if not is_instance_valid(battleCamera) or isDraggingCamera:
		return

	var moveAxis: float = 0.0

	# 1. Kontrol Keyboard (A/D atau Panah Kiri/Kanan)
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		moveAxis -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		moveAxis += 1.0

	# 2. Kontrol Edge Scrolling (Kursor di tepi kiri/kanan layar, di atas area HUD bawah)
	if moveAxis == 0.0 and enableEdgeScroll:
		var screenMousePos: Vector2 = get_viewport().get_mouse_position()
		var screenSize: Vector2 = get_viewport_rect().size
		if screenMousePos.y < 870.0 and screenMousePos.y >= 0.0:
			if screenMousePos.x >= 0.0 and screenMousePos.x <= edgeScrollMargin:
				moveAxis -= 1.0
			elif screenMousePos.x >= screenSize.x - edgeScrollMargin and screenMousePos.x <= screenSize.x:
				moveAxis += 1.0

	if moveAxis != 0.0:
		setCameraX(battleCamera.position.x + (moveAxis * cameraScrollSpeed * delta))

func setCameraX(targetX: float) -> void:
	var minCameraX: float = viewportHalfWidth
	var maxCameraX: float = max(viewportHalfWidth, mapWidth - viewportHalfWidth)
	battleCamera.position.x = clamp(targetX, minCameraX, maxCameraX)

func updateArrowRainUI(delta: float) -> void:
	if arrowRainCooldown > 0.0:
		arrowRainCooldown = max(0.0, arrowRainCooldown - delta)
		arrowRainCooldownBar.value = arrowRainCooldown
		cooldownLabel.text = "%.1fs" % arrowRainCooldown
		arrowRainButton.disabled = true
	else:
		arrowRainCooldownBar.value = 0.0
		cooldownLabel.text = ""
		arrowRainButton.disabled = false

	if isTargetingArrowRain:
		var mousePos: Vector2 = get_global_mouse_position()
		var arrowRainMaxX: float = mapWidth - 100.0
		mousePos.x = clamp(mousePos.x, arrowRainMinX, arrowRainMaxX)
		mousePos.y = clamp(mousePos.y, laneTopY, laneBottomY)
		targetReticle.global_position = mousePos

func _unhandled_input(event: InputEvent) -> void:
	if isGameOver or isTransitioning:
		return

	# Kontrol Drag Kamera (Klik Kanan atau Klik Tengah ditahan)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			if event.pressed:
				if isTargetingArrowRain and event.button_index == MOUSE_BUTTON_RIGHT:
					cancelArrowRainTargeting()
					get_viewport().set_input_as_handled()
					return
				isDraggingCamera = true
				dragStartMouseX = event.position.x
				dragStartCameraX = battleCamera.position.x
			else:
				isDraggingCamera = false

	elif event is InputEventMouseMotion and isDraggingCamera:
		var deltaMouseX: float = event.position.x - dragStartMouseX
		setCameraX(dragStartCameraX - deltaMouseX)

	# Shortcut Keyboard
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F1 and isSpawningPhase:
			waveTimeRemaining = 0.0
			enterCleanupPhase()
			return
		elif event.keycode == KEY_SPACE:
			onArrowRainButtonPressed()
			return
		elif event.keycode == KEY_C:
			setCameraX(viewportHalfWidth)
			return

	# Eksekusi Bidikan Hujan Panah (Klik Kiri)
	if isTargetingArrowRain and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			deployArrowRain(targetReticle.global_position)
			get_viewport().set_input_as_handled()
			return

	# Debug Klik Kiri untuk melukai musuh
	if not enableDebugClickDamage:
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clickPos: Vector2 = get_global_mouse_position()
		var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
		for i in range(enemies.size() - 1, -1, -1):
			var enemy: Node = enemies[i]
			if is_instance_valid(enemy) and enemy.has_method("isPointInsideHitbox"):
				if enemy.isPointInsideHitbox(clickPos):
					enemy.takeDamage(60.0)
					break

func onArrowRainButtonPressed() -> void:
	if arrowRainCooldown > 0.0 or isGameOver or isTransitioning:
		return
	isTargetingArrowRain = not isTargetingArrowRain
	targetReticle.visible = isTargetingArrowRain

func deployArrowRain(targetPos: Vector2) -> void:
	cancelArrowRainTargeting()
	if not arrowRainScene:
		return

	arrowRainCooldown = arrowRainCooldownMax
	arrowRainCooldownBar.value = arrowRainCooldown

	var rainInstance: Node2D = arrowRainScene.instantiate()
	ySortEntities.add_child(rainInstance)
	rainInstance.global_position = targetPos

func cancelArrowRainTargeting() -> void:
	isTargetingArrowRain = false
	targetReticle.visible = false

func startWave(waveNumber: int) -> void:
	currentWave = waveNumber
	var configIndex: int = clamp(currentWave - 1, 0, waveConfigs.size() - 1)
	currentConfig = waveConfigs[configIndex]

	waveTimeRemaining = currentConfig.waveDuration
	spawnTimer = 1.0
	isSpawningPhase = true
	isCleanupPhase = false

	waveLabel.text = "Wave %d / %d" % [currentWave, waveConfigs.size()]
	updateTimerDisplay()
	waveStarted.emit(currentWave)

func spawnEnemyBatch() -> void:
	if not enemyUnitScene or not currentConfig or currentConfig.allowedEnemies.is_empty():
		return

	var batchSize: int = randi_range(currentConfig.minBatchCount, currentConfig.maxBatchCount)
	var spawnBaseX: float = mapWidth + 60.0

	for i in range(batchSize):
		var chosenData: EnemyData = currentConfig.allowedEnemies.pick_random()
		if not chosenData:
			continue

		var enemy: Node2D = enemyUnitScene.instantiate()
		enemy.data = chosenData
		enemy.playerCastleNode = playerCastle
		ySortEntities.add_child(enemy)

		var spawnY: float = randf_range(laneTopY, laneBottomY)
		var spawnX: float = spawnBaseX + randf_range(0.0, 120.0)
		enemy.global_position = Vector2(spawnX, spawnY)

func enterCleanupPhase() -> void:
	isSpawningPhase = false
	isCleanupPhase = true
	cleanupPhaseStarted.emit(currentWave)

	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		finishCurrentWave()
		return

	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.has_method("setOneHitMode"):
			enemy.setOneHitMode()

func finishCurrentWave() -> void:
	if isTransitioning or isGameOver:
		return

	isSpawningPhase = false
	isCleanupPhase = false
	cancelArrowRainTargeting()
	waveCleared.emit(currentWave)
	handleWaveTransition()

func handleWaveTransition() -> void:
	isTransitioning = true
	isDraggingCamera = false

	await get_tree().create_timer(postWaveDelay).timeout
	if isGameOver:
		return

	if currentWave >= waveConfigs.size():
		isTransitioning = false
		showEndScreen("Bertahan Hidup! Kastil Terakhir Berhasil Menahan 10 Gelombang Serangan.")
		return

	await fadeToBlack()
	if isGameOver:
		return

	await get_tree().create_timer(blackHoldDuration).timeout
	if isGameOver:
		return

	# Kembalikan pandangan kamera ke depan kastil saat ronde baru dimulai
	setCameraX(viewportHalfWidth)
	startWave(currentWave + 1)
	await fadeFromBlack()
	isTransitioning = false

func fadeToBlack() -> void:
	transitionOverlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween: Tween = create_tween()
	tween.tween_property(transitionOverlay, "color:a", 1.0, fadeDuration)
	await tween.finished

func fadeFromBlack() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(transitionOverlay, "color:a", 0.0, fadeDuration)
	await tween.finished
	transitionOverlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

func updateTimerDisplay() -> void:
	var totalSeconds: int = int(ceil(waveTimeRemaining))
	var minutes: int = totalSeconds / 60
	var seconds: int = totalSeconds % 60
	enemyCounterLabel.text = "Waktu Bertahan: %02d:%02d" % [minutes, seconds]

func setupDefaultWaves() -> void:
	waveConfigs.clear()
	for waveIdx in range(1, 11):
		var cfg: WaveConfig = WaveConfig.new()
		cfg.waveDuration = 300.0 if waveIdx == 10 else 180.0

		cfg.spawnIntervalMin = max(1.4, 3.8 - (waveIdx * 0.24))
		cfg.spawnIntervalMax = max(2.2, 5.2 - (waveIdx * 0.28))
		cfg.minBatchCount = 1 + (waveIdx / 4)
		cfg.maxBatchCount = 2 + (waveIdx / 3)

		var pool: Array[EnemyData] = []
		if gruntEnemyData:
			pool.append(gruntEnemyData)
		if waveIdx >= 2 and rusherEnemyData:
			pool.append(rusherEnemyData)
		if waveIdx >= 4 and rangedEnemyData:
			pool.append(rangedEnemyData)
		if waveIdx >= 6 and bruteEnemyData:
			pool.append(bruteEnemyData)

		cfg.allowedEnemies = pool
		waveConfigs.append(cfg)

func onCastleDestroyed() -> void:
	showEndScreen("Kastil Runtuh! Pertahanan Terakhir Manusia Telah Gugur.")

func showEndScreen(message: String) -> void:
	isGameOver = true
	isSpawningPhase = false
	isCleanupPhase = false
	isDraggingCamera = false
	cancelArrowRainTargeting()
	transitionOverlay.color.a = 0.0
	transitionOverlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resultLabel.text = message
	gameOverPanel.visible = true

func onRestartPressed() -> void:
	get_tree().reload_current_scene()
