# SceneVisuals.gd — Monta o visual do aeroporto e anima o ciclo dia/noite.
# Em _ready() remove as primitivas temporárias da v0.1 e constrói o
# aeroporto detalhado com ModelFactory (terminal, torre, hangar, pista
# com marcações, 2 aeronaves com pintura, veículos de solo, pessoas,
# árvores, postes, biruta e nuvens). Em _process() move o sol conforme
# o relógio do jogo (TimeManager), muda as cores do céu, acende as
# luzes à noite e faz as nuvens derivarem.
# Não toca em economia, saves, missões ou pacotes — só visual.
class_name SceneVisuals
extends Node3D

# Paleta do céu por hora: [hora, cor_topo, cor_horizonte, cor_sol, energia_sol, energia_ambiente]
const CHAVES_CEU: Array = [
	[0.0, Color(0.02, 0.04, 0.12), Color(0.10, 0.14, 0.30), Color(0.60, 0.70, 1.0), 0.12, 0.22],
	[5.0, Color(0.02, 0.04, 0.12), Color(0.10, 0.14, 0.30), Color(0.60, 0.70, 1.0), 0.12, 0.22],
	[6.5, Color(0.35, 0.40, 0.75), Color(1.0, 0.60, 0.35), Color(1.0, 0.70, 0.45), 0.85, 0.40],
	[9.0, Color(0.20, 0.50, 0.95), Color(0.65, 0.85, 1.0), Color(1.0, 0.98, 0.90), 1.15, 0.60],
	[16.0, Color(0.20, 0.50, 0.95), Color(0.65, 0.85, 1.0), Color(1.0, 0.98, 0.90), 1.15, 0.60],
	[18.0, Color(0.30, 0.35, 0.70), Color(1.0, 0.55, 0.30), Color(1.0, 0.65, 0.40), 0.80, 0.38],
	[19.5, Color(0.02, 0.04, 0.12), Color(0.10, 0.14, 0.30), Color(0.60, 0.70, 1.0), 0.12, 0.22],
	[24.0, Color(0.02, 0.04, 0.12), Color(0.10, 0.14, 0.30), Color(0.60, 0.70, 1.0), 0.12, 0.22],
]

var _sol: DirectionalLight3D = null
var _ambiente: WorldEnvironment = null
var _ceu_material: ProceduralSkyMaterial = null
var _nuvens: Array[Node3D] = []
var _velocidade_nuvens: Array[float] = []
var _biruta_cone: Node3D = null
var _materiais_luz_pista: Array[StandardMaterial3D] = []
var _materiais_lampadas: Array[StandardMaterial3D] = []
var _material_vidro_aceso: StandardMaterial3D = null
var _materiais_beacon: Array[StandardMaterial3D] = []
var _tempo: float = 0.0


func _ready() -> void:
	_sol = get_parent().get_node_or_null("Sol") as DirectionalLight3D
	_ambiente = get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if _ambiente != null and _ambiente.environment != null and _ambiente.environment.sky != null:
		_ceu_material = _ambiente.environment.sky.sky_material as ProceduralSkyMaterial
		# Névoa leve para dar profundidade à cena.
		_ambiente.environment.fog_enabled = true
		_ambiente.environment.fog_light_color = Color(0.75, 0.85, 1.0)
		_ambiente.environment.fog_density = 0.008
	_construir_aeroporto()


