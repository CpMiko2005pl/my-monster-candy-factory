# Maraton: to, czego nikt nie widział na żywo (16.12)

Rola: sprawdzenie w Studio rzeczy, na które okna testów po 5 minut nie wystarczały. Kodu gry nie zmieniałem. Skrypty: `.agenci/maraton/` (`hook.luau` to hak TYLKO DO TESTÓW instalowany w otwartym miejscu, nigdy w plikach gry; `a.py`, `b.py`, `c1.py`, `c2.py`, `d1.py`, `d2.py`). Zrzuty i arkusze: `.agenci/zrzuty/maraton/` (katalog `.agenci` jest w `.gitignore`, leży tylko lokalnie). Gra była uruchamiana od pustego profilu, a postęp przewijałem:
- monety (`E2EGrant`), zakupy kupowane prawdziwym padem (bot na padzie, jak `smoke.luau`), gwiazdki (`MStars`),
- brzuch Głodomora: hak podmienia w locie `Gobbler.feed` i jednorazowo dopycha sprzedaż do 80% (`MFillTo`). Samo dopisanie `pile` nie działa, bo taśma od 5. zakupu od razu zamienia je na monety.
Reszta idzie prawdziwymi kliknięciami myszą (przyciski przez `user_mouse_input`) i prawdziwymi żądaniami do serwera. Wejścia Studio: komputer (okna 3 i 4) i symulator iPhone XR (okna 1 i 2, `phone.luau` w trybie Edit, na końcu `pc.luau`).

## Wyniki

| Punkt | Wynik | Dowód |
| --- | --- | --- |
| 1. Taśma do kasy po 5. zakupie | DZIAŁA | pomiar serwera |
| 2. Karmienie Głodomora (komputer i telefon) | DZIAŁA | `a3`–`a6`, `e1`–`e4` |
| 3. Gwiazdkowy sklep, ozdoby | DZIAŁA (uwagi poniżej) | `b2`, `c1_*` |
| 4. Rebirth (komputer i telefon) | DZIAŁA, dwie uwagi | `d1`–`d6`, `f1`–`f5` |
| 5. Okno sąsiadów i wymiany sam | sąsiedzi DZIAŁA; wymiana tylko na sztucznym stanie | `d2`, `b6`, `b7` |
| 6. Telefon | DZIAŁA (karmienie i rebirth), jedna rzecz nie potwierdzona | `e*`, `f*` |

### 1. Taśma do kasy
Pomiar po stronie serwera, dochód liczony przez 6,5 s, moneta wyzerowana przed pomiarem:
- po 4 zakupach monety stoją na 0, a stos rośnie 5,7 → 113,4 (trzeba zbierać ręcznie);
- po 5 zakupach (dochód 63,6/s) monety rosną same 13 → 356, stos ledwie się rusza 7 → 49. Czyli od 5. zakupu moneta idzie do portfela bez dotykania stosu.
Zrzut z 5 zakupami: `e1_tel_faza_karmienia.png` (licznik monet rośnie na HUD), 4 zakupy: `a1_cztery_zakupy.png`. Dziecko: ulga i trochę nudy. Ręczne zbieranie znika bez słowa wyjaśnienia, ale w zamian licznik monet sam płynie, a to czuć jak nagrodę.

### 2. Karmienie Głodomora
Przebieg dokładnie jak w `docs/GLODOMOR.md`:
- Faza `feed` po dopchnięciu do 80%: pasek „Brzuch Głodomora: 80%” z podpisem „Najlepsi karmiciele” (`a3`), wielki przycisk „Nakarm mnie!”. Pierwszy raz wyskakuje też baner „Cukrowe Gwiazdki! Wydaj je w Gwiazdkowym sklepie na placu” (`a5`).
- 12 stuknięć prawdziwą myszą: brzuch 80% → 86% (każde 3 s z 600 s, zgodnie z liczbą z konfiguracji), na liście karmicieli pojawił się gracz (`a4`).
- 40 kolejnych stuknięć napełniło brzuch: faza `catch` („Łap cukierki na placu!”, pasek pełny), dochód ×2 (63,6 → 127,3/s), **gwiazdki 0 → 5** i na HUD przy liczniku pojawiła się pastylka ⭐5 z plakietką „Nowe!”.
- Łapanie (obchód okręgu cukierków): **gwiazdki 5 → 6**, z budżetu paczki wpadło 27 monet, po 25 s faza wraca do `fill`.
- Telefon (iPhone XR 896×414): to samo, gwiazdki 0 → 5 → 6, przycisk „Nakarm mnie!” 220×60 stoi nad skokiem i obok joysticka, nie nachodzą na siebie (`e1`, `e2`).
Co czuje dziecko: stukanie jest przyjemne i szybkie (cała faza ok. 15 s), pasek rośnie na oczach, deszcz i gwiazdka to wyraźna radość. Słabsze: z okręgu postaci widać tylko ścianę, nie widać samego Głodomora (zrzuty `a3`, `e1`), więc brakuje „wow”. W fazie łapania pasek na górze nachodzi na tablicę rankingu karmicieli (`a6`).
Nie sprawdzone: naturalnego przejścia sprzedaż → 80% (480 s) bez haka.

