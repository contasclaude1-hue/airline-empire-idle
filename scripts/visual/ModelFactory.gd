# ModelFactory.gd — Modelos 3D procedurais do Airline Empire.
# Tudo é construído com primitivas do próprio Godot (caixas, cilindros,
# esferas) combinadas em modelos reconhecíveis: aeronaves com pintura,
# terminal com vidros e letreiro, torre, hangar, pista com marcações,
# veículos de solo, pessoas, árvores e nuvens.
# Nenhum modelo baixado: arte 100% original, sem risco de licença.
# Desempenho: malhas simples (poucos segmentos), materiais compartilhados
# via VisualPalette e sombras desligadas nas peças pequenas.
class_name ModelFactory
extends RefCounted


# ---------------------------------------------------------------- helpers

static func _mesh_instancia(mesh: Mesh, material: Material, pos: Vector3, sombra: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if material != null:
		mi.set_surface_override_material(0, material)
	mi.position = pos
	if not sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func caixa(tamanho: Vector3, material: Material, pos: Vector3 = Vector3.ZERO, sombra: bool = true) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	return _mesh_instancia(mesh, material, pos, sombra)


static func cilindro(raio_topo: float, raio_base: float, altura: float, material: Material, pos: Vector3 = Vector3.ZERO, segmentos: int = 14, sombra: bool = true) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio_topo
	mesh.bottom_radius = raio_base
	mesh.height = altura
	mesh.radial_segments = segmentos
	return _mesh_instancia(mesh, material, pos, sombra)


static func esfera(raio: float, material: Material, pos: Vector3 = Vector3.ZERO, sombra: bool = true) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = raio
	mesh.height = raio * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	return _mesh_instancia(mesh, material, pos, sombra)


static func rot_x(no: Node3D, graus: float) -> Node3D:
	no.rotation_degrees.x = graus
	return no


static func rot_y(no: Node3D, graus: float) -> Node3D:
	no.rotation_degrees.y = graus
	return no


static func rot_z(no: Node3D, graus: float) -> Node3D:
	no.rotation_degrees.z = graus
	return no


static func letreiro(texto: String, tamanho_fonte: int, cor: Color, pos: Vector3, rot_y_graus: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tamanho_fonte
	l.pixel_size = 0.005
	l.modulate = cor
	l.outline_size = 12
	l.outline_modulate = Color(0.05, 0.1, 0.25)
	l.shaded = false
	l.position = pos
	l.rotation_degrees.y = rot_y_graus
	return l


# ------------------------------------------------------------- aeronave

## Aeronave completa: fuselagem, nariz, cone de cauda, cockpit, fileira
## de janelas, faixa da pintura, asas em flecha com winglets, motores,
## cauda vertical/horizontal, trem de pouso e luz de navegação.
## `pintura` = cor principal da fuselagem; `destaque` = cor da cauda/asa.
static func build_aircraft(pintura: Color, destaque: Color) -> Node3D:
	var aviao := Node3D.new()
	aviao.name = "AviaoDetalhado"
	var branco := VisualPalette.mat(Color(0.96, 0.97, 0.99), 0.35, 0.25)
	var cor_pintura := VisualPalette.mat(pintura, 0.35, 0.3)
	var cor_destaque := VisualPalette.mat(destaque, 0.45, 0.2)
	var escuro := VisualPalette.mat(Color(0.08, 0.09, 0.12), 0.6)
	var vidro := VisualPalette.vidro()
	var cinza_metal := VisualPalette.mat(Color(0.75, 0.78, 0.82), 0.3, 0.6)

	# Fuselagem branca com barriga na cor da pintura.
	var fuselagem := cilindro(0.95, 0.95, 7.0, branco, Vector3(0, 1.15, 0), 18)
	rot_x(fuselagem, 90.0)
	aviao.add_child(fuselagem)
	var barriga := caixa(Vector3(1.7, 0.35, 6.2), cor_pintura, Vector3(0, 0.45, 0), false)
	aviao.add_child(barriga)
	# Nariz arredondado.
	var nariz := esfera(0.95, branco, Vector3(0, 1.15, 3.5))
	nariz.scale = Vector3(1.0, 1.0, 1.3)
	aviao.add_child(nariz)
	# Cone da cauda.
	var cone := cilindro(0.25, 0.9, 2.2, branco, Vector3(0, 1.2, -4.4), 14)
	rot_x(cone, 90.0)
	aviao.add_child(cone)

	# Cockpit (para-brisa escuro) e faixa de janelas dos passageiros.
	var cockpit := caixa(Vector3(1.3, 0.5, 0.5), vidro, Vector3(0, 1.55, 3.9), false)
	aviao.add_child(cockpit)
	for lado in [-1.0, 1.0]:
		var janelas := caixa(Vector3(0.06, 0.32, 4.6), vidro, Vector3(lado * 0.96, 1.4, 0.2), false)
		aviao.add_child(janelas)
		var faixa := caixa(Vector3(0.05, 0.22, 6.4), cor_pintura, Vector3(lado * 0.97, 0.95, -0.1), false)
		aviao.add_child(faixa)

	# Asas em flecha (duas metades inclinadas) com winglets nas pontas.
	for lado in [-1.0, 1.0]:
		var asa := caixa(Vector3(4.0, 0.16, 1.7), cor_destaque, Vector3(lado * 2.6, 0.95, 0.1))
		asa.rotation_degrees.y = lado * -18.0
		aviao.add_child(asa)
		var winglet := caixa(Vector3(0.14, 0.9, 0.9), cor_destaque, Vector3(lado * 4.4, 1.3, -0.55))
		winglet.rotation_degrees.z = lado * -18.0
		aviao.add_child(winglet)
		# Motor sob a asa: nacela + entrada escura.
		var motor := cilindro(0.42, 0.42, 1.7, cinza_metal, Vector3(lado * 2.2, 0.5, 0.6), 12)
		rot_x(motor, 90.0)
		aviao.add_child(motor)
		var entrada := cilindro(0.36, 0.36, 0.15, escuro, Vector3(lado * 2.2, 0.5, 1.45), 12, false)
		rot_x(entrada, 90.0)
		aviao.add_child(entrada)

	# Cauda vertical na cor de destaque + estabilizadores horizontais.
	var cauda := caixa(Vector3(0.22, 2.4, 1.9), cor_destaque, Vector3(0, 2.5, -4.3))
	cauda.rotation_degrees.x = -18.0
	aviao.add_child(cauda)
	var estabilizador := caixa(Vector3(3.6, 0.14, 1.1), cor_destaque, Vector3(0, 1.9, -4.3))
	aviao.add_child(estabilizador)

	# Trem de pouso: 3 pernas com rodas escuras.
	for pos_roda in [Vector3(0, 0.25, 2.6), Vector3(-0.6, 0.25, -0.6), Vector3(0.6, 0.25, -0.6)]:
		var perna := cilindro(0.07, 0.07, 0.5, escuro, Vector3(pos_roda.x, 0.45, pos_roda.z), 8, false)
		aviao.add_child(perna)
		var roda := cilindro(0.22, 0.22, 0.16, escuro, pos_roda, 10, false)
		rot_z(roda, 90.0)
		aviao.add_child(roda)

	# Luz de navegação vermelha no topo (pisca à noite via SceneVisuals).
	var beacon := esfera(0.12, VisualPalette.emissivo(Color(1, 0.15, 0.15), 2.0), Vector3(0, 2.15, 0.5), false)
	beacon.name = "Beacon"
	aviao.add_child(beacon)
	return aviao


# ------------------------------------------------------------- terminal

## Terminal de passageiros: hall com fachada de vidro, telhado azul em
## duas águas, colunas, portas de entrada, letreiro GRU, pontes de
## embarque e janelas que acendem à noite.
static func build_terminal() -> Node3D:
	var terminal := Node3D.new()
	terminal.name = "TerminalDetalhado"
	var branco := VisualPalette.mat(Color(0.93, 0.94, 0.96), 0.7)
	var azul := VisualPalette.mat(Color(0.08, 0.32, 0.72), 0.55, 0.1)
	var azul_escuro := VisualPalette.mat(Color(0.05, 0.2, 0.5), 0.6)
	var cinza := VisualPalette.mat(Color(0.55, 0.58, 0.62), 0.8)
	var vidro := VisualPalette.vidro()
	var vidro_aceso := VisualPalette.vidro_aceso()
	var escuro := VisualPalette.mat(Color(0.1, 0.11, 0.14), 0.6)

	# Base e hall principal.
	terminal.add_child(caixa(Vector3(13, 0.4, 9.5), cinza, Vector3(0, 0.2, 0)))
	terminal.add_child(caixa(Vector3(12, 3.6, 8), branco, Vector3(0, 2.2, 0)))
	# Segundo andar recuado com faixa de vidro na fachada.
	terminal.add_child(caixa(Vector3(10, 1.8, 6.5), branco, Vector3(0, 4.9, -0.5)))
	var janelas_andar := caixa(Vector3(10.1, 1.1, 0.15), vidro_aceso, Vector3(0, 5.0, 2.8), false)
	janelas_andar.name = "JanelasAcesas"
	terminal.add_child(janelas_andar)
	# Fachada de vidro no térreo (lado do pátio, +Z).
	terminal.add_child(caixa(Vector3(11.4, 2.4, 0.25), vidro, Vector3(0, 2.2, 4.05), false))
	# Colunas da fachada.
	for x in [-5.0, -1.7, 1.7, 5.0]:
		terminal.add_child(cilindro(0.22, 0.22, 3.6, branco, Vector3(x, 2.2, 4.2), 10))
	# Portas de entrada + marquise.
	terminal.add_child(caixa(Vector3(3.0, 2.4, 0.3), escuro, Vector3(0, 1.6, 4.15), false))
	terminal.add_child(caixa(Vector3(4.2, 0.25, 1.6), azul_escuro, Vector3(0, 3.1, 4.6)))
	# Telhado em duas águas (duas placas inclinadas) + cumeeira.
	var agua_esq := caixa(Vector3(13.2, 0.3, 5.2), azul, Vector3(0, 6.3, -2.2))
	agua_esq.rotation_degrees.x = 18.0
	terminal.add_child(agua_esq)
	var agua_dir := caixa(Vector3(13.2, 0.3, 5.2), azul, Vector3(0, 6.3, 2.2))
	agua_dir.rotation_degrees.x = -18.0
	terminal.add_child(agua_dir)
	terminal.add_child(caixa(Vector3(13.2, 0.35, 0.6), azul_escuro, Vector3(0, 6.95, 0)))
	# Claraboias no telhado.
	for x in [-4.0, 0.0, 4.0]:
		terminal.add_child(caixa(Vector3(1.6, 0.12, 2.2), vidro, Vector3(x, 6.75, 0), false))
	# Letreiros.
	terminal.add_child(letreiro("GRU • GUARULHOS", 96, Color(1, 1, 1), Vector3(0, 4.3, 4.35)))
	terminal.add_child(letreiro("AIRLINE EMPIRE", 72, Color(1, 0.85, 0.3), Vector3(0, 7.6, 0.4)))
	# Ponte de embarque em direção ao pátio.
	var ponte := caixa(Vector3(1.8, 1.4, 5.0), cinza, Vector3(4.5, 1.6, 6.0))
	terminal.add_child(ponte)
	terminal.add_child(caixa(Vector3(1.9, 0.5, 1.2), azul, Vector3(4.5, 2.5, 6.0), false))
	return terminal


# ------------------------------------------------------------- torre

## Torre de controle: base, fuste afunilado, anel, cabine envidraçada
## 360°, teto, antena e luz vermelha de obstáculo (pisca à noite).
static func build_tower() -> Node3D:
	var torre := Node3D.new()
	torre.name = "TorreDetalhada"
	var branco := VisualPalette.mat(Color(0.88, 0.89, 0.92), 0.7)
	var azul := VisualPalette.mat(Color(0.08, 0.32, 0.72), 0.55, 0.1)
	var vidro := VisualPalette.vidro()
	var escuro := VisualPalette.mat(Color(0.1, 0.11, 0.14), 0.6)

	torre.add_child(cilindro(2.2, 2.6, 1.2, branco, Vector3(0, 0.6, 0), 16))
	torre.add_child(cilindro(1.1, 1.5, 8.0, branco, Vector3(0, 5.0, 0), 14))
	# Faixa azul no fuste.
	torre.add_child(cilindro(1.18, 1.25, 0.8, azul, Vector3(0, 7.6, 0), 14, false))
	# Anel de apoio da cabine.
	torre.add_child(cilindro(2.3, 1.9, 0.7, azul, Vector3(0, 9.2, 0), 16))
	# Cabine envidraçada 360°.
	torre.add_child(cilindro(2.0, 1.8, 1.9, vidro, Vector3(0, 10.4, 0), 16))
	# Pilares da cabine.
	for i in range(8):
		var ang := TAU * float(i) / 8.0
		torre.add_child(cilindro(0.09, 0.09, 1.9, branco, Vector3(cos(ang) * 1.95, 10.4, sin(ang) * 1.95), 6, false))
	# Teto + antena + luz de obstáculo.
	torre.add_child(cilindro(2.3, 2.1, 0.35, azul, Vector3(0, 11.5, 0), 16))
	torre.add_child(cilindro(0.06, 0.06, 2.2, escuro, Vector3(0, 12.6, 0), 6, false))
	var luz := esfera(0.18, VisualPalette.emissivo(Color(1, 0.1, 0.1), 2.5), Vector3(0, 13.8, 0), false)
	luz.name = "LuzObstaculo"
	torre.add_child(luz)
	# Porta de acesso na base.
	torre.add_child(caixa(Vector3(1.0, 1.8, 0.25), escuro, Vector3(0, 1.5, 2.55), false))
	return torre


# ------------------------------------------------------------- hangar

## Hangar: corpo metálico, telhado em duas águas, portão grande com
## frisos, faixa de janelas e letreiro.
static func build_hangar() -> Node3D:
	var hangar := Node3D.new()
	hangar.name = "HangarDetalhado"
	var metal := VisualPalette.mat(Color(0.62, 0.66, 0.7), 0.6, 0.45)
	var azul := VisualPalette.mat(Color(0.08, 0.32, 0.72), 0.55, 0.1)
	var escuro := VisualPalette.mat(Color(0.16, 0.17, 0.2), 0.7, 0.2)
	var vidro := VisualPalette.vidro()

	hangar.add_child(caixa(Vector3(10, 4.6, 8), metal, Vector3(0, 2.3, 0)))
	var telhado_esq := caixa(Vector3(10.4, 0.3, 4.8), azul, Vector3(0, 5.4, -2.0))
	telhado_esq.rotation_degrees.x = 20.0
	hangar.add_child(telhado_esq)
	var telhado_dir := caixa(Vector3(10.4, 0.3, 4.8), azul, Vector3(0, 5.4, 2.0))
	telhado_dir.rotation_degrees.x = -20.0
	hangar.add_child(telhado_dir)
	# Portão grande na face -Z (voltado para a pista) com frisos.
	hangar.add_child(caixa(Vector3(7.5, 3.8, 0.25), escuro, Vector3(0, 2.1, -4.05), false))
	for i in range(4):
		hangar.add_child(caixa(Vector3(7.5, 0.12, 0.1), metal, Vector3(0, 1.0 + float(i) * 0.9, -4.2), false))
	# Faixa de janelas laterais.
	hangar.add_child(caixa(Vector3(0.15, 0.9, 6.5), vidro, Vector3(5.05, 3.6, 0), false))
	hangar.add_child(letreiro("HANGAR", 80, Color(1, 1, 1), Vector3(0, 4.6, -4.3)))
	return hangar


# ------------------------------------------------------------- pista

## Pista completa: asfalto, linhas laterais, tracejado central, barras
## de cabeceira, números 09/27 no chão e luzes de borda (acesas à noite).
## Retorna o nó da pista; as luzes ficam no grupo "luzes_pista".
static func build_runway() -> Node3D:
	var pista := Node3D.new()
	pista.name = "PistaDetalhada"
	var asfalto := VisualPalette.mat(Color(0.16, 0.16, 0.18), 0.95)
	var branco := VisualPalette.mat(Color(0.95, 0.95, 0.95), 0.7)
	var amarelo := VisualPalette.mat(Color(0.95, 0.8, 0.15), 0.7)

	pista.add_child(caixa(Vector3(8, 0.12, 50), asfalto, Vector3(0, 0.06, 0)))
	# Linhas laterais contínuas.
	for x in [-3.7, 3.7]:
		pista.add_child(caixa(Vector3(0.25, 0.02, 49), branco, Vector3(x, 0.14, 0), false))
	# Tracejado central: 10 traços.
	for i in range(10):
		pista.add_child(caixa(Vector3(0.35, 0.02, 2.2), branco, Vector3(0, 0.14, -22.5 + float(i) * 5.0), false))
	# Barras de cabeceira nas duas pontas.
	for z_base in [-24.0, 24.0]:
		for j in range(4):
			pista.add_child(caixa(Vector3(1.1, 0.02, 1.6), branco, Vector3(-2.7 + float(j) * 1.8, 0.14, z_base), false))
	# Números da pista no chão (deitados, legíveis da câmera isométrica).
	var num09 := letreiro("09", 128, Color(1, 1, 1), Vector3(0, 0.2, -19.0))
	num09.rotation_degrees.x = -90.0
	pista.add_child(num09)
	var num27 := letreiro("27", 128, Color(1, 1, 1), Vector3(0, 0.2, 19.0))
	num27.rotation_degrees.x = -90.0
	num27.rotation_degrees.z = 180.0
	pista.add_child(num27)
	# Luzes de borda (emissivas; SceneVisuals controla a energia à noite).
	for i in range(13):
		var z := -24.0 + float(i) * 4.0
		for x in [-4.3, 4.3]:
			var luz := esfera(0.14, VisualPalette.emissivo(Color(0.6, 0.85, 1.0), 0.15), Vector3(x, 0.3, z), false)
			luz.add_to_group("luzes_pista")
			pista.add_child(luz)
	# Linha de taxiway paralela à pista, do lado oposto ao terminal.
	pista.add_child(caixa(Vector3(4.0, 0.1, 44), VisualPalette.mat(Color(0.32, 0.33, 0.35), 0.95), Vector3(-21.0, 0.05, 0)))
	for i in range(11):
		pista.add_child(caixa(Vector3(0.3, 0.02, 2.0), amarelo, Vector3(-21.0, 0.12, -20.0 + float(i) * 4.0), false))
	return pista


# ------------------------------------------------- veículos de solo

## Carrinho de bagagem com malas coloridas.
static func build_baggage_cart() -> Node3D:
	var cart := Node3D.new()
	cart.name = "CarrinhoBagagem"
	var cinza := VisualPalette.mat(Color(0.7, 0.72, 0.75), 0.5, 0.4)
	var escuro := VisualPalette.mat(Color(0.12, 0.12, 0.14), 0.7)
	var cores_malas := [Color(0.9, 0.25, 0.2), Color(0.1, 0.45, 0.9), Color(0.95, 0.75, 0.15)]
	cart.add_child(caixa(Vector3(2.4, 0.25, 1.3), cinza, Vector3(0, 0.55, 0)))
	for i in range(3):
		cart.add_child(caixa(Vector3(0.65, 0.55, 0.9), VisualPalette.mat(cores_malas[i], 0.6), Vector3(-0.75 + float(i) * 0.75, 0.95, 0)))
	for pos_roda in [Vector3(-0.9, 0.22, 0.55), Vector3(0.9, 0.22, 0.55), Vector3(-0.9, 0.22, -0.55), Vector3(0.9, 0.22, -0.55)]:
		var roda := cilindro(0.22, 0.22, 0.14, escuro, pos_roda, 10, false)
		rot_x(roda, 90.0)
		cart.add_child(roda)
	return cart


## Caminhão de combustível: cabine + tanque cilíndrico prateado.
static func build_fuel_truck() -> Node3D:
	var truck := Node3D.new()
	truck.name = "CaminhaoCombustivel"
	var branco := VisualPalette.mat(Color(0.95, 0.95, 0.96), 0.5, 0.2)
	var laranja := VisualPalette.mat(Color(0.95, 0.5, 0.1), 0.5, 0.2)
	var prata := VisualPalette.mat(Color(0.8, 0.82, 0.85), 0.3, 0.7)
	var escuro := VisualPalette.mat(Color(0.12, 0.12, 0.14), 0.7)
	var vidro := VisualPalette.vidro()

	truck.add_child(caixa(Vector3(1.8, 1.1, 1.6), branco, Vector3(0, 0.95, 2.2)))
	truck.add_child(caixa(Vector3(1.7, 0.6, 0.4), vidro, Vector3(0, 1.15, 3.0), false))
	var tanque := cilindro(0.75, 0.75, 3.4, prata, Vector3(0, 1.0, -0.6), 16)
	rot_x(tanque, 90.0)
	truck.add_child(tanque)
	truck.add_child(caixa(Vector3(1.9, 0.3, 3.6), laranja, Vector3(0, 0.45, -0.6), false))
	for pos_roda in [Vector3(-0.85, 0.3, 2.2), Vector3(0.85, 0.3, 2.2), Vector3(-0.85, 0.3, -0.8), Vector3(0.85, 0.3, -0.8), Vector3(-0.85, 0.3, -1.9), Vector3(0.85, 0.3, -1.9)]:
		var roda := cilindro(0.3, 0.3, 0.18, escuro, pos_roda, 10, false)
		rot_z(roda, 90.0)
		truck.add_child(roda)
	return truck


# ------------------------------------------------------------- pessoas

## Pessoa estilizada: pernas, corpo com camisa colorida, cabeça e cabelo.
## Usada como decoração viva perto do terminal (os agentes da lógica de
## jogo continuam separados e inalterados).
static func build_person(camisa: Color, pele: Color = Color(0.85, 0.65, 0.5)) -> Node3D:
	var pessoa := Node3D.new()
	pessoa.name = "Pessoa"
	var escuro := VisualPalette.mat(Color(0.15, 0.16, 0.2), 0.8)
	var cor_camisa := VisualPalette.mat(camisa, 0.8)
	var cor_pele := VisualPalette.mat(pele, 0.7)
	var cabelo := VisualPalette.mat(Color(0.12, 0.08, 0.05), 0.9)

	pessoa.add_child(caixa(Vector3(0.16, 0.5, 0.16), escuro, Vector3(-0.12, 0.25, 0), false))
	pessoa.add_child(caixa(Vector3(0.16, 0.5, 0.16), escuro, Vector3(0.12, 0.25, 0), false))
	var corpo := cilindro(0.26, 0.3, 0.75, cor_camisa, Vector3(0, 0.85, 0), 10)
	pessoa.add_child(corpo)
	pessoa.add_child(esfera(0.24, cor_pele, Vector3(0, 1.45, 0)))
	var cabelo_no := esfera(0.25, cabelo, Vector3(0, 1.52, -0.04), false)
	cabelo_no.scale = Vector3(1.0, 0.7, 1.0)
	pessoa.add_child(cabelo_no)
	return pessoa


# ------------------------------------------------- natureza e céu

## Árvore simples: tronco + duas copas.
static func build_tree() -> Node3D:
	var arvore := Node3D.new()
	arvore.name = "Arvore"
	var tronco := VisualPalette.mat(Color(0.35, 0.22, 0.12), 0.95)
	var folha := VisualPalette.mat(Color(0.16, 0.5, 0.2), 0.9)
	var folha_clara := VisualPalette.mat(Color(0.25, 0.62, 0.28), 0.9)
	arvore.add_child(cilindro(0.18, 0.25, 1.4, tronco, Vector3(0, 0.7, 0), 8))
	arvore.add_child(esfera(1.0, folha, Vector3(0, 1.9, 0)))
	arvore.add_child(esfera(0.7, folha_clara, Vector3(0.5, 2.5, 0.2)))
	return arvore


## Nuvem fofa de 3 esferas achatadas (sem sombra, deriva com o vento).
static func build_cloud() -> Node3D:
	var nuvem := Node3D.new()
	nuvem.name = "Nuvem"
	var branco := VisualPalette.mat(Color(1, 1, 1), 1.0)
	for dados in [[0.0, 0.0, 0.0, 1.6], [1.5, 0.2, 0.3, 1.1], [-1.4, 0.15, -0.2, 1.0]]:
		var parte := esfera(float(dados[3]), branco, Vector3(float(dados[0]), float(dados[1]), float(dados[2])), false)
		parte.scale.y = 0.55
		nuvem.add_child(parte)
	return nuvem


## Poste de iluminação do pátio (lâmpada acende à noite).
static func build_light_pole() -> Node3D:
	var poste := Node3D.new()
	poste.name = "Poste"
	var escuro := VisualPalette.mat(Color(0.2, 0.21, 0.24), 0.6, 0.4)
	poste.add_child(cilindro(0.09, 0.12, 6.0, escuro, Vector3(0, 3.0, 0), 8))
	poste.add_child(caixa(Vector3(1.4, 0.12, 0.12), escuro, Vector3(0.6, 5.95, 0), false))
	var lampada := esfera(0.16, VisualPalette.emissivo(Color(1.0, 0.9, 0.6), 0.2), Vector3(1.25, 5.85, 0), false)
	lampada.add_to_group("lampadas_patio")
	poste.add_child(lampada)
	return poste


## Biruta (windsock): mastro + cone laranja que gira com o vento.
static func build_windsock() -> Node3D:
	var biruta := Node3D.new()
	biruta.name = "Biruta"
	var cinza := VisualPalette.mat(Color(0.7, 0.72, 0.75), 0.5, 0.4)
	var laranja := VisualPalette.mat(Color(0.95, 0.45, 0.1), 0.6)
	biruta.add_child(cilindro(0.08, 0.1, 5.0, cinza, Vector3(0, 2.5, 0), 8))
	var cone := cilindro(0.08, 0.35, 1.6, laranja, Vector3(0.85, 4.9, 0), 10)
	rot_z(cone, 90.0)
	cone.name = "Cone"
	biruta.add_child(cone)
	return biruta
