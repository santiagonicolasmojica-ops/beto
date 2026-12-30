class_name Viaggio
extends RefCounted
## Il viaggio visto dal finestrino: una tappa per ogni fase, nello stesso ordine di Fasi.ELENCO.
## Qui si cambiano colori, nuvole, corpi celesti e costellazioni, senza toccare le regole.

const NUVOLE: Array[Texture2D] = [
	preload("res://immagini/nuvole/nuvola1.png"), preload("res://immagini/nuvole/nuvola2.png"),
	preload("res://immagini/nuvole/nuvola3.png"), preload("res://immagini/nuvole/nuvola4.png")]
const VELI: Array[Texture2D] = [
	preload("res://immagini/nuvole/velo1.png"), preload("res://immagini/nuvole/velo2.png"),
	preload("res://immagini/nuvole/velo3.png")]

const LUNA := preload("res://scene/cielo/luna.tscn")
const GIGANTE := preload("res://scene/cielo/gigante.tscn")
const TEMPESTA := preload("res://scene/cielo/tempesta.tscn")
const SOGNO := preload("res://scene/cielo/sogno.tscn")
const GHIACCIO := preload("res://scene/cielo/ghiaccio.tscn")
const CASA := preload("res://scene/cielo/casa.tscn")
const COMETA := preload("res://scene/cielo/cometa.tscn")
const ROCCE := preload("res://scene/cielo/rocce.tscn")

## centro, medio, bordo: colori del cielo (con orizzonte = 1: in basso, a meta', in alto).
## fine: come diventa il cielo entro la fine della tappa (facoltativo).
## nebula: forza della nebulosa, colorata tra nebula_a e nebula_b. onde: quanto ondeggia.
## stelle: quante stelle, 0..1. scia: lunghezza delle scie.
## nuvole: probabilita' che ne passi una; veli: quante di queste sono veli di nebulosa.
##   luci e ombre: colori possibili, presi in coppia.
## corpi: cosa passa accanto alla nave; quanti: probabilita', 0..1; misura: grandezza.
## grande: il corpo celeste della tappa. Parte lontano e arriva alla distanza `vicino`.
##   largo: quanto sta lontano dal centro, in raggi (facoltativo: serve a chi ha gli anelli).
##   dissolve = true: svanisce prima di essere raggiunto.
## temporale: true = lampi morbidi a tempo.
## disegno: costellazione che nasce all'inizio della tappa (vedi script/costellazioni.gd).
const TAPPE: Array[Dictionary] = [
	{nome = "Si lascia la Terra", disegno = "radio",
		centro = Color("e39a78"), medio = Color("7b5273"), bordo = Color("232448"), orizzonte = 1.0,
		fine = {centro = Color("3b3c66"), medio = Color("1c2146"), bordo = Color("0c1026"), orizzonte = 0.5, stelle = 0.8},
		nebula = 0.18, nebula_a = Color("c77f86"), nebula_b = Color("5b5b96"), onde = 0.0,
		stelle = 0.3, scia = 1.6, nuvole = 1.0, veli = 0.0,
		luci = [Color("ffd9b8"), Color("f3b7a0"), Color("d9c3d6")], ombre = [Color("6d4a70"), Color("5a3f6b"), Color("3c3a68")],
		corpi = [], quanti = 0.0, misura = Vector2(1, 1), temporale = false,
		grande = {scena = LUNA, raggio = 15.0, angolo = 2.5, vicino = -42.0, giro = 0.02, dissolve = false}},
	{nome = "Tra i pianeti", disegno = "aquilone",
		centro = Color("164f5e"), medio = Color("0b2c40"), bordo = Color("071525"), orizzonte = 0.0,
		nebula = 0.3, nebula_a = Color("2f8f93"), nebula_b = Color("b9694c"), onde = 0.0,
		stelle = 1.0, scia = 2.6, nuvole = 0.25, veli = 1.0,
		luci = [Color("6cc0bd"), Color("e0a56f")], ombre = [Color("17505f"), Color("6b3b43")],
		corpi = [LUNA, GHIACCIO, SOGNO, ROCCE, ROCCE, ROCCE], quanti = 0.8, misura = Vector2(1.6, 4.0), temporale = false,
		grande = {scena = GIGANTE, raggio = 15.0, angolo = -0.6, vicino = -46.0, largo = 1.7, giro = 0.05, dissolve = false}},
	{nome = "La tempesta", disegno = "treno",
		centro = Color("b8654c"), medio = Color("5f1f37"), bordo = Color("1d0b1b"), orizzonte = 0.0,
		nebula = 0.7, nebula_a = Color("d07a50"), nebula_b = Color("7c2a45"), onde = 0.5,
		stelle = 0.7, scia = 6.0, nuvole = 0.6, veli = 0.35,
		luci = [Color("e39468"), Color("b0566a")], ombre = [Color("431329"), Color("2a0f24")],
		corpi = [COMETA], quanti = 0.9, misura = Vector2(1.2, 2.4), temporale = true,
		grande = {scena = TEMPESTA, raggio = 14.0, angolo = 1.9, vicino = -44.0, giro = 0.12, dissolve = false}},
	{nome = "Le nebulose", disegno = "jacaranda",
		centro = Color("e8bd86"), medio = Color("7c3f86"), bordo = Color("172a4e"), orizzonte = 0.0,
		nebula = 0.85, nebula_a = Color("3f9a94"), nebula_b = Color("d4687e"), onde = 1.0,
		stelle = 0.6, scia = 0.8, nuvole = 0.75, veli = 1.0,
		luci = [Color("ffd08f"), Color("ff8fa3"), Color("7fd8cc"), Color("c79bff")], ombre = [Color("b0566a"), Color("7c3f86"), Color("1f5a63"), Color("3b3a86")],
		corpi = [SOGNO, SOGNO, GHIACCIO], quanti = 0.5, misura = Vector2(1.6, 4.5), temporale = false,
		grande = {scena = SOGNO, raggio = 16.0, angolo = -2.3, vicino = -48.0, giro = 0.1, dissolve = false}},
	{nome = "Lontano da tutto", disegno = "lampione",
		centro = Color("1d3242"), medio = Color("0e1826"), bordo = Color("070a13"), orizzonte = 0.0,
		nebula = 0.08, nebula_a = Color("48687c"), nebula_b = Color("2a3b52"), onde = 0.0,
		stelle = 0.12, scia = 0.6, nuvole = 0.1, veli = 1.0,
		luci = [Color("6f8ea0")], ombre = [Color("22384a")],
		corpi = [], quanti = 0.0, misura = Vector2(1, 1), temporale = false,
		grande = {scena = GHIACCIO, raggio = 7.0, angolo = 0.7, vicino = -120.0, giro = 0.01, dissolve = false}},
	{nome = "Il miraggio di casa", disegno = "casa",
		centro = Color("ecc79c"), medio = Color("8f6c8d"), bordo = Color("20274c"), orizzonte = 0.85,
		nebula = 0.25, nebula_a = Color("e9b48c"), nebula_b = Color("8a78a8"), onde = 0.3,
		stelle = 0.55, scia = 2.0, nuvole = 0.7, veli = 0.1,
		luci = [Color("ffe9cf"), Color("f2c4b4")], ombre = [Color("9a7596"), Color("6d6391")],
		corpi = [], quanti = 0.0, misura = Vector2(1, 1), temporale = false,
		grande = {scena = CASA, raggio = 17.0, angolo = 2.9, vicino = -44.0, giro = 0.04, dissolve = true}},
]
