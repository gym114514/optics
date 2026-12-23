class_name SiteInteractable
extends Area3D

@export var station_id: String
@export var station_name: String

func interact(interface: CanvasLayer) -> void:
	interface.call("open_station", station_id)
