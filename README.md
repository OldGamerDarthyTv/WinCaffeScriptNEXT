# ☕ OGD WINCAFFÈ NEXT — CONSOLE ENGINE
### *Suite PowerShell per ottimizzare Windows 11 per il gaming: I/O, CPU, Gaming e Stabilità*
**Versione script:** `10.0.5.0 Build 1` ➔ **`10.0.6.0 HF1`**  
**Autore:** Luigi Sestili Spurio — **#OGD Productions** *(OldGamerDarthy)*  
**Licenza:** GNU General Public License v3.0  
**Repository:** [https://github.com/OldGamerDarthyTv/WinCaffeScriptNEXT](https://github.com/OldGamerDarthyTv/WinCaffeScriptNEXT)  
**Novità complete:** [CHANGELOG.md](CHANGELOG.md)

---

```
   ( (           +-----------------------------------------------------------+
    ) )          |        OGD WINCAFFÈ NEXT — CONSOLE ENGINE                 |
  .........      |      "Il motore kernel e tweaking per il tuo PC"          |
  | #OGD  |]     +-----------------------------------------------------------+
  \       /      |       EDIZIONE 10.0.6.0 — PROFILO PC CPU + RAM            |
   ~~~~~~~       +-----------------------------------------------------------+
```

---

## ⚡ 1. NOVITÀ DELLA 10.0.6.0

### 🖥️ Profilo PC: scegli processore e RAM con un clic
Si apre una piccola finestra con pulsanti: scegli il tuo processore e la tua RAM e premi **Conferma**. Non devi scrivere nulla.

| Marca | Famiglie supportate |
|---|---|
| **Intel** | Pentium 4 / D / Core 2 (2001-2008) · Core i3/i5/i7/i9 1ª–11ª gen (2008-2021) · Core 12ª–14ª gen ibride (2021-2024) · **Core Ultra 5 / 7 / 9** (2023-oggi) |
| **AMD** | Athlon / Athlon 64 / Phenom / FX (2001-2016) · Ryzen 1000–9000 · **Ryzen X3D** · **Threadripper fino a 32 core e oltre** |

- **Solo la RAM compatibile:** DDR / DDR2, DDR3, DDR4, DDR5 a seconda del processore. Per esempio Core Ultra propone solo DDR5. Se il tipo possibile è uno solo, viene scelto da solo.
- **Ti fa vedere cosa rileva Windows** (modello, core, thread, GB e tipo di RAM), ma decidi sempre tu.
- **Si ricorda la scelta.** La cambi quando vuoi da `[F] → [8]`.

### 🚀 Menu FILE I/O `[F]` rifatto e Turbo su misura
```
  [1] Turbo su misura        [5] HDD
  [2] Adattivo               [6] Svuota RAM
  [3] Ripristina adattivo    [7] Ripristino default (anche CPU)
  [4] ReTrim                 [8] Cambia profilo PC
  [0] Torna
```
- Il **Turbo** si adatta al profilo PC scelto:
  - Parcheggio dei core e boost vengono regolati per la famiglia, solo con l'alimentatore collegato.
  - Sui **Ryzen X3D** il parcheggio resta attivo, perché il driver 3D V-Cache lo usa per scegliere i core giusti.
  - Su **Intel ibride e Core Ultra** il parcheggio è lasciato a Thread Director.
- Il kernel viene tenuto in RAM solo con **DDR4/DDR5 da almeno 16 GB**.
- Il **Ripristino default** rimette anche parcheggio dei core e boost com'erano prima.

### 🛡️ Sicurezza
- **Punto di ripristino** creato con l'API di Windows e verificato. Se Windows la rifiuta all'inizio, lo script prova una sola volta con CIM.
- Ogni modifica chiede conferma con menu numerati (`[1]` Sì, `[2]` No).
- **Aggiornamento automatico** da questo repository, solo con il tuo consenso:
  - aggiorna lo script e anche i moduli della cartella `scripts`;
  - verifica ogni file prima di sostituirlo e lo sostituisce solo se tutti i file sono arrivati integri.

---

## 📋 2. MENU PRINCIPALE

```
  [1] LIGHT  [2] NORMALE  [3] AGGRESSIVO
  [A] AGGRESSIVO GAMING (Light/Normale/Full)
  [4] LAPTOP  [5] LAPTOP GAMING (Light/Normale/Alto/Ultra)
  [7] EXPLORER  [8] INFO  [9] RESET
  [F] FILE I/O  [U] WINGET  [W] WINREVIVE  [V] VIVETOOL
  [G] NVIDIA  [L] DPC FIX  [P] NPU  [E] UNREAL ENGINE  [Y] TARGET WINDOWS
  [C] CALL OF DUTY  [M] MOUSE  [D] DISCORD  [H] HOTFIX
```

---

## 🚀 3. REQUISITI E AVVIO

### Requisiti
- **Windows 11 (64-bit)**, consigliato 24H2 / 25H2.
- **PowerShell 7.7** o successivo, anche quello del Microsoft Store. Windows PowerShell 5.1 **non** è supportato.
- **Privilegi di amministratore.**

### Cosa scaricare
Scarica **tutto il repository** (pulsante verde **Code → Download ZIP**) ed estrailo in una cartella. Lo script ha bisogno dei file che gli stanno accanto:

```
OGD_WinCaffe_10.0.6.0HF1.ps1     ← lo script
VERSION.json
OGD_Timer_0.5ms.ps1
scripts\                      ← moduli (sicurezza, punto di ripristino, profilo PC, ...)
scripts\Core\WinCaffe.RestorePointHelper.exe   ← crea e verifica il punto di ripristino
tools\RestorePointHelper\     ← sorgente C# dell'helper (facoltativo)
```
L'helper serve perché Windows rifiuta i punti di ripristino chiesti dal PowerShell del Microsoft Store.
Se manca qualcosa, lo script si ferma all'avvio e dice quale file manca.

> ℹ️ Windows segna i file scaricati come "provenienti da Internet". Lo script toglie da solo questo segno ai propri moduli.
> Se PowerShell blocca comunque lo script principale, sbloccalo così:
> ```powershell
> Get-ChildItem -Recurse | Unblock-File
> ```
> Il comando va eseguito nella cartella estratta.

### Avvio
Apri **PowerShell 7 come amministratore** nella cartella estratta:
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\OGD_WinCaffe_10.0.6.0HF1.ps1
```

---

## 🔒 4. SICUREZZA E BACKUP
- **Punto di ripristino** prima delle ottimizzazioni.
- **Ripristino** dai menu `[9] RESET` e `[F] → [7]`.
- Le impostazioni CPU originali vengono salvate prima del Turbo e rimesse dal ripristino.

> ⚠️ Il preset personale "OGD" è calibrato sul PC dell'autore (Intel Core Ultra 9 285K, RTX 5080, 32 GB DDR5). Non è un profilo universale.

---

## 🙏 Crediti
- **Il Gentiluomo Digitale**: strumenti Explorer, Menu F8 e Dettagli errori (`scripts\Community\IlGentiluomoDigitale`, vedi `CREDITI-E-GUIDA.md`).
- **Lorenzo**: test su Ryzen 7600 + RTX 4060 Ti.

---
**OGD Productions — Luigi Sestili Spurio (OldGamerDarthy)**  
*Supporto, guide e community Discord:* [https://discord.gg/9Dvr7wkafC](https://discord.gg/9Dvr7wkafC)
