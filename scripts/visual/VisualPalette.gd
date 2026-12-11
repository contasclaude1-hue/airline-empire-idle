# VisualPalette.gd — Paleta compartilhada de materiais do Airline Empire.
# Todos os modelos 3D do jogo usam estes materiais (cache por cor), para
# manter poucos materiais na cena, pouca memória e 60 FPS em aparelho
# intermediário. Nada de texturas externas: só cores vibrantes + emissão.
class_name VisualPalette
extends RefCounted

static var _cache: Dictionary = {}


static func _chave(cor: Color, rugosidade: float, metalico: float, emissao: float) -> String:
	return "%s|%.2f|%.2f|%.2f" % [cor.to_html(), rugosidade, metalico, emissao]


## Material opaco padrão (cor sólida, sem textura).
static func mat(cor: Color, rugosidade: float = 0.8, metalico: float = 0.0) -> StandardMaterial3D:
	var chave := _chave(cor, rugosidade, metalico, 0.0)
	if _cache.has(chave):
		return _cache[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = metalico
	_cache[chave] = m
	return m


## Material emissivo (luzes, janelas acesas, faróis). A energia pode ser
## ajustada em tempo real para o ciclo dia/noite.
static func emissivo(cor: Color, energia: float = 1.5) -> StandardMaterial3D:
	var chave := _chave(cor, 0.4, 0.0, energia)
	if _cache.has(chave):
		return _cache[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = energia
	_cache[chave] = m
	return m


## Vidro escuro (janelas do terminal, cabine da torre, cockpit).
static func vidro(cor: Color = Color(0.08, 0.16, 0.28)) -> StandardMaterial3D:
	var chave := "vidro|%s" % cor.to_html()
	if _cache.has(chave):
		return _cache[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor.r, cor.g, cor.b, 0.82)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.15
	m.metallic = 0.55
	_cache[chave] = m
	return m


## Vidro aceso à noite (janelas do terminal com luz interna amarelada).
static func vidro_aceso() -> StandardMaterial3D:
	var chave := "vidro_aceso"
	if _cache.has(chave):
		return _cache[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.85, 0.45, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(1.0, 0.8, 0.4)
	m.emission_energy_multiplier = 0.0 # Apagado de dia; SceneVisuals acende à noite.
	_cache[chave] = m
	return m
