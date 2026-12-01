@tool
extends Node3D

const Exhibit = preload("res://actors/cargo/exhibit.gd")
const ExhibitScene = preload("res://actors/cargo/exhibit.tscn")
const Manifest = preload("res://levels/alderwick/manifest.gd")

var pieces: Array[Exhibit] = []


func _ready() -> void:
	for entry in Manifest.entries():
		var exhibit := ExhibitScene.instantiate() as Exhibit
		exhibit.name = entry.kind
		exhibit.configure(entry)
		add_child(exhibit)
		pieces.append(exhibit)
