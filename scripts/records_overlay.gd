extends Control

signal closed

@onready var best_summary_label: Label = $Center/Content/HeaderRow/BestSummaryLabel
@onready var prev_filter_button: Button = $Center/Content/FilterPlate/PickerRow/PrevFilterButton
@onready var filter_name_label: Label = $Center/Content/FilterPlate/PickerRow/FilterNameLabel
@onready var next_filter_button: Button = $Center/Content/FilterPlate/PickerRow/NextFilterButton
@onready var scroll_container: ScrollContainer = $Center/Content/ScrollContainer
@onready var rows_container: VBoxContainer = $Center/Content/ScrollContainer/RowsContainer
@onready var empty_label: Label = $Center/Content/EmptyLabel
@onready var close_button: Button = $Center/Content/Actions/CloseButton
@onready var clear_button: Button = $Center/Content/Actions/ClearButton

var _filters: Array[String] = ["All"]
var _filter_index: int = 0
var _row_style: StyleBoxFlat

func _ready() -> void:
	visible = false
	_filters = ["All"]
	for entry in GameState.VEHICLES:
		_filters.append(String(entry["name"]))

	_row_style = StyleBoxFlat.new()
	_row_style.bg_color = Color(0.08, 0.09, 0.12, 0.62)
	_row_style.set_corner_radius_all(8)
	_row_style.content_margin_left = 16.0
	_row_style.content_margin_right = 16.0
	_row_style.content_margin_top = 10.0
	_row_style.content_margin_bottom = 10.0

	prev_filter_button.pressed.connect(_on_prev_filter)
	next_filter_button.pressed.connect(_on_next_filter)
	clear_button.pressed.connect(_on_clear_pressed)
	close_button.pressed.connect(close_overlay)

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close_overlay()
		get_viewport().set_input_as_handled()

func open_overlay() -> void:
	_refresh_table()
	visible = true
	close_button.grab_focus()

func close_overlay() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _on_prev_filter() -> void:
	_filter_index = posmod(_filter_index - 1, _filters.size())
	_refresh_table()

func _on_next_filter() -> void:
	_filter_index = posmod(_filter_index + 1, _filters.size())
	_refresh_table()

func _refresh_table() -> void:
	var active_filter := _filters[_filter_index]
	filter_name_label.text = "All Vehicles" if active_filter == "All" else active_filter

	for child in rows_container.get_children():
		rows_container.remove_child(child)
		child.queue_free()

	var laps := GameState.get_laps_for_vehicle(active_filter)
	var best_time := GameState.overall_best_lap if active_filter == "All" else GameState.get_best_lap_for_vehicle(active_filter)

	if best_time >= 0.0:
		best_summary_label.visible = true
		best_summary_label.text = "Best  %s" % GameState.format_time(best_time)
	else:
		best_summary_label.visible = false

	clear_button.visible = not GameState.recorded_laps.is_empty()
	empty_label.visible = laps.is_empty()
	scroll_container.visible = not laps.is_empty()

	if laps.is_empty():
		return

	var row_num := 1
	for i in range(laps.size() - 1, -1, -1):
		var rec: Dictionary = laps[i]
		var vname := String(rec["vehicle"])
		var lap_idx := int(rec["lap"])
		var lap_time := float(rec["time"])
		var vbest := GameState.get_best_lap_for_vehicle(vname)
		var is_best := vbest >= 0.0 and is_equal_approx(lap_time, vbest)
		rows_container.add_child(_make_row(row_num, vname, lap_idx, lap_time, is_best))
		row_num += 1

func _make_row(rank_idx: int, vehicle_name: String, lap_num: int, lap_time: float, is_best: bool) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _row_style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	pill.add_child(row)

	var text_col := Color(1.0, 0.85, 0.35, 1.0) if is_best else Color(1.0, 1.0, 1.0, 0.92)
	var muted_col := Color(1.0, 0.85, 0.35, 0.88) if is_best else Color(1.0, 1.0, 1.0, 0.56)

	var idx_lbl := Label.new()
	idx_lbl.custom_minimum_size = Vector2(28, 0)
	idx_lbl.text = "%d." % rank_idx
	idx_lbl.add_theme_font_size_override("font_size", 14)
	idx_lbl.add_theme_color_override("font_color", muted_col)
	row.add_child(idx_lbl)

	var veh_lbl := Label.new()
	veh_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	veh_lbl.text = vehicle_name
	veh_lbl.add_theme_font_size_override("font_size", 15)
	veh_lbl.add_theme_color_override("font_color", text_col)
	row.add_child(veh_lbl)

	var lap_lbl := Label.new()
	lap_lbl.custom_minimum_size = Vector2(64, 0)
	lap_lbl.text = "Lap %d" % lap_num
	lap_lbl.add_theme_font_size_override("font_size", 14)
	lap_lbl.add_theme_color_override("font_color", muted_col)
	row.add_child(lap_lbl)

	var time_lbl := Label.new()
	time_lbl.custom_minimum_size = Vector2(88, 0)
	time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_lbl.text = GameState.format_time(lap_time)
	time_lbl.add_theme_font_size_override("font_size", 15)
	time_lbl.add_theme_color_override("font_color", text_col)
	row.add_child(time_lbl)

	return pill

func _on_clear_pressed() -> void:
	GameState.clear_records()
	_refresh_table()
	close_button.grab_focus()
