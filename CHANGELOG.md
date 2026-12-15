# Changelog — OGD WinCaffè NEXT (script console)

## 10.0.6.0 HF1 (hotfix) — 15 dicembre 2026

### Punto di ripristino
- Corretto l'errore **RestoreNotPublished**: Windows finisce di preparare il punto dopo che il programma che lo ha chiesto ha terminato, e l'helper usciva troppo presto, così il punto andava perso. Ora l'helper aspetta che Windows elenchi il punto e ne termini la preparazione (al massimo 3 minuti).
- Il punto ha un nome leggibile in Ripristino configurazione di sistema, per esempio `WinCaffe - OGD WinCaffe NEXT v10.0.6.0 HF1 - 15/12/2026 07:30 [1a2b3c4d]`.

### Menu
- Menu principale tutto **numerato** e in ordine: 1, da 7 a 33, 0 per uscire (es. 10 = File I/O, 11 = WinGet, 19 = NVIDIA, 30 = Hotfix). Le vecchie lettere funzionano ancora come scorciatoia.
- Tutte le domande Sì/No sono numerate: `[1] Si  [2] No`.
- Menu HOTFIX: le voci A, B, C e D partivano **due volte** (anche Windows Update Fixer e Xbox Reinstaller). Ora partono una volta sola e sono numerate da 9 a 12.
- Tolta la voce BETA che compariva due volte nel menu principale.

### Stabilità
- Un errore o un "No" al consenso dentro un'azione chiudeva tutto lo script: ora interrompe solo quell'azione e si torna al menu.
- Se il punto di ripristino iniziale non riesce, lo script non si chiude più: ogni azione che modifica Windows chiede comunque consenso e punto di ripristino prima di partire.
- Corretto il controllo "accesso negato" per i pulsanti protetti della barra delle applicazioni (Widget).
- Il controllo aggiornamenti riconosce le versioni a quattro numeri con hotfix (10.0.6.0 HF1 è più nuova di 10.0.6.0).
## 10.0.6.0 — 15 dicembre 2026

### Profilo PC: scegli processore e RAM
- Nuova finestra con pulsanti in cui indichi il **processore** e la **RAM** del tuo PC, senza scrivere nulla.
- 8 famiglie di processori, dal 2001 a oggi:
  - **Intel:** Pentium 4 / D / Core 2; Core i3/i5/i7/i9 dalla 1ª alla 11ª generazione; Core 12ª–14ª generazione (P-core + E-core); **Core Ultra 5 / 7 / 9**.
  - **AMD:** Athlon / Athlon 64 / Phenom / FX; Ryzen 1000–9000; **Ryzen X3D** (3D V-Cache); **Threadripper** da 24 a 32 core e oltre.
- La RAM proposta è solo quella compatibile con il processore scelto: DDR / DDR2, DDR3, DDR4 o DDR5. Per esempio Core Ultra mostra solo DDR5 e i processori 2001–2016 non mostrano DDR4/DDR5. Se il tipo compatibile è uno solo, viene scelto da solo.
- In alto la finestra mostra cosa rileva Windows. È solo un aiuto: decidi sempre tu.
- La scelta viene ricordata. Le volte dopo basta premere **Conferma** e la puoi cambiare quando vuoi.
- Se la finestra non si può aprire, resta un menu numerato in console.

### Menu FILE I/O [F] rifatto
- Le voci ora vanno da **[0] a [8]**, senza lettere:
  - [1] Turbo su misura
  - [2] Adattivo
  - [3] Ripristina adattivo
  - [4] ReTrim
  - [5] HDD
  - [6] Svuota RAM
  - [7] Ripristino default
  - [8] Cambia profilo PC
  - [0] Torna
