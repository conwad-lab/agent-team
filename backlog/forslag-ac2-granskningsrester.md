# Förslag: rester från granskningen av AC2 (#96, review 6499219884)

Rader för **Förslag**. Går inte till Kö utan Connys ja ([R1]). N5 (larmmarkörerna städas aldrig) är rättad i AF1 (v0.8.41).

- **N6: efter en vila utan namngiven sluttid är larmet "quota is back" en gissning** (timmen har gått, inget är prövat). Förslag: skriv "vilan är slut, nästa körning prövar" när sluttiden kom ur reservvilan. Ligger i `bin/provider-local` och `tests/local-loop.test.sh`. Liten, S.
- **N7: `PROVIDER_GH` står kvar i `backlog/plan-AC2-lokala-loopar-kvot.md` och `tests/local-loop.test.sh`**, fast inget läser den sedan överlämningen lyftes ut. Stryks när AF2 (Coderns överlämning) byggs eller avskrivs.

## Rester från AC3 (#97, v0.8.40)

- **M4: testet "cut inside a function" i `tests/local-loop.test.sh` (rad 101) skär efter funktionen**, så namnet säger något annat än det testet prövar. Förslag: skär mitt i funktionen, eller byt namn. Liten, S.
- **M3: `quota_part_ok` kontrollerar inte hjälpfunktionerna** (till exempel `provider_out_file`), bara de funktioner loopen anropar direkt. En klon som saknar en hjälpfunktion godkänns då och faller först vid anropet. Liten, S.
- **M1: en relativ `LOOP_RULEBOOK` löses efter `cd`**, alltså mot loopens arbetsmapp och inte mot mappen den sattes i. Förslag: gör sökvägen absolut innan `cd`, eller vägra en relativ. Liten, S.
