# Języki (Języki, bez Studio)
Dziewięć języków: en, pl (teksty w `Locale.luau`) oraz es, pt (Brazylia), fr, de, tr, id, it w `src/shared/Locales/<kod>.luau`. Każdy ma te same 118 kluczy: 66 z `Locale.luau`, 24 nazwy zakupów (`p_<id z Purchases.json>`), 4 strony albumu (`pg1`-`pg4`), 24 potwory (`m_<id>`). Nazwy en/pl leżą w `Locales/en.luau` i `Locales/pl.luau`, test pilnuje zgodności z `Purchases.json` i `MonsterSpecies.luau`.

**Tłumaczeń nie sprawdził rodzimy użytkownik.** Pisał je model, bez korekty, więc mogą zawierać nienaturalne zwroty. Zakupy mają to samo co oryginał: co daje, na ile, cena osobno (`%s Robux`), podpis fundatora deszczu, brak presji.

## API (`require(Shared.Locales)`)
- `resolve(localeId, manual)`: ręczny wybór z ustawień (jeśli to obsługiwany kod) wygrywa, inaczej prefiks `LocalizationService.RobloxLocaleId` / `Player.LocaleId` (`pt-br`, `es_mx`), inaczej `en`.
- `get(język, klucz)`: brak klucza spada na angielski, potem na sam klucz. `translator(język)` zwraca funkcję `t(klucz)`, `texts(język)` całą tabelę.

## Czcionki (pliki z `content/fonts` zainstalowanego Roblox, sprawdzone w pliku, nie na ekranie)
- `BuilderSansBold`: ma wszystkie znaki wszystkich dziewięciu języków (ç ğ ı İ ş ñ ã ß œ oraz polskie).
- `FredokaOne` (Bubble, Guide/Pad, Social, Start, WorldFx, napisy na działce): **brakuje ğ Ğ İ ş Ş** (turecki) oraz polskich ą ę ś Ś ż Ż. ç ñ ã õ ß œ ı i akcenty fr/es/pt/it/de są. Dla `tr` i `pl` trzeba BuilderSansBold, tak jak Social już robi dla `pl`.

## 10 najmniej pewnych tekstów
1. `tr.double`, `tr.coins` ("jeton" jako monety, może brzmieć jak żeton) 2. `tr.m_batty` "Yarasi" i `tr.m_zest` "Limoni" (wymyślone) 3. `id.m_gumball` "Karet" (gumowy, nie guma) 4. `de.away` ("Rate" w sensie stawki) 5. `fr.rebirth` "Recette neuve" 6. `es.p_gift_wrapper` "Empaca-regalos" 7. `pt.p_gift_wrapper` "Embrulhadora" 8. `it.p_sprinkle_shaker` "Spargi codette" 9. `id.p_mint_machine` "Mesin Mint Es" 10. `it.gift` "Regalo di oggi".

## Limit długości
Test dopuszcza angielski +20% albo +5 znaków, zależnie co większe: 20% z "Shop" to mniej niż litera. Prawdziwą szerokość na przyciskach telefonu trzeba obejrzeć w grze, nie sprawdzałem.

## Czego tu nie ma (teksty wpisane na sztywno w kodzie, bez klucza)
`Customers/Bubble`, `Social/init` i `Boards`, `Guide`/`Guidance` ("FREE", "Start over", tabela `polish`), `Start`, napisy serwera. Dla nich trzeba dodać klucze do `Locale.luau` (en/pl), a ja dopiszę resztę.
