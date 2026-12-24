---
id: forslag-kortrad
---

# Förslag: workflowen kan inte se att Conny svarat på kortet

Sedan 2026-12-24 (v0.8.37, PR #91) ger en kortrad `Approved by <human> on a decision card, <datum>, head <sha>` ett ja som överlever nyare main. Raden postas av ägar- eller agentkontot, och workflowen kan inte kontrollera att människan faktiskt svarat (kortet ligger i Hearth, inte på GitHub). Det gällde redan före #91 (raden ersatte Codex-granskningen), men raden är nu värd mer.

Möjliga vägar: (a) Conny svarar med en GitHub-kommentar/reaktion från sitt eget konto när kortet gäller en PR, och workflowen kräver den; (b) kortsvaret signeras av Hearth med en nyckel workflowen kan kontrollera; (c) kortraden får bara postas av ägarkontot, aldrig agentkontot (agenterna delar redan konto, så det hjälper inte).
Rekommendation: (a) som story efter #91; tills dess är risken en agent som skriver kortraden utan svar, vilket Judge-steget [H5] ska förhindra och stickprovet [R13] täcker.
