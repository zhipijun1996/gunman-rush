extends Damageable
## Neutral wildlife. Even a direct skill query cannot earn a hit or apply status.
func can_receive_effects() -> bool:
	return false

func receive_damage(_context: Dictionary) -> bool:
	return false