### 3. Gwiazdkowy sklep
- Z daleka dotknięcie przycisku ⭐ nie otwiera sklepu, tylko pokazuje baner „Wydaj je w Gwiazdkowym sklepie na placu” (`b1_strzalka_do_budki`). Strzałki do budki na tym zrzucie nie widać (po 40 s ma być atrybut `StarRoute`; samej strzałki w kadrze nie złapałem).
- Dojście do budki: `character_navigation` doprowadziło postać na (−29,6; 3,2; −7,1) czyli pod budkę (−33; −6,5). Dotknięcie przycisku ⭐ tam otwiera okno „Gwiazdkowy sklep” z ośmioma kartami (`b2_sklep_otwarty`).
- Kupione prawdziwymi kliknięciami: miętowa taśma (4), kokarda (12), korona (24) i „Karmienie +1 s/klik” (6). Saldo 70 → 66 → 54 → 30 → 24, `items` zgadza się po stronie serwera, ceny na kartach zgodne z `docs/GWIAZDKI.md`.
- Po zakupie ozdoby okno chowa się i kamera robi 2-sekundowe zbliżenie: miętowa taśma (`c1_mint_kupione`), korona na pupilu widoczna wyraźnie (`c1_crown_kupione`). Zakup trwałego ulepszenia (scoop) zostawia sklep otwarty, bez zbliżenia, a karta dostaje zielony ptaszek (`c1_scoop_kupione`).
- Uwaga: po zakupie ozdoby trzeba za każdym razem otwierać sklep od nowa (zbliżenie go zamyka). Dla dziecka, które chce kupić dwie rzeczy, to dodatkowe kliknięcie. Kokardę na pupilu osobno nie wyłapałem (zbliżenie pokazało koronę).
- Ozdoba widziana na całej fabryce z kamery gracza: mięta tylko z bardzo bliska (`b4_fabryka_ozdoby`), czyli to ledwie zauważalny detal z domyślnego ujęcia.
- Zbliżenia w skali „co czuje dziecko”: radość z korony na pupilu (to jest moment), mięta znacznie słabsza.

