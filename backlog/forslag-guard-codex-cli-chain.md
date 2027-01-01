# Förslag: lägg bin/codex-cli-chain bland Guard paths i agent-teams AGENTS.md

Rad för **Förslag**. Går inte till Kö utan Connys ja ([R1]).

- **`bin/codex-cli-chain` lägger ordrar med pollerns token men står inte under `Guard paths` i `AGENTS.md` § Team settings.** Orsak: story AV (#85, v0.8.34) la till skriptet, och domaren noterade i #83 att en senare ändring av det då inte skyddas som `bin/codex-cli-poll`. Förslag: lägg `bin/codex-cli-chain` på samma rad som `bin/codex-cli-poll`. Det är en Team settings-ändring och går som egen board-PR, inte i en story. Underlag: domarens kommentar på agent-team#83, punkt 5.
