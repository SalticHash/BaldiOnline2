extends AnimatedSprite2D

var analyser: AudioEffectSpectrumAnalyzerInstance
func _ready() -> void:
	var idx = AudioServer.get_bus_index(&"EventLoudness")
	analyser = AudioServer.get_bus_effect_instance(idx, 0)


#var mi = INF
#var ma = -INF
var vv = 0.0
func _process(delta: float) -> void:
	if animation != &"baldi": return
	var value: float = analyser.get_magnitude_for_frequency_range(100, 4000).length()
	#mi = min(mi, value)
	#ma = max(ma, value)
	vv = lerp(vv, value, delta * 40.0)
	#print(ma)
	var value_min: float = 0.0
	var value_max: float = 0.1



	var v = clampi(snappedi(remap(vv, value_min, value_max, 0, 11), 1), 0, 11)
	frame = v
