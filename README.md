# Radio Cometa

Arcade musicale 3D per telefono in verticale, fatto con **Godot 4.8** (GDScript).
Rita ha perso la strada di casa e gira nello spazio aperto con la sua radio volante, tra nuvole, pianeti e comete. Schiva gli ostacoli, raccoglie note e suoni smarriti, e la musica si ricompone.
È un omaggio originale al rock argentino degli anni Settanta: personaggio, oggetti, musica e versi sono creati per questo gioco.

## Aprirlo su Windows

1. Installa o apri Godot **4.8** (versione standard, non serve .NET).
2. Nel Project Manager scegli **Import** e seleziona `project.godot` di questa cartella.
3. Aspetta la prima importazione, poi premi **F5**.

Comandi sul PC: trascina con il mouse o usa le frecce, clic o Invio per l'onda, Esc per la pausa.

## Provarlo su un telefono Android

1. In Godot apri **Project > Setup Android Build...** e lascia che scarichi gli strumenti per Android e Java.
2. Sul telefono attiva **Opzioni sviluppatore > Debug USB** e collegalo al PC.
3. Premi l'icona del telefono in alto a destra nell'editor (Remote Deploy). Al primo uso Godot chiede anche di scaricare gli *export templates*.

Il profilo Android è già in `export_presets.cfg`. Guida ufficiale: <https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html>

Per iPhone servono un Mac con Xcode e un account Apple; la scelta del file audio lì non è ancora prevista.

## Usare la propria canzone

Dal menu, **Usa la tua canzone**: file MP3, OGG o WAV (Godot non legge gli M4A). Il file viene copiato solo nella cartella privata del gioco sul dispositivo.
Non finisce mai nel progetto, e `.gitignore` esclude comunque gli MP3 e la cartella `canzoni/`.
Il gioco trova il battito da solo. I cambi di fase partono da una stima: tocca **Ascolta** e poi **Cambio qui** quando la canzone cambia.

## Usare immagini e modelli propri

Sostituisci il file tenendo lo stesso nome, poi torna in Godot: si aggiorna da solo.

| File | Come deve essere |
| --- | --- |
| `immagini/pianeti/*.png` | mappa 2:1 (1024x512 basta), senza giunta tra lato destro e sinistro |
| `immagini/nuvole/nuvola*.png` | sfondo trasparente, in scala di grigi: chiaro = luce, scuro = ombra. I colori li mette `viaggio.gd` |
| `immagini/nuvole/velo*.png` | come sopra, quadrata e sfumata ai bordi |
| `scene/cielo/*.tscn` | scene dei corpi celesti; un GLB si può mettere al posto di `Forma` solo se ha lo stesso shader |

Le immagini attuali sono generate da `strumenti/crea_immagini.py`. Il progetto è pubblico: carica solo file che hai il diritto di condividere.

## Dove mettere le mani

| Cosa | Dove |
| --- | --- |
| Velocità, durata, ostacoli, versi, oggetti | `script/fasi.gd` |
| Regole, punti, comandi | `script/gioco.gd` |
| Le sei tappe del viaggio: colori, nuvole, corpi celesti, ordine delle costellazioni | `script/viaggio.gd` |
| Forma delle costellazioni (punti e linee) | `script/costellazioni.gd` |
| Movimento del cielo | `script/cielo.gd`, `shader/cielo.gdshader` |
| Immagini di nuvole e pianeti | `immagini/` |
| Nave, ostacoli, oggetti (modificabili nell'editor) | `scene/` |
| Menu e pannelli | `scene/interfaccia.tscn`, `font/tema.tres` |
| Tracce per strumento (`fase1_1.ogg` = fase 1, basso) | `audio/tracce/` |
| Ricerca del battito | `script/canzone.gd` |

Le tracce hanno un ritmo fisso: per cambiarlo usa `velocita` in `fasi.gd`, oppure sostituisci i file mantenendo nomi e durata.

I caratteri Chango e Rubik sono distribuiti con licenza SIL Open Font License (testi in `font/`).
