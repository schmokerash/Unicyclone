class_name CadenceSource
extends Node

## Wraps the CadenceBLE Android plugin, or a simulator for testing without a sensor.

const SETTINGS_PATH := "user://settings.cfg"

var plugin: Object = null
var use_sim := false
var sim_hold := false
var sim_rpm_target := 85.0

var raw := 0.0       ## latest reading (rpm)
var cadence := 0.0   ## smoothed rpm used by the game
var status := "idle"
var source := ""
var sensor_name := ""
var devices: Array = []

var _pending_scan := false
var _pending_timer := 0.0
var _poll_timer := 0.0
var _sim_rpm := 0.0
var _sim_t := 0.0


func _ready() -> void:
	if Engine.has_singleton("CadenceBLE"):
		plugin = Engine.get_singleton("CadenceBLE")


func has_ble() -> bool:
	return plugin != null


func is_connected_sensor() -> bool:
	return plugin != null and status == "connected"


func request_scan() -> void:
	if plugin == null:
		return
	if not plugin.hasPermissions():
		plugin.requestPermissions()
		_pending_scan = true
		_pending_timer = 30.0
		status = "no_permission"
		return
	if not plugin.isBluetoothOn():
		plugin.enableBluetooth()
		_pending_scan = true
		_pending_timer = 30.0
		status = "bt_off"
		return
	plugin.startScan()


func connect_to(address: String, device_name: String) -> void:
	if plugin == null:
		return
	plugin.connectDevice(address)
	sensor_name = device_name
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("sensor", "address", address)
	cfg.set_value("sensor", "name", device_name)
	cfg.save(SETTINGS_PATH)


func try_auto_connect() -> bool:
	if plugin == null:
		return false
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return false
	var address: String = cfg.get_value("sensor", "address", "")
	if address == "":
		return false
	if not plugin.hasPermissions() or not plugin.isBluetoothOn():
		return false
	sensor_name = cfg.get_value("sensor", "name", "sensor")
	plugin.connectDevice(address)
	return true


func _process(delta: float) -> void:
	if use_sim:
		_sim_t += delta
		var pedalling := sim_hold or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SPACE)
		var target := sim_rpm_target if pedalling else 0.0
		var rate := 70.0 if target > _sim_rpm else 45.0
		_sim_rpm = move_toward(_sim_rpm, target, rate * delta)
		# A little natural variation so the flow meter has something to read.
		raw = max(0.0, _sim_rpm + (sin(_sim_t * 1.7) * 2.0 if _sim_rpm > 10.0 else 0.0))
	elif plugin != null:
		raw = plugin.getCadence()
		_poll_timer -= delta
		if _poll_timer <= 0.0:
			_poll_timer = 0.4
			status = plugin.getStatus()
			source = plugin.getSource()
			var n: String = plugin.getSensorName()
			if n != "":
				sensor_name = n
			var parsed: Variant = JSON.parse_string(plugin.getDevicesJson())
			if parsed is Array:
				devices = parsed
			if _pending_scan:
				_pending_timer -= 0.4
				if plugin.hasPermissions() and plugin.isBluetoothOn():
					_pending_scan = false
					plugin.startScan()
				elif _pending_timer <= 0.0:
					_pending_scan = false
	else:
		raw = 0.0
	cadence = lerp(cadence, raw, 1.0 - exp(-delta * 4.0))
	if raw <= 0.01 and cadence < 1.0:
		cadence = 0.0


func status_text() -> String:
	if use_sim:
		return "Test mode (no sensor)"
	if plugin == null:
		return "Bluetooth plugin not available on this device"
	match status:
		"idle":
			return "Not connected"
		"scanning":
			return "Scanning… spin the pedals to wake the sensor"
		"connecting":
			return "Connecting to %s…" % sensor_name
		"discovering":
			return "Finding cadence service…"
		"connected":
			return "Connected: %s" % sensor_name
		"reconnecting":
			return "Signal lost, reconnecting…"
		"bt_off":
			return "Bluetooth is off, please turn it on"
		"no_permission":
			return "Allow Bluetooth permission, then it will scan"
	if status.begins_with("error:"):
		return "Error: " + status.substr(6)
	return status
