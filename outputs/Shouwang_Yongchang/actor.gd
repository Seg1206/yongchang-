extends CharacterBody2D
var active := false
var scholar := false
var facing := 1
var stride := 0.0
var touch_axis := 0.0
var jump_requested := false

func set_mobile_input(axis: float, jump: bool):
	touch_axis = clampf(axis,-1,1)
	jump_requested = jump

func _physics_process(dt):
	if not active: return
	var axis := clampf(Input.get_axis("ui_left","ui_right") + float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)) + touch_axis,-1,1)
	velocity.x = move_toward(velocity.x,axis*245,dt*1500)
	velocity.y += 1050*dt
	if is_on_floor() and (Input.is_action_just_pressed("ui_accept") or jump_requested):
		velocity.y = -430
	jump_requested = false
	move_and_slide()
	position.x = clampf(position.x,25,2210)
	if absf(axis)>0.1: facing = int(sign(axis))
	stride += velocity.x*dt*0.045
	queue_redraw()

const FIGURES = [preload("res://art/shen.png"),preload("res://art/gu.png"),preload("res://art/lu.png")]
var role := 0

func _draw():
	var bob := absf(sin(stride))*1.8 if active else 0.0
	draw_set_transform(Vector2(0,-bob),0,Vector2(facing,1))
	draw_texture_rect(FIGURES[role],Rect2(-28,-118,55,120),false)
