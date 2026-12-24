# Förslag: rester från granskningen av AC2 (#96, review 6499219884)

Rader för **Förslag**. Går inte till Kö utan Connys ja ([R1]). N5 (larmmarkörerna städas aldrig) är rättad i AF1 (v0.8.41).

- **N6: efter en vila utan namngiven sluttid är larmet "quota is back" en gissning** (timmen har gått, inget är prövat). Förslag: skriv "vilan är slut, nästa körning prövar" när sluttiden kom ur reservvilan. Ligger i `bin/provider-local` och `tests/local-loop.test.sh`. Liten, S.
- **N7: `PROVIDER_GH` står kvar i `backlog/plan-AC2-lokala-loopar-kvot.md` och `tests/local-loop.test.sh`**, fast inget läser den sedan överlämningen lyftes ut. Stryks när AF2 (Coderns överlämning) byggs eller avskrivs.

## Rester från AC3 (#97, v0.8.40)

- **M4: testet "cut inside a function" i `tests/local-loop.test.sh` (rad 101) skär efter funktionen**, så namnet säger något annat än det testet prövar. Förslag: skär mitt i funktionen, eller byt namn. Liten, S.
- **M3: `quota_part_ok` kontrollerar inte hjälpfunktionerna** (till exempel `provider_out_file`), bara de funktioner loopen anropar direkt. En klon som saknar en hjälpfunktion godkänns då och faller först vid anropet. Liten, S.
- **M1: en relativ `LOOP_RULEBOOK` löses efter `cd`**, alltså mot loopens arbetsmapp och inte mot mappen den sattes i. Förslag: gör sökvägen absolut innan `cd`, eller vägra en relativ. Liten, S.

## Rester från AF1 (#98, review 6500617377)

- **N3: läs `agy usage --json` i stället för texten.** Googles CLI-referens listar flaggan, och fält är stadigare än att leta efter "remaining" i text. Avgörs när provet på minin har visat vad installerad version faktiskt skriver ut. Ligger i `bin/provider-lib` (`provider_usage_left`) och `bin/codex-cli-poll` (`agy_usage_read`). Liten, S.
- **Röda tester på macOS som fanns före AF1** (minin, bash 3.2, mätt på main och på #98 @ b5da707). `tests/codex-cli.test.sh` 170, 172 och 201 jämförde `wc -l` som text, och BSD `wc` fyller ut med blanksteg; de är rättade i AF1 tillsammans med det nya 219 (samma orsak). Kvar och outredda: 173 ("install then Codex in one container"), 178 och 180 (symlänkar ut ur repot) samt 143 ("stall beside a busy run", ibland röd, tidsberoende). Förslag: kör dem på minin med `bash -x` och rätta orsaken, inte testet. Liten till medel.

## Rester från Geminis läsning av #98 @ b5da707 (prövade mot koden, inte rättade i AF1)

- **Markörraderna runt agys JSON går att förfalska inifrån containern.** `agy_json` läser blocket mellan det sista paret `AGY-RESULT-BEGIN`/`END`. Installationskommandot eller agys stderr kan skriva ett eget block. Skäl att vänta: en slumpad markör hjälper inte (den syns i processlistan i samma container), och ett förfalskat `SUCCESS` ger bara ett bygge som ändå går genom testerna, pushvakten och granskningen. Förslag: låt omslaget skriva agys stdout till en fil i en mapp som bara omslaget äger, och läs den. Medel.
- **`provider_pick` körs före `docker info`**: med kyld Codex och Docker nere blir svaret "waiting" i stället för larmet "Pollern nere". Fanns före AF1 (AC1). Förslag: fråga docker först när containerläget är på. Liten, S.
- **N5-städningen i `bin/provider-local` (markörer äldre än sju dygn tas bort) kan ge ett andra larm** om samma stopp fortfarande har en kylfil när markörerna försvinner. Inte visat med ett testfall. Förslag: skriv testet först; håller det, ta bara bort markörer vars kylfil är borta. Liten, S.
- **`provider_reset_epoch` läser ord efter spannet ("Resets in 2h more"), och `provider_usage_left` tar radens lägsta procenttal ("92% remaining (8% used)" ger 8).** Det andra felet går åt det säkra hållet (agy anropas inte), men skulle stänga av agy helt med ett sådant format. Avgörs tillsammans med N3 när provet har visat den verkliga texten. Liten, S.
- **Googles `install.sh` hämtas och körs i avbildsbygget utan version eller kontrollsumma.** Google publicerar ingen kontrollsumma att jämföra med, och skriptet körs som containerns användare i bygget, inte på värden. Förslag: lås en version när installationsskriptet tar en, och skriv agys version i avbildens etikett. Liten, S.
- **Prompten går till agy som ett enda argument** (`-p`), och Linux tar högst 128 KiB per argument. En order med lång plan faller då med "agy exited", alltså stängt, men utan tydligt skäl. Förslag: mät promptens längd på värden och studsa med skälet, eller läs prompten från fil om agy får stöd för det. Liten, S.
