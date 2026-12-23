class_name AdmiralsIsland
extends Landmark
## The hideout of the Crab Admiral, who rules the crab navy. It is only on the map once the sea chart is
## complete, and then everybody can see from the start where it is.


# There is nobody to visit yet.
func can_visit() -> bool:
	return false


func get_hint() -> String:
	return "The admiral's flagship is out at sea"


func get_symbol() -> Symbol:
	return Symbol.ADMIRAL
