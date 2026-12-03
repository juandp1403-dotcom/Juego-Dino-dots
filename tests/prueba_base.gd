class_name PruebaBase
extends SceneTree
## Base para las pruebas headless:
##   godot --headless --path . -s res://tests/<prueba>.gd
## Termina con código 0 si todo pasa y 1 si algo falla.

var _comprobaciones: int = 0
var _fallos: int = 0


func _initialize() -> void:
	# Se espera un cuadro para que los autoloads terminen su _ready().
	await process_frame
	print("== %s ==" % get_script().resource_path.get_file())
	await ejecutar()
	# Que el audio suelte lo que suena antes de salir.
	autoload("Sonido").callar_todo()
	await create_timer(0.2, true, false, true).timeout
	print("-- %d comprobaciones, %d fallos --" % [_comprobaciones, _fallos])
	print("RESULTADO: %s" % ("OK" if _fallos == 0 else "FALLO"))
	quit(0 if _fallos == 0 else 1)


## Las pruebas concretas sobrescriben este método.
func ejecutar() -> void:
	pass


func comprobar(condicion: bool, mensaje: String) -> bool:
	_comprobaciones += 1
	if not condicion:
		_fallos += 1
		printerr("  FALLO: " + mensaje)
	return condicion


func autoload(nombre: String) -> Node:
	return root.get_node_or_null(nombre)
