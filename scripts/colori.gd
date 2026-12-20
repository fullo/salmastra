class_name Colori
## Tavolozza della Salina: bronzo, sale bianco, sabbia ocra, rame e ambra.

const SABBIA := Color(0.7, 0.5, 0.3)
const SABBIA_SCURA := Color(0.55, 0.4, 0.24)
const SALE := Color(0.86, 0.84, 0.8)
const SALE_FRAGILE := Color(0.86, 0.74, 0.62)
const BRONZO := Color(0.62, 0.42, 0.2)
const AMBRA := Color(1.0, 0.68, 0.22)
const RAME := Color(0.72, 0.4, 0.24)
const VIOLA := Color(0.56, 0.3, 0.82)
const LEGNO := Color(0.36, 0.26, 0.18)


static func materiale(c: Color, emissione := 0.0, trasparenza := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, trasparenza)
	m.roughness = 0.85
	if emissione > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emissione
	if trasparenza < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
