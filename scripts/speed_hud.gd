extends CanvasLayer

@export var vehicle: Vehicle
@export var view: Node3D

@onready var vehicle_name_label: Label = $Root/BottomRight/VBox/VehicleNameLabel
@onready var speed_gauge: Control = $Root/BottomRight/VBox/SpeedGauge
@onready var speed_value_label: Label = $Root/BottomRight/VBox/SpeedGauge/CenterReadout/SpeedValueLabel
@onready var gear_label: Label = $Root/BottomRight/VBox/SpeedGauge/CenterReadout/GearLabel
@onready var delta_label: Label = $Root/BottomRight/VBox/DeltaLabel

func _ready() -> void:
	_refresh_vehicle_info()

func set_vehicle(new_vehicle: Vehicle) -> void:
	vehicle = new_vehicle
	_refresh_vehicle_info()

func _refresh_vehicle_info() -> void:
	if vehicle != null and vehicle_name_label != null:
		vehicle_name_label.text = vehicle.vehicle_display_name.to_upper()

func _process(_delta: float) -> void:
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
		gear_label.add_theme_color_override("font_color", Color(0.68, 0.72, 0.8))
	elif vehicle.is_reversing():
		gear_label.text = "R"
		gear_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.3))
	else:
		gear_label.text = "D"
		gear_label.add_theme_color_override("font_color", Color(0.28, 0.92, 0.56))

	var change_rounded := int(round(change))
	if change > 2.5:
		delta_label.text = "+%d km/h/s  ACCEL" % change_rounded
		delta_label.add_theme_color_override("font_color", Color(0.32, 0.94, 0.6))
	elif change < -2.5:
		delta_label.text = "%d km/h/s  BRAKE" % change_rounded
		delta_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.28))
	else:
		delta_label.text = "0 km/h/s  %s" % ("STEADY" if kmh >= 1.5 else "IDLE")
		delta_label.add_theme_color_override("font_color", Color(0.75, 0.8, 0.88))
