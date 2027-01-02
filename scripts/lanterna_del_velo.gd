extends "res://scripts/lanterna_segreta.gd"
## La lanterna che tiene su il velo d'ombra (velo.gd). Si accende come quelle segrete, ma solo con la Torcia, non è un
## segreto e non dà premi.

var velo: Node2D


func _ready() -> void:
	super()
	remove_from_group("lanterna_segreta")  # così non l'accende l'Eco e non conta fra i segreti
	remove_from_group("lanterna_con_premio")
	appesa = "velo"
	scale = Vector2(1.4, 1.4)
	set_meta("raggio", 44.0)


func _dai_premio() -> void:
	velo.apri()


func _aiuta() -> void:
	velo._di_che_cosa_manca()
