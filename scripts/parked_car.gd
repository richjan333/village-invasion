@tool
class_name ParkedCar
extends Prop
# A car at the kerb that is also cover (milestone 6, editable): the aliens' bolts stop at it and Kája can crouch behind it (C). Stored in scenes/scenery.tscn.
# Move / rotate it like any prop; `cover_half` is half the length of the cover range along x (the game reads the car's x when it starts).

@export var cover_half := 1.7
