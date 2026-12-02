extends Control

var progress_value = 0  # 0...1

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_set_style()

func set_value(progress_value_new):
	progress_value = progress_value_new
	$M/ProgressBar.value = progress_value
	

func _set_style():
	$M/ColorRect.color = Data.color_bg
	$M/ColorRect.self_modulate = Color(1,1,1,0.9)


func _on_progress_bar_value_changed(value: float) -> void:
	pass
	#if value == 100:
	#	self.hide()
	#else:
	#	self.show()
