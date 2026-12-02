extends PruebaBase
## Hito 2: 1000 generaciones por especie. La suma siempre es exacta, ninguna stat baja
## de 20 y el perfil (Alta > Normal > Baja) siempre se respeta.

const GENERACIONES: int = 1000


func ejecutar() -> void:
	var catalogo: Node = autoload("Catalogo")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261202
	var total_generaciones: int = 0
	var fallos_suma: int = 0
	var fallos_perfil: int = 0
	var fallos_minimo: int = 0
	var vacios: int = 0

	print("")
	print("%-13s %5s  %-28s  %s" % ["Especie", "Total", "PS máx (mín/prom/máx)", "Ejemplo"])
	for id: StringName in catalogo.ids_especies():
		var especie: DinoEspecie = catalogo.obtener_especie(id)
		var ps_min: int = 9999
		var ps_max: int = 0
		var ps_suma: int = 0
		var ejemplo: Dictionary[String, int] = {}
		for i: int in GENERACIONES:
			var stats: Dictionary[String, int] = GeneradorStats.generar(especie, rng)
			total_generaciones += 1
			if stats.is_empty():
				vacios += 1
				continue
			var suma: int = 0
			for stat: String in DinoEspecie.STATS:
				suma += stats[stat]
				if stats[stat] < Balance.STAT_MINIMA:
					fallos_minimo += 1
			if suma != especie.total_stats:
				fallos_suma += 1
			if not GeneradorStats.cumple_perfil(especie, stats):
				fallos_perfil += 1
			var ps: int = GeneradorStats.ps_maximos(stats)
			ps_min = mini(ps_min, ps)
			ps_max = maxi(ps_max, ps)
			ps_suma += ps
			if i == 0:
				ejemplo = stats
		print("%-13s %5d  %3d / %5.1f / %3d          %s" % [especie.nombre, especie.total_stats,
			ps_min, float(ps_suma) / GENERACIONES, ps_max, _texto_stats(ejemplo)])

	print("")
	comprobar(vacios == 0, "%d generaciones no produjeron resultado" % vacios)
	comprobar(fallos_suma == 0, "%d generaciones con suma distinta del total" % fallos_suma)
	comprobar(fallos_perfil == 0, "%d generaciones que no respetan el perfil" % fallos_perfil)
	comprobar(fallos_minimo == 0, "%d stats por debajo de %d" % [fallos_minimo, Balance.STAT_MINIMA])
	print("Generaciones: %d (%d por especie)" % [total_generaciones, GENERACIONES])

	# Dos partidas distintas producen stats distintas (aleatorio por partida).
	var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
	var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_a.seed = 1
	rng_b.seed = 2
	var especies: Array[DinoEspecie] = []
	for id: StringName in catalogo.ids_especies():
		especies.append(catalogo.obtener_especie(id))
	var partida_a: Dictionary = GeneradorStats.generar_todas(especies, rng_a)
	var partida_b: Dictionary = GeneradorStats.generar_todas(especies, rng_b)
	comprobar(partida_a.size() == 14, "generar_todas debe devolver 14 especies")
	comprobar(partida_a != partida_b, "Dos partidas con semillas distintas no deberían ser idénticas")


func _texto_stats(stats: Dictionary[String, int]) -> String:
	var partes: PackedStringArray = []
	for stat: String in DinoEspecie.STATS:
		partes.append("%s %d" % [DinoEspecie.NOMBRES_STATS[stat], stats.get(stat, 0)])
	return ", ".join(partes)
