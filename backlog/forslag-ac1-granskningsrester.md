# Förslag: rester från granskningen av AC1 (#89, review 6496506310)

Rader för **Förslag**. Går inte till Kö utan Connys ja ([R1]). N6 och N7 (sommar-/vintertidsdygn) är rättade i AC2.

- **N3: med `MAX_RUNS=2` kan två ticks lägga samma `waiting`-kommentar** (läs, sedan skriv). Ofarligt, ett extra kommentar. Orsak: `post_wait` läser och postar utan lås. Liten story, S, bara om det syns i praktiken.
- **N8a: `provider__date`/`provider__at` ger tom sträng om båda `date`-formerna misslyckas**; då hoppar `provider_parse_clock` över klockslaget och cooldownen faller tillbaka på 60 minuter. Avsiktligt, men det syns inte i loggen. Förslag: logga en rad när ett namngivet klockslag inte kan läsas.
- **N8b: vakttestet för `run_build`/`fix_round` i `tests/codex-cli.test.sh` ser bara vanliga anropsformer** (inte `$(run_build ...)` eller anrop via `eval`); inget sådant anrop finns. Förslag: byt mot ett riktigt beteendetest om en sådan form dyker upp.
