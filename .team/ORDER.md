# Arbetsorder

Den här filen är målet. Människan skriver rader under **Kö**; PO tar dem i ordning, en i taget,
när ingen story är i arbete, och skriver varje rad som en story i `.team/backlog/`.

Regler:
- En rad = en story = en PR. Är raden för stor delar PO den i flera stories och bockar raden när alla är skrivna.
- PO bockar raden (`- [x]`) och skriver story-ID:t sist på raden.
- Oklar rad: PO frågar människan i sin ruta och går vidare med nästa rad som är klar.
- Beroenden: skriv `(efter NNN)` på raden; PO parkerar storyn som `_NNN-slug.md` med raden `parked-until: NNN` tills NNN är mergad.
- En rad som ändrar regelboken (AGENTS.md, .team/team.md, REVIEW.md, .team/roles/) säger det uttryckligen.
- En rad får vara ett utfall i stället för en uppgift ("fler bokade samtal från sajten"). PO föreslår då de stories som tjänar utfallet.

## Kö

- [ ] Rulebook story AJ: frågor och svar utan Projects (`bin/decide`; beslut som GitHub-ärenden, svar en bokstav). Story och plan i `backlog/`, bygget i tur.
- [ ] Rulebook story AN: läsbudget per roll, högst 2 000 ord (`team/READING.md`, `bin/reading`). Story i `backlog/story-AN-lasbudget-per-roll.md`, ingen plan än. (efter AJ) Planeras först när AJ:s bygge är mergat, eftersom båda rör `team/CLOUD.md`. Rör regelbokens väggar: planattack och merge-kort.

## Förslag

Rutinen och PO skriver förslag hit, en rad var med underlaget. PO tar inte en rad härifrån förrän människan flyttat den till **Kö** eller sagt ja.

- Publik text (sidtext, strukturerade data, meta) får aldrig formuleras av planeraren och kallas beslutad utan ett kort till Conny. Underlag: tb-site 046, 2026-12-05.

## Väntar på människan

## Operatör

PO skriver hit när en mergad PR kräver något bara människan får göra (hemlighet, driftsättning, migrering,
infrastruktur, spend, beslut). Människan tar bort raden när det är gjort.
