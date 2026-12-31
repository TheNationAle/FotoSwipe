# FotoSwipe

App per iPhone per riordinare la galleria mese per mese: scorri a destra per **tenere**, a sinistra per **scartare**, ed esporta un mese per salvarlo sul PC. Non è sull'App Store: si installa a mano. Questa guida è per **Windows**.

## ⚠️ Da leggere prima

- **L'app scade dopo 7 giorni** con un Apple ID gratuito. Poi non si apre più finché non la reinstalli (vedi "Rinnovo").
- **L'app cancella davvero foto e video.** Finiscono in "Eliminati di recente" per circa 30 giorni, poi sono persi.
- **Con Foto di iCloud attivo**, ciò che elimini sparisce anche da iCloud e dagli altri dispositivi.
- **Fai un backup** prima del primo utilizzo.
- È un progetto amatoriale, senza garanzie: lo usi a tuo rischio.
- Sideloadly è un programma di **terze parti** e ti chiede Apple ID e password. Se non ti fidi, usa un Apple ID secondario.
- Con un Apple ID gratuito puoi avere al massimo **3 app** installate in questo modo.

## Cosa serve

- iPhone con **iOS 16 o successivo**
- PC Windows e cavo USB (meglio originale)
- Un Apple ID
- **iTunes** e **iCloud** scaricati dal sito Apple (non dal Microsoft Store)
- **Sideloadly**, solo da https://sideloadly.io

## Installazione

1. In questa pagina GitHub apri **Releases** (a destra, oppure in basso da telefono).
2. Nell'ultima versione, sotto **Assets**, scarica **FotoSwipe.ipa**. Non scaricare "Source code".
3. Installa iTunes e Sideloadly, poi riavvia il PC.
4. Collega l'iPhone, sbloccalo, tocca **Autorizza** e inserisci il codice.
5. Apri iTunes e controlla che in alto a sinistra compaia l'icona del telefono.
6. Apri Sideloadly e controlla che in **iDevice** ci sia il tuo iPhone.
7. Trascina **FotoSwipe.ipa** sull'icona IPA.
8. Scrivi il tuo **Apple ID**, premi **Start** e inserisci password ed eventuale codice di verifica.
9. Aspetta **Done**. Tieni l'iPhone sbloccato nel frattempo.
10. Su iPhone: **Impostazioni > Generali > VPN e gestione dispositivi** > tocca il tuo Apple ID > **Autorizza**.
11. Su iPhone: **Impostazioni > Privacy e sicurezza > Modalità sviluppatore** > attiva e riavvia.
12. Apri FotoSwipe e consenti l'**accesso completo** alle foto.

## Rinnovo (ogni 7 giorni)

Ripeti i passi 4 e 6-9 con **lo stesso Apple ID e lo stesso file .ipa**.
**Non cancellare l'app** dal telefono: perderesti le scelte già fatte, le icone dei mesi e le cartelle esportate ancora nell'app.

## Come si usa

- Tocca un mese e scorri: destra = tieni, sinistra = scarta. La freccia annulla le ultime scelte fatte finché resti in quella schermata.
- Nulla viene cancellato finché non apri **Scartate** e premi **Elimina tutte** (iOS chiede conferma).
- In **Scartate**, tocca una foto per recuperarla.
- **Spunta verde**: mese rivisto del tutto.
- **Icona computer**: la metti tu tenendo premuto sul mese. Non verifica la copia.

## Salvare un mese sul PC

1. Apri il mese, tocca la **freccia in giù** e aspetta "Fatto", con l'app aperta.
2. Collega il telefono e apri iTunes > icona telefono > **Condivisione file** > **FotoSwipe**.
3. Seleziona la cartella del mese (es. `2026-03`) e premi **Salva**.
4. **Apri i file sul PC e controllali** prima di eliminare qualcosa dal telefono.
5. Per liberare spazio: app **File > iPhone > FotoSwipe**, elimina la cartella.

L'esportazione richiede spazio libero sull'iPhone. Una Live Photo diventa due file (foto e video). Per i file `.HEIC` Windows può richiedere l'estensione immagini HEIF.

## Problemi comuni

| Problema | Soluzione |
|---|---|
| "Device disappeared" o iPhone non rilevato | Cambia cavo e porta USB, tieni il telefono sbloccato, riavvia tutto |
| iTunes: errore 0xE800000A | Disinstalla tutti i programmi Apple, riavvia, reinstalla iTunes dal sito Apple |
| "Sviluppatore non attendibile" | Passo 10 |
| Richiesta di Modalità sviluppatore | Passo 11 |
| L'app non si apre dopo una settimana | È scaduta: vedi "Rinnovo" |

## Salvare un anno intero (iPhone e Android)
Nella schermata dei mesi premi **Salva anno** accanto all'anno e lascia l'app aperta fino a "Fatto". Ottieni una cartella (es. `2026`) con una sottocartella per ogni mese, da copiare sul PC come quella di un mese. Serve molto spazio libero sul telefono.

## Rivedere e condividere
- In griglia o in **Scartate**, tocca una foto per aprirla a schermo intero e scegliere di nuovo.
- **Ricomincia il mese** rimette da rivedere le foto tenute. Quelle in Scartate restano lì.
- Il tasto **Condividi** invia la foto o il video alle altre app. Le Live Photo su iPhone vengono inviate come foto fissa.

---

# Versione Android

Serve **Android 11 o successivo**. Non serve il PC per installare e **non scade dopo 7 giorni**. Le sezioni sopra riguardano solo iPhone.

## Installazione
1. Dal telefono apri **Releases**, scegli la release Android e scarica il file **.apk**.
2. Apri il file. Se richiesto, consenti al browser di **installare app sconosciute**, poi disattiva di nuovo il permesso.
3. Play Protect può mostrare un avviso: l'app non viene dal Play Store. Installala solo se ti fidi di chi te l'ha inviata.
4. All'avvio scegli **Consenti tutto** per foto e video.

## Avvertenze
- "Elimina tutte" sposta nel **cestino** di Android (circa 30 giorni), al massimo 2000 elementi per volta.
- Se usi il backup di Google Foto o simili, controlla come gestisce le eliminazioni.
- Disinstallando l'app perdi le scelte fatte e le icone.
- Le "foto in movimento" si vedono come foto normali.

## Foto sul PC
Apri il mese, premi **Salva** e aspetta "Fatto". Collega il cavo, scegli **Trasferimento file** sul telefono e, da Windows, copia `Download/FotoSwipe/AAAA-MM`. Controlla i file sul PC prima di eliminare. Poi puoi cancellare la cartella dal telefono.
