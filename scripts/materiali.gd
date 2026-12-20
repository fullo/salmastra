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


static func sabbia(mezza_altezza := 1.0, crosta := 1.0) -> ShaderMaterial:
	return _shader("roccia", {"mezza_altezza": mezza_altezza, "crosta": crosta})


static func sale(mezza_altezza := 1.0) -> ShaderMaterial:
	return _shader("roccia", {
		"col_chiaro": Color(0.86, 0.80, 0.70), "col_medio": Color(0.74, 0.66, 0.56),
		"col_scuro": Color(0.55, 0.47, 0.40), "col_crepa": Color(0.32, 0.24, 0.2),
		"mezza_altezza": mezza_altezza, "cella": 0.9})


static func sale_incrinato(mezza_altezza := 1.0) -> ShaderMaterial:
	return _shader("roccia", {
		"col_chiaro": Color(0.84, 0.72, 0.62), "col_medio": Color(0.72, 0.6, 0.52),
		"mezza_altezza": mezza_altezza, "crepe": 1.0, "cella": 0.7})


static func metallo(usura := 0.7) -> ShaderMaterial:
	return _shader("metallo", {"usura": usura})


static func cristallo(energia := 2.2) -> ShaderMaterial:
	return _shader("cristallo", {"energia": energia})
