# Förslag: launchd-jobben får egna namn i macOS Startobjekt

Rad för **Förslag**. Går inte till Kö utan Connys ja ([R1]).

- **Plistarna som `bin/codex-cli-install`, `bin/claude-api-install` och `bin/runner-install` skriver (och mallen för `tools-update`) har `/bin/bash` som första programargument, så macOS Systeminställningar → Startobjekt visar bara anonyma "bash".** Fixen: `ProgramArguments[0]` ska vara ett namngivet körbart skript (eller en `.app`-wrapper) per jobb, till exempel `agent-team-<repo>-<roll>`, som gör `exec` på det riktiga skriptet; `Label` oförändrad. Installern skriver wrappern i hostens arbetskatalog. Prov: `launchctl print` visar wrappern, Startobjekt visar jobbnamnet, och en omstart av jobbet beter sig som förut.
- Redan gjort lokalt för de nya Codex-looparna på minin 2026-12-18 (wrappers under `~/agent-team-builds/local/jobs/`); raden gäller de installerare som teamet själv levererar. Koordinatorn 2026-12-18. Rulebook story.