func _construir_aeroporto() -> void:
	var aeroporto := get_parent().get_node_or_null("Aeroporto") as Node3D
	if aeroporto == null:
		push_warning("SceneVisuals: nó Aeroporto não encontrado.")
		return
	# Remove as primitivas temporárias da v0.1.
	for filho in aeroporto.get_children():
		filho.queue_free()

	var grama := VisualPalette.mat(Color(0.22, 0.55, 0.24), 1.0)
	var concreto := VisualPalette.mat(Color(0.62, 0.63, 0.66), 0.95)

	# Chão de grama + pátio de concreto em volta do terminal e dos aviões.
	aeroporto.add_child(ModelFactory.caixa(Vector3(60, 1, 60), grama, Vector3(0, -0.5, 0)))
	aeroporto.add_child(ModelFactory.caixa(Vector3(30, 0.12, 26), concreto, Vector3(-6, 0.02, 6)))

	# Pista com marcações, números e luzes de borda.
	aeroporto.add_child(ModelFactory.build_runway())

	# Terminal, torre e hangar (mesmas posições da v0.1).
	var terminal := ModelFactory.build_terminal()
	terminal.position = Vector3(-12, 0, 0)
	aeroporto.add_child(terminal)
	var torre := ModelFactory.build_tower()
	torre.position = Vector3(12, 0, -12)
	aeroporto.add_child(torre)
	var hangar := ModelFactory.build_hangar()
	hangar.position = Vector3(12, 0, 10)
	aeroporto.add_child(hangar)

	# Duas aeronaves estacionadas com pinturas diferentes.
	var aviao1 := ModelFactory.build_aircraft(Color(0.08, 0.35, 0.85), Color(0.95, 0.5, 0.1))
	aviao1.position = Vector3(0, 0, 8)
	aviao1.rotation_degrees.y = -30.0
	aeroporto.add_child(aviao1)
	var aviao2 := ModelFactory.build_aircraft(Color(0.05, 0.55, 0.45), Color(0.95, 0.8, 0.15))
	aviao2.position = Vector3(7, 0, 19)
	aviao2.rotation_degrees.y = 150.0
	aeroporto.add_child(aviao2)

	# Veículos de solo perto do avião principal.
	var carrinho := ModelFactory.build_baggage_cart()
	carrinho.position = Vector3(-3.5, 0, 11.5)
	carrinho.rotation_degrees.y = 20.0
	aeroporto.add_child(carrinho)
	var caminhao := ModelFactory.build_fuel_truck()
	caminhao.position = Vector3(3.8, 0, 12.5)
	caminhao.rotation_degrees.y = -60.0
	aeroporto.add_child(caminhao)

	# Pessoas perto da entrada do terminal e do avião.
	var cores_camisa: Array[Color] = [
		Color(0.9, 0.25, 0.2), Color(0.1, 0.45, 0.9), Color(0.95, 0.75, 0.15),
		Color(0.2, 0.7, 0.3), Color(0.75, 0.3, 0.7), Color(0.95, 0.5, 0.1),
		Color(0.15, 0.6, 0.75), Color(0.9, 0.9, 0.9),
	]
	var posicoes_pessoas: Array[Vector3] = [
		Vector3(-11, 0, 6.5), Vector3(-9.5, 0, 7.0), Vector3(-13, 0, 6.8),
		Vector3(-10, 0, 5.6), Vector3(-14.5, 0, 5.8), Vector3(-8.5, 0, 6.2),
		Vector3(-4.5, 0, 9.5), Vector3(-1.0, 0, 13.5),
	]
	for i in range(posicoes_pessoas.size()):
		var pessoa := ModelFactory.build_person(cores_camisa[i % cores_camisa.size()])
		pessoa.position = posicoes_pessoas[i]
		pessoa.rotation_degrees.y = randf() * 360.0
		pessoa.scale = Vector3.ONE * randf_range(0.92, 1.08)
		aeroporto.add_child(pessoa)

	# Árvores nas bordas do terreno.
	for pos_arvore in [Vector3(-25, 0, -20), Vector3(25, 0, -20), Vector3(-26, 0, 20),
			Vector3(26, 0, 20), Vector3(-20, 0, -25), Vector3(20, 0, 25), Vector3(-27, 0, -2), Vector3(27, 0, -2)]:
		var arvore := ModelFactory.build_tree()
		arvore.position = pos_arvore
		arvore.scale = Vector3.ONE * randf_range(0.9, 1.4)
		aeroporto.add_child(arvore)

	# Postes de iluminação do pátio.
	for pos_poste in [Vector3(-6, 0, 14), Vector3(6, 0, 14), Vector3(-16, 0, -8),
			Vector3(16, 0, 2), Vector3(0, 0, -18)]:
		var poste := ModelFactory.build_light_pole()
		poste.position = pos_poste
		aeroporto.add_child(poste)

	# Biruta perto da pista.
	var biruta := ModelFactory.build_windsock()
	biruta.position = Vector3(-6.5, 0, -16)
	aeroporto.add_child(biruta)
	_biruta_cone = biruta.get_node_or_null("Cone") as Node3D

	# Nuvens no céu (derivam com o vento em _process).
	var posicoes_nuvens: Array[Vector3] = [
		Vector3(-30, 28, -15), Vector3(-10, 32, -25), Vector3(12, 27, -18),
		Vector3(28, 31, 5), Vector3(-25, 30, 18), Vector3(5, 34, 22), Vector3(22, 29, -28),
	]
	for pos_nuvem in posicoes_nuvens:
		var nuvem := ModelFactory.build_cloud()
		nuvem.position = pos_nuvem
		nuvem.scale = Vector3.ONE * randf_range(1.0, 1.8)
		aeroporto.add_child(nuvem)
		_nuvens.append(nuvem)
		_velocidade_nuvens.append(randf_range(0.4, 0.9))

	_preparar_materiais_noturnos()


## Dá a cada luz um material próprio (cópia) para poder acender/apagar
## à noite sem afetar outros objetos que usam o material compartilhado.
func _preparar_materiais_noturnos() -> void:
	for luz in get_tree().get_nodes_in_group("luzes_pista"):
		var mi := luz as MeshInstance3D
		if mi != null:
			var m := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
			mi.set_surface_override_material(0, m)
			_materiais_luz_pista.append(m)
	for lampada in get_tree().get_nodes_in_group("lampadas_patio"):
		var mi := lampada as MeshInstance3D
		if mi != null:
			var m := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
			mi.set_surface_override_material(0, m)
			_materiais_lampadas.append(m)
	var janelas := get_parent().get_node_or_null("Aeroporto/TerminalDetalhado/JanelasAcesas") as MeshInstance3D
	if janelas != null:
		var m := VisualPalette.vidro_aceso().duplicate() as StandardMaterial3D
		janelas.set_surface_override_material(0, m)
		_material_vidro_aceso = m
	# Beacons das aeronaves e luz da torre (localizados por nome).
	_coletar_beacons(get_parent().get_node_or_null("Aeroporto"))


