class_name PostureBar
extends HealthBar
## Barra branca sob a vida do mini-chefe: cheia, ele cai de joelhos.

var posture: Posture


func ratio() -> float:
	return posture.ratio()
