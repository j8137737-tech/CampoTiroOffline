extends Node3D

var player: CharacterBody3D
var camera: Camera3D
var targets: Array[Node3D] = []
var score := 0
var ammo := 999
var move_axis := Vector2.ZERO
var look_touch := -1
var look_last := Vector2.ZERO
var joy_touch := -1
var joy_origin := Vector2.ZERO
var joy_current := Vector2.ZERO
var hud: CanvasLayer
var score_label: Label
var ammo_label: Label
var fire_button: Button
var joy_base: ColorRect
var joy_knob: ColorRect
var sensitivity := 0.004

func _ready() -> void:
	_build_world()
	_build_player()
	_build_targets()
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ProceduralSkyMaterial.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.65, 0.7, 0.78)
	e.ambient_light_energy = 0.8
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.2
	add_child(sun)
	_box("Piso", Vector3(0,-0.25,0), Vector3(45,0.5,55), Color(0.22,0.32,0.22), true)
	for x in [-22.0,22.0]:
		_box("Muro lateral", Vector3(x,2,-2), Vector3(0.5,4,50), Color(0.35,0.38,0.35), true)
	_box("Muro fondo", Vector3(0,2,-27), Vector3(45,4,0.5), Color(0.35,0.38,0.35), true)
	for i in range(8):
		var z := -5.0 - i * 2.5
		_box("Linea de tiro", Vector3(0,0.015,z), Vector3(38,0.03,0.07), Color(0.85,0.72,0.25), false)
	for x in [-14,-7,0,7,14]:
		_box("Barrera", Vector3(x,0.7,-13), Vector3(2.2,1.4,0.35), Color(0.42,0.28,0.16), true)
	_box("Plataforma", Vector3(0,0.2,-22), Vector3(34,0.4,5), Color(0.28,0.3,0.28), true)

func _box(n: String, pos: Vector3, size: Vector3, color: Color, solid: bool) -> Node3D:
	var body: Node3D
	if solid:
		body = StaticBody3D.new()
	else:
		body = MeshInstance3D.new()
	body.name = n
	body.position = pos
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	if body is StaticBody3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		body.add_child(mi)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
	else:
		(body as MeshInstance3D).mesh = mesh
	add_child(body)
	return body

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0,1.0,7)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)
	camera = Camera3D.new()
	camera.position = Vector3(0,0.55,0)
	camera.current = true
	player.add_child(camera)

func _build_targets() -> void:
	for i in range(9):
		var target := Node3D.new()
		target.position = Vector3(float(i % 3 - 1) * 7.0, 0, -14.0 - float(i / 3) * 4.0)
		add_child(target)
		var body := StaticBody3D.new()
		target.add_child(body)
		var mesh := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.55
		cylinder.bottom_radius = 0.55
		cylinder.height = 1.5
		mesh.mesh = cylinder
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85,0.18,0.12)
		mesh.material_override = mat
		body.add_child(mesh)
		var shape := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.55
		cs.height = 1.5
		shape.shape = cs
		body.add_child(shape)
		targets.append(target)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	score_label = Label.new()
	score_label.text = "PUNTOS: 0"
	score_label.position = Vector2(24,18)
	score_label.add_theme_font_size_override("font_size", 28)
	hud.add_child(score_label)
	ammo_label = Label.new()
	ammo_label.text = "MUNICIÓN: ∞"
	ammo_label.position = Vector2(24,54)
	ammo_label.add_theme_font_size_override("font_size", 22)
	hud.add_child(ammo_label)
	var cross := Label.new()
	cross.text = "+"
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.position = Vector2(-12,-22)
	cross.add_theme_font_size_override("font_size", 38)
	hud.add_child(cross)
	joy_base = ColorRect.new()
	joy_base.color = Color(0.1,0.1,0.1,0.35)
	joy_base.size = Vector2(150,150)
	joy_base.position = Vector2(35, get_viewport().get_visible_rect().size.y - 185)
	hud.add_child(joy_base)
	joy_knob = ColorRect.new()
	joy_knob.color = Color(0.85,0.85,0.85,0.65)
	joy_knob.size = Vector2(58,58)
	joy_knob.position = Vector2(46,46)
	joy_base.add_child(joy_knob)
	fire_button = Button.new()
	fire_button.text = "DISPARAR"
	fire_button.size = Vector2(145,75)
	fire_button.position = Vector2(get_viewport().get_visible_rect().size.x - 175, get_viewport().get_visible_rect().size.y - 120)
	fire_button.add_theme_font_size_override("font_size", 20)
	fire_button.pressed.connect(_shoot)
	hud.add_child(fire_button)
	var jump := Button.new()
	jump.text = "SALTAR"
	jump.size = Vector2(100,55)
	jump.position = Vector2(get_viewport().get_visible_rect().size.x - 150, get_viewport().get_visible_rect().size.y - 205)
	jump.pressed.connect(_jump)
	hud.add_child(jump)
	var tip := Label.new()
	tip.text = "Arrastra la pantalla para mirar"
	tip.position = Vector2(430, get_viewport().get_visible_rect().size.y - 38)
	tip.add_theme_font_size_override("font_size", 16)
	hud.add_child(tip)

func _physics_process(delta: float) -> void:
	var input_dir := Vector2.ZERO
	if joy_touch != -1:
		input_dir = move_axis
	else:
		input_dir = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var direction := (player.transform.basis * Vector3(input_dir.x,0,input_dir.y)).normalized()
	player.velocity.x = direction.x * 5.0
	player.velocity.z = direction.z * 5.0
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	player.move_and_slide()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-event.relative.x * sensitivity)
		camera.rotate_x(-event.relative.y * sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-75), deg_to_rad(75))
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventScreenTouch:
		var p := event.position
		if event.pressed:
			if p.x < get_viewport().get_visible_rect().size.x * 0.42 and p.y > get_viewport().get_visible_rect().size.y * 0.55:
				joy_touch = event.index
				joy_origin = joy_base.global_position + joy_base.size * 0.5
				_update_joy(p)
			else:
				look_touch = event.index
				look_last = p
		else:
			if event.index == joy_touch:
				joy_touch = -1
				move_axis = Vector2.ZERO
				joy_knob.position = Vector2(46,46)
			if event.index == look_touch:
				look_touch = -1
	if event is InputEventScreenDrag:
		if event.index == joy_touch:
			_update_joy(event.position)
		elif event.index == look_touch:
			var diff := event.position - look_last
			look_last = event.position
			player.rotate_y(-diff.x * sensitivity)
			camera.rotate_x(-diff.y * sensitivity)
			camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-75), deg_to_rad(75))

func _update_joy(p: Vector2) -> void:
	var delta := p - joy_origin
	var limited := delta.limit_length(48)
	move_axis = Vector2(limited.x / 48.0, limited.y / 48.0)
	joy_knob.position = Vector2(46,46) + limited

func _shoot() -> void:
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * 80.0
	var query := PhysicsRayQueryParameters3D.create(from,to)
	query.exclude = [player]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var obj: Object = hit.collider
		for target in targets:
			if target == obj or target.is_ancestor_of(obj):
				score += 10
				score_label.text = "PUNTOS: %d" % score
				target.position.x = randf_range(-15,15)
				break

func _jump() -> void:
	if player.is_on_floor():
		player.velocity.y = 7.0
