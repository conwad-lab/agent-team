# Förslag: kedjan ska bara räkna egna feat-PR:er och egna ordrar som arbete i gång

Rad för **Förslag**. Går inte till Kö utan Connys ja ([R1]).

- **Kedjemotorn (`bin/codex-cli-chain`, story AV) lägger ingenting i ett repo så länge någon PR är öppen eller något `codex-cli`-issue är öppet, och i mondmodel är det alltid.** Orsak: torrkörning på minin 2026-12-17 kl. 23.30 efter att AV mergats. Mondmodel har 30 öppna PR:er (Dependabot, datapaket, board-PR:er) och 13 gamla öppna `codex-cli`-issues från stories som Claude tog över, så den första kedjade ordern läggs aldrig. Även #85-granskningen pekade på det (Codex: "en orelaterad öppen PR spärrar repot"). Förslag: räkna bara en öppen PR från en gren `feat/<id>-…` (storyns egna grenar) och bara öppna `codex-cli`-issues med raden `Chain: 1` som arbete i gång. Gamla issues utan den raden ska inte spärra. Ett test per fall. Kostnad: en liten story i `bin/codex-cli-chain`, builder `codex-cli`, ingen ny regel.
