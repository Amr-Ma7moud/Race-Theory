extends CanvasLayer

@export var vehicle: Vehicle
@export var view: Node3D
@export var lap_tracker: Node3D

@onready var speed_gauge: Control = $Root/BottomRight/VBox/SpeedGauge
@onready var speed_value_label: Label = $Root/BottomRight/VBox/SpeedGauge/CenterReadout/SpeedValueLabel
@onready var gear_label: Label = $Root/BottomRight/VBox/SpeedGauge/CenterReadout/SubRow/GearLabel
@onready var delta_label: Label = $Root/BottomRight/VBox/DeltaLabel

@onready var lap_count_label: Label = $Root/TopLeft/VBox/LapCountLabel
@onready var best_lap_label: Label = $Root/TopLeft/VBox/BestLapLabel
@onready var current_time_label: Label = $Root/TopLeft/VBox/CurrentTimeLabel
@onready var split_delta_label: Label = $Root/TopLeft/VBox/SplitDeltaLabel
@onready var sector_pips: Array[ColorRect] = [
	$Root/TopLeft/VBox/SectorPips/Pip1,
	$Root/TopLeft/VBox/SectorPips/Pip2,
	$Root/TopLeft/VBox/SectorPips/Pip3,
]
@onready var lap_history_list: VBoxContainer = $Root/TopLeft/VBox/LapHistoryList
@onready var lap_toast: PanelContainer = $Root/TopCenter/LapToast
@onready var toast_label: Label = $Root/TopCenter/LapToast/ToastLabel
@onready var lap_sound: AudioStreamPlayer = $LapSound
@onready var best_lap_sound: AudioStreamPlayer = $BestLapSound
@onready var respawn_sound: AudioStreamPlayer = $RespawnSound

var _toast_tween: Tween

func _ready() -> void:
	_refresh_sector_pips(0)

func set_vehicle(new_vehicle: Vehicle) -> void:
	vehicle = new_vehicle

func set_lap_tracker(tracker: Node3D) -> void:
	lap_tracker = tracker
	if lap_tracker != null:
		if not lap_tracker.lap_completed.is_connected(_on_lap_completed):
			lap_tracker.lap_completed.connect(_on_lap_completed)
		if not lap_tracker.checkpoint_passed.is_connected(_on_checkpoint_passed):
			lap_tracker.checkpoint_passed.connect(_on_checkpoint_passed)
		if not lap_tracker.vehicle_respawned.is_connected(_on_vehicle_respawned):
			lap_tracker.vehicle_respawned.connect(_on_vehicle_respawned)
	_refresh_lap_header()

func _refresh_lap_header() -> void:
	if lap_tracker == null:
		return
	lap_count_label.text = "Lap %d" % lap_tracker.current_lap
	if lap_tracker.best_lap_time >= 0.0:
		best_lap_label.visible = true
		best_lap_label.text = "Best  %s" % GameState.format_time(lap_tracker.best_lap_time)
	else:
		best_lap_label.visible = false

func _refresh_sector_pips(passed_count: int) -> void:
	for i in range(sector_pips.size()):
		sector_pips[i].color = Color(1.0, 1.0, 1.0, 0.95) if i < passed_count else Color(1.0, 1.0, 1.0, 0.22)

func _on_checkpoint_passed(checkpoint_number: int, _total: int, _split_delta: float, _has_delta: bool) -> void:
	_refresh_sector_pips(checkpoint_number)

func _on_vehicle_respawned() -> void:
	if respawn_sound != null:
		respawn_sound.play()
	_show_toast("Back on Track", Color(1.0, 1.0, 1.0))

func _on_lap_completed(lap_number: int, lap_time: float, is_best: bool) -> void:
	_refresh_sector_pips(0)
	_refresh_lap_header()
	_rebuild_lap_history()

	if is_best and best_lap_sound != null:
		best_lap_sound.play()
	elif lap_sound != null:
		lap_sound.play()

	var time_str := GameState.format_time(lap_time)
	if is_best:
		_show_toast("Lap %d   %s   Best" % [lap_number, time_str], Color(1.0, 0.85, 0.35))
	else:
		_show_toast("Lap %d   %s" % [lap_number, time_str], Color(1.0, 1.0, 1.0))

func _show_toast(message: String, color: Color) -> void:
	toast_label.text = message
	toast_label.add_theme_color_override("font_color", color)
	lap_toast.visible = true
	lap_toast.modulate.a = 1.0
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(lap_toast, "modulate:a", 0.0, 0.45)
	_toast_tween.tween_callback(func(): lap_toast.visible = false)

func _rebuild_lap_history() -> void:
	if lap_tracker == null:
		return
	for child in lap_history_list.get_children():
		lap_history_list.remove_child(child)
		child.queue_free()

	var times: Array[float] = lap_tracker.lap_times
	lap_history_list.visible = not times.is_empty()
	if times.is_empty():
		return

	var start_idx := maxi(0, times.size() - 4)
	for i in range(times.size() - 1, start_idx - 1, -1):
		var t := times[i]
		var is_best := is_equal_approx(t, lap_tracker.best_lap_time)
		var row := Label.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_font_size_override("font_size", 12)
		row.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
		row.add_theme_constant_override("shadow_offset_x", 1)
		row.add_theme_constant_override("shadow_offset_y", 1)
		row.text = "%d   %s" % [i + 1, GameState.format_time(t)]
		if is_best:
			row.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		else:
			row.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.72))
		lap_history_list.add_child(row)

func _process(_delta: float) -> void:
	if lap_tracker != null:
		current_time_label.text = GameState.format_time(lap_tracker.current_lap_time)
		var split_info: Dictionary = lap_tracker.get_live_split_delta()
		if bool(split_info.get("valid", false)):
			var d := float(split_info["delta"])
			split_delta_label.visible = true
			split_delta_label.text = GameState.format_delta(d)
			if d <= 0.0:
				split_delta_label.add_theme_color_override("font_color", Color(0.35, 0.92, 0.6))
			else:
				split_delta_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32))
		else:
			split_delta_label.visible = false

	if vehicle == null:
		return

	var kmh: float = vehicle.get_speed_kmh()
	var max_kmh: float = maxf(vehicle.get_max_display_kmh(), 1.0)
	var change: float = vehicle.get_speed_change()

	speed_value_label.text = str(int(round(kmh)))
	speed_gauge.speed_ratio = clampf(kmh / max_kmh, 0.0, 1.0)
	speed_gauge.delta_norm = clampf(change / 45.0, -1.0, 1.0)

	if kmh < 1.5:
		gear_label.text = "N"
		gear_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.55))
	elif vehicle.is_reversing():
		gear_label.text = "R"
		gear_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32))
	else:
		gear_label.text = "D"
		gear_label.add_theme_color_override("font_color", Color(0.35, 0.92, 0.6))

	var change_rounded := int(round(change))
	if change > 2.5:
		delta_label.text = "+%d km/h/s" % change_rounded
		delta_label.add_theme_color_override("font_color", Color(0.35, 0.92, 0.6))
	elif change < -2.5:
		delta_label.text = "%d km/h/s" % change_rounded
		delta_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32))
	else:
		delta_label.text = "0 km/h/s"
		delta_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.55))
