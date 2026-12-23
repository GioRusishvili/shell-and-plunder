class_name AdmiralsIsland
extends Landmark
## The hideout of the Crab Admiral, who rules the crab navy. It is only on the map once the sea chart is
## complete, and then everybody can see from the start where it is.


## Whether the flagship is still afloat. The main scene switches this off once it is sunk.
var is_guarded: bool = true


# There is nobody to visit yet.
func can_visit() -> bool:
	return false


func get_hint() -> String:
	return "The flagship guards this island" if is_guarded else "The admiral is hiding"


func get_symbol() -> Symbol:
	return Symbol.ADMIRAL
