class_name Materiali
## Materiali condivisi della Salina, creati una volta sola.

static var _cache := {}


static func _shader(nome: String, parametri := {}) -> ShaderMaterial:
	var chiave := nome + str(parametri)
	if _cache.has(chiave):
		return _cache[chiave]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % nome)
	for k in parametri:
		m.set_shader_parameter(k, parametri[k])
	_cache[chiave] = m
	return m


static func sabbia() -> ShaderMaterial:
	return _shader("roccia")


static func sale() -> ShaderMaterial:
	return _shader("roccia", {
		"col_a": Color(0.80, 0.70, 0.60), "col_b": Color(0.92, 0.84, 0.74),
		"col_scuro": Color(0.45, 0.36, 0.40), "scala_strati": 4.0})


static func sale_incrinato() -> ShaderMaterial:
	return _shader("roccia", {
		"col_a": Color(0.80, 0.68, 0.62), "col_b": Color(0.92, 0.82, 0.74),
		"col_scuro": Color(0.4, 0.25, 0.35), "crepe": 1.0})


static func metallo(usura := 0.5) -> ShaderMaterial:
	return _shader("metallo", {"usura": usura})


static func cristallo(energia := 2.2) -> ShaderMaterial:
	return _shader("cristallo", {"energia": energia})
