# Förslag: `has()` i merge-workflowen fallerar för kataloger

Rad för **Förslag**. Går inte till Kö utan Connys ja ([R1]).

- **`has()` i `.github/workflows/agent-team-merge.yml` (rad ~169–171) och i kopian `assets/root/.github/workflows/agent-team-merge.yml` frågar `gh api repos/$REPO/contents/$1?ref=$2 --jq .sha`.** För en katalog returnerar contents-API:t en lista, inte ett objekt, så `.sha` fallerar med ett jq-fel och `has()` tolkar det som något annat än "finns" eller 404 och stoppar körningen. Fixen är `--jq type` (ger `array` för katalog, `object` för fil): en katalog som finns räknas som "finns", 404 betyder "saknas", allt annat stoppar som i dag. Se mondmodel #1104 (samma fix där). Slår ut i alla repon som har `.team/` och installerar workflowen. Gäller kopian i `assets/root/` och den i roten av agent-team; båda ändras i samma story, och en ompinning (release) rullar ut den.
- Koordinatorn 2026-12-18. Rulebook story. Ändrar en väggfil (`.github/workflows/**`), så merge-kort enligt Team settings.