func _coletar_beacons(no: Node) -> void:
	if no == null:
		return
	if no.name == "Beacon" or no.name == "LuzObstaculo":
		var mi := no as MeshInstance3D
		if mi != null:
			var m := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
			mi.set_surface_override_material(0, m)
			_materiais_beacon.append(m)
	for filho in no.get_children():
		_coletar_beacons(filho)


func _process(delta: float) -> void:
	_tempo += delta
	var hora := _hora_atual()
	_atualizar_sol_e_ceu(hora)
	_atualizar_luzes_noturnas(hora)
	# Nuvens derivam e voltam do outro lado.
	for i in range(_nuvens.size()):
		var nuvem := _nuvens[i]
		nuvem.position.x += _velocidade_nuvens[i] * delta
		if nuvem.position.x > 48.0:
			nuvem.position.x = -48.0
	# Biruta gira devagar com o vento.
	if _biruta_cone != null:
		_biruta_cone.get_parent().rotation.y += delta * 0.15


## Hora atual do jogo (0–24); 10h como padrão se o relógio não existir.
func _hora_atual() -> float:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.get("time_manager") != null:
		return float(gm.time_manager.hora)
	return 10.0


## Interpola a paleta do céu entre os quadros-chave e posiciona o sol.
func _atualizar_sol_e_ceu(hora: float) -> void:
	var anterior: Array = CHAVES_CEU[0]
	var proximo: Array = CHAVES_CEU[CHAVES_CEU.size() - 1]
	for i in range(CHAVES_CEU.size() - 1):
		if hora >= float(CHAVES_CEU[i][0]) and hora <= float(CHAVES_CEU[i + 1][0]):
			anterior = CHAVES_CEU[i]
			proximo = CHAVES_CEU[i + 1]
			break
	var duracao: float = float(proximo[0]) - float(anterior[0])
	var t: float = 0.0
	if duracao > 0.0:
		t = clampf((hora - float(anterior[0])) / duracao, 0.0, 1.0)
	var cor_topo: Color = (anterior[1] as Color).lerp(proximo[1] as Color, t)
	var cor_horizonte: Color = (anterior[2] as Color).lerp(proximo[2] as Color, t)
	var cor_sol: Color = (anterior[3] as Color).lerp(proximo[3] as Color, t)
	var energia_sol: float = lerpf(float(anterior[4]), float(proximo[4]), t)
	var energia_ambiente: float = lerpf(float(anterior[5]), float(proximo[5]), t)

	if _ceu_material != null:
		_ceu_material.sky_top_color = cor_topo
		_ceu_material.sky_horizon_color = cor_horizonte
		_ceu_material.ground_bottom_color = cor_topo.darkened(0.5)
		_ceu_material.ground_horizon_color = cor_horizonte
	if _ambiente != null and _ambiente.environment != null:
		_ambiente.environment.ambient_light_energy = energia_ambiente
	if _sol != null:
		_sol.light_color = cor_sol
		_sol.light_energy = energia_sol
		# Sol nasce no leste, se põe no oeste; à noite fica baixo (lua).
		var progresso_dia: float = clampf((hora - 6.0) / 12.0, 0.0, 1.0)
		var elevacao: float = 12.0 + 55.0 * sin(PI * progresso_dia)
		var azimute: float = lerpf(-115.0, 115.0, progresso_dia)
		if hora < 5.0 or hora >= 19.0:
			elevacao = 28.0
			azimute = -60.0
		_sol.rotation_degrees = Vector3(-elevacao, azimute, 0.0)


## Acende/apaga luzes conforme a noite chega; beacons piscam.
func _atualizar_luzes_noturnas(hora: float) -> void:
	var noite: float = 0.0
	if hora < 5.0 or hora >= 19.0:
		noite = 1.0
	elif hora < 6.5:
		noite = 1.0 - (hora - 5.0) / 1.5
	elif hora >= 18.0:
		noite = (hora - 18.0) / 1.5
	noite = clampf(noite, 0.0, 1.0)
	for m in _materiais_luz_pista:
		m.emission_energy_multiplier = 0.15 + 2.5 * noite
	for m in _materiais_lampadas:
		m.emission_energy_multiplier = 0.2 + 3.0 * noite
	if _material_vidro_aceso != null:
		_material_vidro_aceso.emission_energy_multiplier = 1.8 * noite
	var pisca: float = 3.0 if sin(_tempo * 4.0) > 0.0 else 0.15
	for m in _materiais_beacon:
		m.emission_energy_multiplier = lerpf(2.0, pisca, noite)
