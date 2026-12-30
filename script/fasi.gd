class_name Fasi
extends RefCounted
## Tutto quello che si regola piu' spesso: fasi, oggetti, suoni smarriti, versi.

## Accelerazione a ogni giro completo: il nastro gira piu' in fretta (e un po' piu' acuto).
const ACCELERAZIONE := 0.05
const VELOCITA_MASSIMA := 1.25
## Secondi prima che il segnale si spenga, se non raccogli nulla.
const SILENZIO := 26.0
## Secondi con cui la vista segue la nave: piu' alto = la nave gira di piu' sullo schermo.
const INSEGUIMENTO := 1.6

## bpm, passi, battito: fissati dalle tracce audio in audio/tracce (non cambiarli senza rifare le tracce).
##   passi = passi per battuta, battito = passi per pulsazione.
## velocita: 1.0 = tracce originali. Cambiala per rallentare o accelerare una fase.
## battute: quante suonarne. Puoi accorciare; il massimo e' il valore originale.
## arrivo: pulsazioni che un oggetto impiega dal centro alla nave.
## ostacoli e note: una lettera per passo, x = nasce qualcosa.
## accordi: [basso, quattro note] in numeri MIDI, uno per battuta.
const ELENCO: Array[Dictionary] = [
	{nome = "Tetti", bpm = 84.0, velocita = 1.0, battute = 8, passi = 16, battito = 4, arrivo = 8.0,
		ostacoli = "x.......x.......", note = "....x.......x...", quanti = 2, misura = Vector2(0.75, 1.05),
		accordi = [[43, 58, 62, 65, 69], [39, 58, 62, 65, 67], [36, 58, 62, 63, 67], [38, 57, 60, 65, 67]],
		versi = ["Dejé la ventana abierta", "para que entrara la lluvia."]},
	{nome = "Orbita", bpm = 92.0, velocita = 1.0, battute = 11, passi = 16, battito = 4, arrivo = 8.0,
		ostacoli = "x...x...x.....x.", note = "..x.....x...x...", quanti = 3, misura = Vector2(0.7, 1.35),
		accordi = [[38, 60, 64, 65, 69], [45, 59, 60, 64, 67], [46, 57, 62, 65, 69], [36, 58, 62, 64, 67]],
		versi = ["Afino el silencio", "y nadie contesta."]},
	{nome = "Strappo", bpm = 118.0, velocita = 1.0, battute = 16, passi = 16, battito = 4, arrivo = 8.0,
		ostacoli = "x..x..x...x..x..", note = "......x.......x.", quanti = 3, misura = Vector2(0.65, 0.95),
		accordi = [[40, 62, 66, 67, 71], [40, 62, 66, 67, 71], [45, 61, 64, 67, 71], [43, 59, 62, 65, 69]],
		versi = ["Corro más que la noche,", "la noche no se cansa."]},
	{nome = "Deriva", bpm = 66.0, velocita = 1.0, battute = 12, passi = 12, battito = 4, arrivo = 6.0,
		ostacoli = "x...x...x...", note = "..x...x...x.", quanti = 3, misura = Vector2(0.8, 1.2),
		accordi = [[36, 59, 64, 66, 71], [44, 60, 63, 67, 70], [42, 58, 61, 65, 68], [41, 57, 60, 64, 71]],
		versi = ["Los relojes florecen", "y ninguno da la hora."]},
	{nome = "Lontananza", bpm = 48.0, velocita = 1.0, battute = 12, passi = 12, battito = 6, arrivo = 4.0,
		ostacoli = "x..x..x.....", note = "...x.....x..", quanti = 3, misura = Vector2(0.8, 1.2),
		accordi = [[45, 60, 64, 67, 71], [41, 57, 60, 64, 69], [38, 60, 64, 65, 69], [40, 59, 62, 65, 69]],
		versi = ["Hay un patio encendido", "del otro lado del ruido."]},
	{nome = "Miraggio", bpm = 98.0, velocita = 1.0, battute = 15, passi = 16, battito = 4, arrivo = 8.0,
		ostacoli = "x...x.x...x.x...", note = "..x...x...x...x.", quanti = 3, misura = Vector2(0.7, 1.2),
		accordi = [[38, 57, 62, 64, 69], [46, 58, 62, 65, 69], [41, 57, 60, 65, 67], [36, 55, 60, 64, 67]],
		versi = ["Casi toco mi calle.", "Era luz, nada más."]},
]

## Strumenti, nell'ordine delle tracce fase1_1 ... fase1_5. Si aggiungono giocando bene.
const STRUMENTI: Array[String] = ["Basso", "Batteria", "Chitarra", "Assolo", "Synth"]
const SERIE_PER_STRUMENTO: Array[int] = [0, 3, 7, 14, 24]

## Oggetti-ricordo che danno un vantaggio. secondi = 0 significa effetto immediato.
enum Oggetto { LAMPIONE, TROTTOLA, BANDONEON, JACARANDA, MATE }
const OGGETTI: Array[Dictionary] = [
	{nome = "Lampione", effetto = "para un urto", secondi = 14.0, suono = "lampione"},
	{nome = "Trottola", effetto = "punti doppi", secondi = 10.0, suono = "trottola"},
	{nome = "Bandoneón", effetto = "tutto rallenta", secondi = 7.0, suono = "bandoneon"},
	{nome = "Jacaranda", effetto = "una vita in più", secondi = 0.0, suono = "jacaranda"},
	{nome = "Mate", effetto = "il segnale resta acceso", secondi = 9.0, suono = "mate"},
]

## Un suono smarrito per fase: una volta raccolto, resta nel ritmo sui passi indicati.
const SMARRITI: Array[Dictionary] = [
	{nome = "La pioggia", suono = "pioggia", passi = [2, 3, 7, 11]},
	{nome = "Il campanello", suono = "campanello", passi = [6]},
	{nome = "Il treno", suono = "treno", passi = [0, 2, 4, 6, 8, 10, 12, 14]},
	{nome = "Il bollitore", suono = "bollitore", passi = [8]},
	{nome = "I grilli", suono = "grilli", passi = [1, 2, 3, 9, 10, 11]},
	{nome = "I passi", suono = "passi", passi = [0, 4, 8, 12]},
]
