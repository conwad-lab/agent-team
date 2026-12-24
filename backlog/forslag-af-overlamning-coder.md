# Förslag till story AF2: Coderns överlämning till pollern när Codex är slut

Rad för **Förslag**. Andra delen av AF (agy som andra leverantör). Första delen, AF1 (v0.8.41), ger pollern agy som leverantör; AF2 har en poäng först när en värd kör med `BUILD_PROVIDERS="codex agy"`, alltså efter att provet i AF1 är grönt. Togs ur AC2 (#96) efter domarens granskning 6499027821: överlämningen byggdes i ett första utkast men hör hemma när pollern har en andra leverantör, eftersom den med `codex` som enda leverantör väntar på samma vila och Coderns loop då bygger samma story en gång till.

## Krav som AF:s överlämning ska uppfylla (domarens M1–M3, S1–S2)
- **M1** En story som lämnats över och inte fått svar (`done`, `blocked`, `bounced`) är inte Coderns arbete, inte heller efter att kvoten kommit tillbaka. Överlämna bara när pollern har en leverantör som inte är i vila. Testa rundan efter att vilan tagit slut.
- **M2** Högst en story åt gången, lägsta ID, och inget medan en tidigare överlämning är obesvarad. Samma behörighetsprov som kedjemotorn (`bin/codex-cli-chain` `eligible`: `builder: codex-cli`, risk data/migrering/human-only, `parked-until`, human- och motståndarvägar, saknad planattack); dela koden, kopiera den inte.
- **M3** En ny order får läggas bara när det inte finns någon order alls, eller när ett utfall kommit efter den senaste ordern. En order som claimats (`codex-cli: started`) eller väntar (`codex-cli: waiting`) är under arbete.
- **S1** Finns en order väntande ska etiketten `codex-cli` alltid sättas, också när kommentaren redan finns (annars tar pollern den aldrig).
- **S2** Läs gh:s utdata först och kolla dess status, ta sedan sista raden; ett misslyckat läsanrop får inte tolkas som "ingen order". Testa en läsning som misslyckas medan postningen lyckas.

Utkastet (borttaget ur PR:en men finns i historiken på grenen `rulebook/v0.8.39-local-loops-quota`, commit b02e9e1): `provider_order_file` (order ur planens Work order), `provider_handoff`, `provider_handoff_story`.