### 4. Rebirth (24 zakupy)
- Pełna fabryka: 24 zakupy przez prawdziwy pad, dochód 2,8 mln/s (z hakiem monet), `CanRebirth = true` (`d1_pelna_fabryka`). Na wejściu na końcowy pad okno „Nowa receptura”: „Receptura 1 … Na stałe +27% bazowego dochodu. Ceny +17%”, przyciski „Zacznij od zera” i „Złote Przepisy” (`d3_okno_rebirth`). Przycisk „Przepis” w HUD jest widoczny (niebieski, obok Opcji).
- Finał po kliknięciu „Zacznij od zera”: baner „Nowa receptura!”, tabliczka „Receptura nr 1 ×1,27 Dochód na zawsze” (liczba bonusu zgodna z `docs/REBIRTH.md`), konfetti w falach, baner „Nowy wygląd fabryki!” (`d4_finale_0`, `f3_tel_finale_*`, `f4_tel_nowy_wyglad`). Skaczących potworów w kadrze nie złapałem: w `d4_finale_0` kamera stoi tuż przed ogromnym różowym potworem (tyłem do reszty), w `f5` potworów prawie nie widać, bo kadr był daleko.
- Stan po rebirth (serwer): `rebirths 1`, `count 0`, monety i stos 0. **Gwiazdki i ozdoby zostały**: przed 26 ⭐ i `mint`, po 26 ⭐ i `mint` (atrybut `Star_mint` = 1), na telefonie 30 ⭐ bez zmian. Nowy wygląd: fioletowa podłoga z żółtymi paskami (`f4`, `f5`).
- Uwaga 1 (komputer): panel Złotych Przepisów otwiera się sam ok. 3 s po starcie finału i zasłania prawie cały kadr z nowym wyglądem, więc dziecko nie zobaczy fabryki po zmianie, dopóki go nie zamknie (`d4_finale_1`–`d6`, wszystkie tylko panel). Panel jest sensowny („Kup najpierw: Szybki start”), ale przychodzi za wcześnie względem 6,4 s finału.
- Uwaga 2 (telefon): panel Przepisów **nie otworzył się sam** w ciągu ok. 10 s po finale (`RecipeUI.Enabled = false`). Nie sprawdzałem dłużej, więc nie wiem, czy przychodzi później, czy wcale. Do sprawdzenia przez autora Rebirth.
- Uwaga 3 (telefon, `f1_tel_pelna_fabryka`): HUD po lewej jest ściśnięty: napis „GŁODOMÓR” zachodzi na ramki „Poziom 1 / Ulepsz 180K”, a „Nowa receptura / Od początku” pojawia się dwa razy (przy monetach i niżej).
- Baner „Cukrowe Gwiazdki!” w finale telefonu to skutek mojego haka (pierwsza gwiazdka w profilu), nie błąd gry.
Dziecko: rebirth jest świętem (duża liczba, konfetti), ale zaraz potem trafia na ścianę tekstu panelu Przepisów, trochę zagubienie.

### 5. Okno sąsiadów i wymiany
- Sąsiedzi: przycisk „♥ Sąsiedzi” odsłonił się po 120 s (`Open.Visible = true`), prawdziwe kliknięcie otwiera panel „Sąsiedzi / Na razie jesteś tu sam. / Wróć do siebie” (`d2_sasiedzi_panel`). Wizyty i serce między graczami: nie sprawdzone, bo drugiego gracza nie ma.
- Wymiana: **tylko na sztucznym stanie** (serwer wysyła `Trade:FireClient(...)` z zaproszeniem od „Kolega” i stanem wymiany z moimi prawdziwymi przedmiotami). Zaproszenie z przyciskami „Przyjmij / Nie, dziękuję” i paskiem czasu (`b6_wymiana_zaproszenie`) i okno z dwiema kolumnami, kafelkami z obrazkami, przyciskami −/+ dla ⭐, „Gotowe!” i „Anuluj” (`b7_wymiana_okno`) wyglądają dobrze i czytelnie. Prawdziwa wymiana dwóch graczy, odliczanie 3 s, zamiana: nie sprawdzone (pokrywają ją testy Lune).
- Drobiazg: gdy okno wymiany było otwarte, panel Sąsiadów (otwarty przy okazji) zniknął pod nim (`b5_sasiedzi_panel` z pierwszego przejścia). Dwa okna naraz to rzadki przypadek, ale warto zamykać jedno przy otwarciu drugiego.

### 6. Telefon
Karmienie (`e1`–`e4`) i rebirth (`f1`–`f5`) przeszły na symulatorze iPhone XR tak samo jak na komputerze. Przyciski mają ponad 44 px, nic ważnego nie leży pod joystickiem ani skokiem. Zastrzeżenia: HUD po lewej bywa ściśnięty (pkt 4, uwaga 3), panel Przepisów nie otworzył się sam. Nie sprawdzone: prawdziwy telefon, czas klatki.

## Poza punktami
- Konsola Studio (`log` z filtrem „rror|arn”) po każdym przejściu bez błędów i ostrzeżeń modułów gry.
- Hak monet (`2^50`) czasem powodował, że pad nie sprzedawał kolejnego zakupu przy pierwszym wejściu (2 z ok. 10 prób, przy 4. i 5. zakupie). Skrypt ponawia wejście na pad. To raczej artefakt sztucznej wypłaty niż błąd gry, ale nie zbadałem tego głębiej.
