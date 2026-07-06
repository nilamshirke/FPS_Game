extends TextureRect

func update_mask(health_scalar):
	modulate.a = 1 - health_scalar