- In cima al menu vedi il profilo PC in uso.
- **Turbo su misura:**
  - Chiede il profilo PC **prima** di toccare il sistema e mostra un riepilogo di cosa farà.
  - Parcheggio dei core e boost del processore vengono regolati per la famiglia scelta, solo con l'alimentatore collegato:
    - Ryzen X3D tiene il parcheggio attivo, perché serve al driver 3D V-Cache per scegliere i core con la cache.
    - Intel ibride e Core Ultra lasciano il parcheggio a Thread Director.
    - Threadripper e i processori più vecchi restano gestiti da Windows.
  - Il kernel viene tenuto in RAM solo con DDR4/DDR5 da almeno 16 GB.
  - Non imposta più "SystemResponsiveness 0": Windows lo tratta comunque come 10, quindi ora il valore è 10.
- I vecchi preset separati "Intel" e "AMD" sono stati uniti nel Turbo su misura.
- **Ripristino default [7]:** rimette anche il parcheggio dei core e il boost com'erano prima del Turbo.
- Conferme numerate: [1] Sì, [2] No.

### Sicurezza e piattaforma
- Lo script richiede **PowerShell 7.7**, anche installato dal Microsoft Store.
- Il punto di ripristino viene creato con l'API di Windows e poi verificato.
- Se Windows rifiuta l'API all'inizio, lo script fa un solo tentativo con il metodo CIM.

### Aggiornamento automatico
- Il controllo aggiornamenti ora legge da **questo repository** (WinCaffeScriptNEXT).
- Oltre allo script, aggiorna anche i **moduli** della cartella `scripts`.
- Ogni file viene scaricato e verificato con l'impronta di GitHub **prima** di sostituirne uno. Se un file manca o non corrisponde, non cambia nulla.
- Di ogni file sostituito resta una copia `.bak`.
- Il tuo `VERSION.json` non viene sovrascritto.
- Conferma numerata: [1] Sì, [2] No.
- Si collega a internet solo con il tuo consenso.

### Punto di ripristino con il PowerShell del Microsoft Store
- Il PowerShell 7 del Microsoft Store è un'app "impacchettata". Ripristino configurazione di sistema rifiuta le sue richieste, anche da amministratore ("Accesso negato" / "servizio disabilitato").
- Nuovo helper `scripts\Core\WinCaffe.RestorePointHelper.exe`:
  - è un programma autonomo, non serve installare .NET;
  - crea il punto con l'API di Windows e lo verifica.
- Il sorgente è in `tools\RestorePointHelper` e lo puoi ricompilare tu con `dotnet publish`.
- Se l'helper manca, lo script usa i metodi di prima.

### Copia scaricata da GitHub
- Windows segna i file dello ZIP come "provenienti da Internet". Con il criterio standard (RemoteSigned) PowerShell rifiutava i moduli con l'errore "non è firmato digitalmente".
- Ora lo script toglie quel segno solo ai propri file (cartella `scripts` e timer) e parte normalmente.

### Nel repository
- Lo script ora si chiama `OGD_WinCaffe_10.0.6.0.ps1` e sostituisce `OGD_WinCaffe_10.0.0.ps1`. La versione precedente resta nella cronologia di GitHub.
- Aggiunti i moduli che servono allo script (cartella `scripts`), `VERSION.json` e `OGD_Timer_0.5ms.ps1`.
- Senza questi file, lo script si ferma all'avvio e dice quale file manca.

## 10.0.5.0 Build 1
- Nuovo TURBO I/O ADATTIVO (BETA): rileva dischi, CPU, GPU e RAM e crea un profilo su misura.
- Tre passate di bug bash: menu [7] e [Z] di nuovo funzionanti, [N] Intel GPU e [V] ViVeTool corretti.
- I pulsanti Widget/Chat protetti da Windows non bloccano più i pacchetti. Il riavvio avviene senza chiudere Explorer.
- Copia installata in `C:\Program Files\OGD` completa di tutti i moduli. Gli errori di avvio mostrano la causa reale.

## 10.0.4.1
- Riscrittura sicura e precisa per Windows 11 25H2 e successivi.
- Integrazione con ViVeTool (strumento esterno) con feature ID esplicito.
- Ottimizzazione CPU differenziata per AMD Ryzen e Intel Ultra.
- Rimossa del tutto la parte Rete/Internet.
- WMI sostituito con CIM (compatibilità PowerShell 7+).

## 10.0.3.0 HF1 e precedenti
Vedi la cronologia dei commit di questo repository.
