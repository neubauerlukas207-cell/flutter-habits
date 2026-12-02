# Návyky (flutter-habits)

[![CI a nasazení](https://github.com/neubauerlukas207-cell/flutter-habits/actions/workflows/ci.yml/badge.svg)](https://github.com/neubauerlukas207-cell/flutter-habits/actions/workflows/ci.yml)

Aplikace na sledování návyků ve Flutteru – návyky **denně** nebo **X× týdně**, **série** (streaks), **heatmapa kalendáře** a **statistiky**. Běží jako Flutter Web na GitHub Pages, data zůstávají v prohlížeči.

**Živé demo: https://neubauerlukas207-cell.github.io/flutter-habits/** (při prvním spuštění se ukážou vzorové návyky s historií, dají se smazat)

| Dnes | Detail návyku | Statistiky (tmavý motiv) |
|---|---|---|
| ![Dnešní přehled](docs/today.png) | ![Detail s heatmapou](docs/detail.png) | ![Statistiky](docs/stats-dark.png) |

## Co umí

- **Návyky s frekvencí** – denně, nebo 1–6× týdně v libovolné dny.
- **Série** – u denních návyků po sobě jdoucí dny, u týdenních po sobě jdoucí týdny (pondělí–neděle) se splněným počtem. Nezaškrtnutý dnešek sérii ještě nepřeruší, rozpracovaný týden se započítá, až je splněný. Ukazuje se aktuální i nejdelší série.
- **Heatmapa kalendáře** za posledních 26 týdnů – u návyku splněné dny (klepnutím jde den doplnit nebo zrušit), v přehledu podíl splněných návyků za den.
- **Statistiky** – úspěšnost za 30 dní (u týdenních návyků proti očekávaným X/7 za den), počty splnění, rozložení podle dnů v týdnu.
- Rychlé doplnění zapomenutého dne v řádku posledních 7 dní, úpravy, mazání s možností vrátit.
- **Material 3** (widgety z balíčku `material_ui`, do kterého Flutter 3.47 Material vyčlenil), světlý / tmavý / systémový motiv (pamatuje si volbu), **čeština** včetně skloňování („1 den, 2 dny, 5 dní“) a lokalizace Material widgetů.
- **Lokální perzistence** přes `shared_preferences` (na webu `localStorage`), JSON s verzí klíče; poškozená data aplikaci neshodí.

## Architektura

```
lib/
├── main.dart                      načte SharedPreferences, ProviderScope s repozitářem
└── src/
    ├── domain/                    čistá logika bez Flutter widgetů – testovaná unit testy
    │   ├── day.dart               kalendářní den bez času a časového pásma
    │   ├── habit.dart             Habit, Frequency, JSON
    │   ├── streaks.dart           výpočet sérií (denní / týdenní)
    │   ├── stats.dart             úspěšnost, týdenní pokrok, skóre dne pro heatmapu
    │   └── czech.dart             skloňování, názvy měsíců a dnů
    ├── data/                      HabitRepository (shared_preferences / v paměti), vzorová data
    ├── state/providers.dart       Riverpod: repozitář, hodiny, HabitsController, motiv
    └── ui/                        dnešní přehled, editor, detail, statistiky, heatmapa
```

**State management:** Riverpod (`NotifierProvider`). `HabitsController` drží seznam návyků a každou změnu hned uloží přes `HabitRepository`. Repozitář i hodiny (`clockProvider`) jsou providery, takže je testy nahradí – widget testy běží nad pamětí a s pevným datem.

### Proč vlastní typ `Day`

Návyky se počítají po dnech, a `DateTime` je na to past: stejný okamžik je v Praze už 1. dubna a v New Yorku ještě 31. března, a místní den nemá vždy 24 hodin (letní čas) – přičtení `Duration(days: 1)` k místnímu času o půlnoci může skončit ve stejném dni. `Day` proto ukládá jen rok/měsíc/den, aritmetiku dělá nad UTC datem (bez letního času) a z `DateTime` vzniká jen na okraji aplikace podle místních „nástěnných“ hodin. Ukládá se jako `yyyy-mm-dd`, takže splnění zůstane ve stejném dni i po změně časového pásma.

## Spuštění

Potřeba je Flutter 3.50 (stable).

```bash
flutter pub get
flutter run -d chrome                                   # vývoj
flutter test                                            # unit + widget testy
dart format --set-exit-if-changed lib test && flutter analyze
flutter build web --release --base-href /flutter-habits/
```

## Testy

**61 testů**, v CI při každém pushi (v časovém pásmu `Europe/Prague`, aby testy kolem letního času opravdu něco zkoušely):

- **Kalendář (`Day`)** – přelom měsíce a roku, přestupné roky (2024, 2000 ano, 1900 a 2023 ne), celý rok 2024 bez mezer a duplicit přes obě změny letního času, stejný okamžik v různých časových pásmech (Praha, Londýn, New York, Kiritimati, Silvestr v Aucklandu), týden začínající v pondělí přes přelom roku a přes 29. února, parsování neexistujících dat.
- **Série** – nezaškrtnutý dnešek, přerušení, nejdelší z několika úseků, budoucí splnění se ignorují; přes 29. 2. (a bez něj se série přeruší), z 28. 2. rovnou na 1. 3. v nepřestupném roce, přes Silvestra, kolem změny času; týdenní série včetně týdne přes Nový rok, týdne pod cílem a přebytku splnění.
- **Statistiky** – úspěšnost za okno (začíná nejdřív dnem založení), okno přes přestupný den, týdenní cíl, strop 100 %, skóre dne jen z návyků, které už existovaly.
- **Model a data** – JSON tam a zpět, odmítnutí poškozených dat, neměnnost, ukládání do `shared_preferences`, motiv; Riverpod controller (přidání, úprava se zachováním historie, mazání a vrácení, zákaz budoucích dnů, vzorová data při prvním startu).
- **Widget testy** – prázdný stav, zaškrtnutí dneška prodlouží sérii a uloží se, doplnění zapomenutého dne, přidání návyku včetně validace a volby 4× týdně, zrušení editoru, detail se statistikami a klikací heatmapou, úprava, mazání s potvrzením a „Vrátit“, přepnutí na tmavý motiv, záložka statistik s přesnými procenty.

Že testy něco hlídají, jsem ověřil schválně zanesenými chybami: série, která se přeruší hned, když dnešek ještě není zaškrtnutý; týden začínající v neděli; přičítání dnů přes místní `DateTime` (v říjnu se den „zasekne“ na 25hodinovém dni); týdenní cíl `>` místo `>=`; okno úspěšnosti začínající před založením návyku; skóre dne počítané i z návyků, které ještě neexistovaly. Testy pokaždé selhaly.

CI (`.github/workflows/ci.yml`): `dart format` kontrola, `flutter analyze`, `flutter test`, `flutter build web --base-href /flutter-habits/`, smoke test buildu (lokální server + curl) a nasazení na GitHub Pages přes `actions/deploy-pages`. Flutter je připnutý na 3.50.1.

## Omezení a další kroky

- Data jsou jen v jednom prohlížeči; synchronizace (např. export/import JSON nebo backend) by byla další krok.
- Frekvence „X× týdně“ nehlídá konkrétní dny v týdnu a připomínky (notifikace) nejsou.
- „Dnes“ se počítá při sestavení obrazovky – když aplikace zůstane otevřená přes půlnoc, nový den se ukáže po další interakci.
