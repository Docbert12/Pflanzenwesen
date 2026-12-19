class_name SkyView
extends Node3D
## Sichtbarer Himmel (Alpha 1.3, AP11): Sonnenscheibe, Mond mit Phase, Sterne mit Sternbildlinien, Wolken,
## Regen und Schnee. Reine Darstellung – liest nur DayNightSystem und das Klimamodul, ändert nichts.
## Nur in Welten mit Jahreszeiten sichtbar; im Profil „gleichmaessig“ bleibt der Himmel wie bis Alpha 1.2.
##
## Aufbau: Die Himmelskugel folgt der Kamera (Radius = 85 % der Sichtweite). Die Sterne liegen als Einheits-
## vektoren in einem MultiMesh; die Drehung des Himmels ist EINE Drehmatrix je Bild (Breite, Sternzeit).
## Die Welt ist gegenüber der Erde gespiegelt (Osten = −X): die Sternörter werden einmal gespiegelt abgelegt,
## damit die Matrix eine echte Drehung bleibt.

const CLOUDS := 48
const MOON_SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float phase = 0.5;
uniform float sun_angle = 0.0;
uniform float glow = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	if (r2 > 1.0) { discard; }
	float z = sqrt(1.0 - r2);
	float a = phase * 6.2831853;
	vec3 l = vec3(cos(sun_angle) * sin(a), sin(sun_angle) * sin(a), -cos(a));
	float lit = smoothstep(-0.02, 0.06, dot(vec3(p.x, -p.y, z), l));
	ALBEDO = mix(vec3(0.07, 0.08, 0.11), vec3(0.96, 0.94, 0.84), lit) * glow;
	ALPHA = mix(0.25, 1.0, lit);
}"""

var active: bool = false
var star_alpha: float = 0.0
var clouds_shown: int = 0
var raining: bool = false
var snowing: bool = false
var flash: float = 0.0             # Aufhellung durch einen Blitz 0…1 (klingt in 0,25 s ab)
var _dome := Node3D.new()          # dreht sich mit den Sternen
var _stars := MultiMeshInstance3D.new()
var _lines := MeshInstance3D.new()
var _moon := MeshInstance3D.new()
var _sun := MeshInstance3D.new()
var _clouds := MultiMeshInstance3D.new()
var _rain := CPUParticles3D.new()
var _star_mat := StandardMaterial3D.new()
var _line_mat := StandardMaterial3D.new()
var _moon_mat := ShaderMaterial.new()
var _sun_mat := StandardMaterial3D.new()
var _cloud_mat := StandardMaterial3D.new()
var _rain_mat := StandardMaterial3D.new()
var _built: String = ""
var _cloud_base: Array = []        # feste Wolkenplätze (x, z in −1…1, Höhe, Größe)
var _rain_snow: int = -1           # 0 Regen, 1 Schnee (zuletzt eingestellt)


func _init() -> void:
	name = "SkyView"
	add_child(_dome)
	for m in [_star_mat, _line_mat, _sun_mat, _cloud_mat, _rain_mat]:
		var sm: StandardMaterial3D = m
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.disable_fog = true
		sm.disable_receive_shadows = true
	for m in [_star_mat, _sun_mat, _cloud_mat, _rain_mat]:
		(m as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_star_mat.vertex_color_use_as_albedo = true
	_cloud_mat.vertex_color_use_as_albedo = true
	_line_mat.albedo_color = Color(0.45, 0.62, 0.95, 0.0)
	_sun_mat.albedo_color = Color(1.0, 0.95, 0.75, 1.0)
	# weiche runde Flecken für Sonne und Wolken (ohne Bilddatei)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	_cloud_mat.albedo_texture = tex
	_sun_mat.albedo_texture = tex
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stars.material_override = _star_mat
	_dome.add_child(_stars)
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.material_override = _line_mat
	_dome.add_child(_lines)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var sh := Shader.new()
	sh.code = MOON_SHADER
	_moon_mat.shader = sh
	_moon.mesh = quad
	_moon.material_override = _moon_mat
	_moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_moon)
	_sun.mesh = quad
	_sun.material_override = _sun_mat
	_sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sun)
	# Wolken: feste Plätze aus einem festen Strom (nur Darstellung, kein Spielzufall)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261219
	var cm := MultiMesh.new()
	cm.transform_format = MultiMesh.TRANSFORM_3D
	cm.use_colors = true
	cm.mesh = quad
	cm.instance_count = CLOUDS
	for i in CLOUDS:
		_cloud_base.append([rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(0.2, 0.3), rng.randf_range(0.07, 0.15)])
		cm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
		cm.set_instance_color(i, Color(1, 1, 1, 0))
	_clouds.multimesh = cm
	_clouds.material_override = _cloud_mat
	_clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_clouds)
	# Niederschlag
	_rain.emitting = false
	_rain.amount = 500
	_rain.lifetime = 1.2
	_rain.local_coords = false
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(16.0, 0.5, 16.0)
	_rain.spread = 2.0
	_rain.material_override = _rain_mat
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain)
	visible = false


func _build_stars(field: StarField) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	mm.mesh = q
	mm.instance_count = field.stars.size()
	var pos: Array = []
	for i in field.stars.size():
		var s: Dictionary = field.stars[i]
		var ra := float(s["ra"])
		var dec := float(s["dec"])
		var mag := float(s["mag"])
		# gespiegelt abgelegt (−y), siehe Kopf
		var p := Vector3(cos(dec) * cos(ra), -cos(dec) * sin(ra), sin(dec))
		pos.append(p)
		var size := 0.0035 + 0.006 * mag
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(size, size, size)), p))
		mm.set_instance_color(i, Color(1.0, 1.0, 0.95, clampf(0.35 + 0.65 * mag, 0.0, 1.0)))
	_stars.multimesh = mm
	var im := ImmediateMesh.new()
	var any := false
	for c in field.constellations:
		for ln in c["lines"]:
			if not any:
				im.surface_begin(Mesh.PRIMITIVE_LINES)
				any = true
			im.surface_add_vertex(pos[int(ln[0])] * 0.999)
			im.surface_add_vertex(pos[int(ln[1])] * 0.999)
	if any:
		im.surface_end()
	_lines.mesh = im
	_built = field.fingerprint()


## Drehung der Himmelskugel: bildet die (gespiegelten) Sternörter auf Weltrichtungen ab (wie SkyModel.star_vector).
static func dome_basis(latitude_deg: float, year_fraction: float, time_of_day: float) -> Basis:
	var th := TAU * (time_of_day - 0.5) + TAU * year_fraction
	var c := cos(th)
	var s := sin(th)
	var cl := cos(deg_to_rad(latitude_deg))
	var sl := sin(deg_to_rad(latitude_deg))
	return Basis(Vector3(s, cl * c, sl * c), Vector3(c, -cl * s, -sl * s), Vector3(0.0, sl, -cl))


## Einmal je Bild. cam_pos = Ort der Kamera, focus = Blickziel am Boden, far = Sichtweite der Kamera.
func update(dn: DayNightSystem, climate, now: float, cam_pos: Vector3, focus: Vector3, far: float) -> void:
	active = dn != null and dn.seasons
	visible = active
	if not active:
		_rain.emitting = false
		star_alpha = 0.0
		clouds_shown = 0
		raining = false
		flash = 0.0
		return
	if _built != dn.stars.fingerprint():
		_build_stars(dn.stars)
	var yf := dn.calendar.year_fraction(now)
	var tod := dn.time_of_day(now)
	var r := maxf(far, 50.0) * 0.85
	position = cam_pos
	# Sterne
	star_alpha = dn.star_visibility(now)
	var cloud := 0.0
	var rain := 0.0
	var snow := false
	var wind := Vector3.ZERO
	if climate != null and climate.enabled:
		cloud = float(climate.weather.cloud)
		rain = float(climate.weather.rain_mm_h)
		snow = bool(climate.weather.snowing)
		var wd := deg_to_rad(float(climate.weather.wind_dir_deg))
		# Windrichtung = woher er weht (Azimut: 0 Süden +Z, 90° Westen +X) → Wolken ziehen in die Gegenrichtung
		wind = -Vector3(sin(wd), 0.0, cos(wd)) * float(climate.weather.wind_m_s)
		var lf: Dictionary = climate.last_flash
		flash = clampf(1.0 - (now - float(lf.get("t", -99.0))) / 0.25, 0.0, 1.0) if not lf.is_empty() else 0.0
	_dome.transform = Transform3D(dome_basis(dn.sky.latitude_deg, yf, tod).scaled(Vector3(r, r, r)), Vector3.ZERO)
	var sa := star_alpha * clampf(1.0 - cloud, 0.0, 1.0)      # eine geschlossene Wolkendecke verdeckt die Sterne
	_stars.visible = sa > 0.01
	_lines.visible = sa > 0.01
	_star_mat.albedo_color = Color(1, 1, 1, sa)
	_line_mat.albedo_color = Color(0.45, 0.62, 0.95, 0.4 * sa)
	# Sonne und Mond
	var sv := dn.sky.sun_vector(yf, tod)
	_sun.visible = sv.y > -0.03
	_sun.position = sv * r * 0.98
	var ss := r * 0.05
	_sun.scale = Vector3(ss, ss, ss)
	_sun_mat.albedo_color = Color(1.0, 0.93 - 0.25 * clampf(1.0 - sv.y * 3.0, 0.0, 1.0), 0.7 - 0.4 * clampf(1.0 - sv.y * 3.0, 0.0, 1.0), 1.0 - 0.8 * cloud)
	var phase := dn.moon_phase(now)
	var mv := dn.sky.moon_vector(yf, tod, phase)
	_moon.visible = mv.y > -0.03
	_moon.position = mv * r * 0.96
	var ms := r * 0.028
	_moon.scale = Vector3(ms, ms, ms)
	if is_inside_tree() and _moon.visible:
		_moon.look_at(_moon.global_position * 2.0 - cam_pos, Vector3.UP)
		var local := _moon.global_transform.basis.orthonormalized().inverse() * (sv - mv)
		_moon_mat.set_shader_parameter("sun_angle", atan2(local.y, local.x))
	_moon_mat.set_shader_parameter("phase", phase)
	_moon_mat.set_shader_parameter("glow", (0.55 + 0.45 * star_alpha) * (1.0 - 0.7 * cloud))
	# Wolken: Anzahl nach Bewölkung, ziehen mit dem Wind, grauer bei Regen
	clouds_shown = int(round(float(CLOUDS) * clampf(cloud, 0.0, 1.0)))
	var mm := _clouds.multimesh
	var gray := lerpf(1.0, 0.55, clampf(rain / 6.0, 0.0, 1.0)) * (0.35 + 0.65 * maxf(dn.clear_sky_light(now), 0.15))
	var drift := wind * now * 0.02 / maxf(r, 1.0)
	for i in CLOUDS:
		if i >= clouds_shown:
			mm.set_instance_color(i, Color(1, 1, 1, 0))
			continue
		var b: Array = _cloud_base[i]
		var x := wrapf(float(b[0]) + drift.x, -1.0, 1.0) * 0.8 * r
		var z := wrapf(float(b[1]) + drift.z, -1.0, 1.0) * 0.8 * r
		var size := float(b[3]) * r * 2.0
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(size, size * 0.45, size)), Vector3(x, float(b[2]) * r, z)))
		mm.set_instance_color(i, Color(gray, gray, gray * 1.03, 0.7))
	# Regen und Schnee um das Blickziel
	raining = rain > 0.3
	snowing = raining and snow
	var mode := 1 if snow else 0
	if raining and mode != _rain_snow:
		_rain_snow = mode
		var q := QuadMesh.new()
		q.size = Vector2(0.09, 0.09) if snow else Vector2(0.025, 0.55)
		_rain.mesh = q
		_rain.gravity = Vector3.ZERO
		_rain.initial_velocity_min = 1.6 if snow else 13.0
		_rain.initial_velocity_max = 2.4 if snow else 16.0
		_rain.lifetime = 6.0 if snow else 1.2
		_rain.emission_box_extents = Vector3(16.0, 3.0 if snow else 0.5, 16.0)
	if raining:
		if is_inside_tree():
			_rain.global_position = focus + Vector3(0.0, 8.0 if snow else 12.0, 0.0)
		_rain.direction = (Vector3.DOWN + wind * (0.06 if snow else 0.02)).normalized()
		var ra := clampf(rain / 8.0, 0.25, 1.0)
		_rain_mat.albedo_color = Color(0.95, 0.96, 1.0, 0.85) if snow else Color(0.72, 0.8, 0.95, 0.35 + 0.35 * ra)
	_rain.emitting = raining and is_inside_tree()
