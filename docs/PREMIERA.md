# My Monster Candy Factory

Gatunek [Simulation → Tycoon](https://create.roblox.com/docs/production/publishing/experience-genres). Jeden serwer mieści sześć fabryk: **przed publikacją ustaw Max Players (Server Size) na 6**, bo siódmy gracz jest wyrzucany. Teksty poniżej opisują docelową wersję z DESIGN.md. Przed premierą sprawdź każdy efekt w wersji po integracji. Usuń z opisu i galerii zapowiedzi funkcji, które nie weszły do wydania.

## English

**My Monster Candy Factory**

One chili candy and your customer breathes fire. One fizzy candy and they float away. What happens when they try ice mint?

Build a candy factory from your first strawberry machine to a golden chimney. Collect coins, serve special orders for tips and discover 24 monsters for your album.

Every factory feeds the Giant Gobbler. Fill his belly together and he'll cheer and shoot out a candy fountain! Everyone on the server earns double income for two minutes.

Ready for a new recipe? Rebuild from scratch for a permanent boost to your base income.

## Polski

**Moja fabryka cukierków dla potworów**

Po chili klient zieje ogniem. Po gazowanym cukierku odlatuje. A co się stanie, gdy spróbuje lodowej mięty?

Rozbuduj fabrykę od pierwszej maszyny truskawkowej po złoty komin. Zbieraj monety, realizuj zamówienia smakoszy za napiwki i odkryj 24 potwory do albumu.

Każda fabryka karmi Wielkiego Głodomora. Razem napełnijcie mu brzuch, a z radości wystrzeli fontannę cukierków! Przez dwie minuty wszyscy na serwerze zarabiają podwójnie.

Masz ochotę na nową recepturę? Zbuduj fabrykę od zera i na stałe zwiększ swój podstawowy dochód.

## Prywatna wersja i strona gry

Instrukcja dla właściciela według Creator Hub, sprawdzona 13.12.2026. Ścieżki podano dla angielskiego panelu. Wszystkie obrazy są w [assets/store](../assets/store/), w formacie JPG. To ilustracje promocyjne. Porównaj je z grą, szczególnie układ maszyn i wygląd potworów.

1. W Studio otwórz sprawdzoną kompilację. Przy pierwszym [zapisie w chmurze](https://create.roblox.com/docs/production/publishing/publish-games-and-places) wybierz **File → Publish**, właściwego twórcę lub grupę, nazwę EN, gatunek, podgatunek, opis EN i przetestowane urządzenia. Kliknij **Save**. Pozostaw grę prywatną. Przy aktualizacji sprawdź, czy publikujesz do właściwego miejsca startowego.
2. W [Creator Dashboard → Creations](https://create.roblox.com/dashboard/creations) wybierz grę. Sprawdź **Publish settings → Game details**, zapisz **Save Changes**. W **Localization** ustaw angielski jako źródłowy, dodaj polski. Wybierz [Translate → Polish → Information](https://create.roblox.com/docs/production/localization/add-translations), wklej polskie Name i Description, kliknij **Save**.
3. Wejdź w **Configurations → Places** i wybierz miejsce z gwiazdką. W [Icon → Image → Change](https://create.roblox.com/docs/production/publishing/experience-icons) wczytaj **chili.jpg** i po sprawdzeniu podglądu kliknij **Save Changes**.
4. W [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails) ustaw osobno **Home Page** i **Experience Detail Page**. Na stronie głównej użyj **Edit active thumbnails → Upload thumbnails**, dodaj reactions.jpg, factory.jpg i glutton.jpg, zaznacz aktywne, zapisz i potwierdź **Start**, jeśli pojawi się pytanie o personalizację. W galerii szczegółów wgraj obrazy w tej samej kolejności, zapisz i sprawdź po moderacji. Miniatury mają 1920 × 1080, każda poniżej 3 MB.

## Sklep

Każdy klucz jest też nazwą pliku bez .jpg. Ceny bazowe w Robuxach odpowiadają [ShopCatalog](../src/shared/ShopCatalog.luau). Użyj ikon 512 × 512. Sprawdź okrągłe kadrowanie.

| Klucz | Nazwa EN | Cena | Opis EN |
| --- | --- | ---: | --- |
| boots | Speed Boots | 79 | Run faster around the island. |
| auto | Auto Collect | 149 | Collect factory coins automatically. |
| double | Double Coins | 199 | Double your factory income. |
| vip | VIP | 249 | Get a golden conveyor, a VIP tag and 10% more income. |
| haunted | Haunted Factory | 299 | Give your factory a ghostly makeover. |
| ice | Frozen Factory | 299 | Give your factory an icy makeover. |
| galaxy | Galactic Factory | 399 | Give your factory a cosmic look with special effects. |
| rain | Server Candy Rain | 49 | Give everyone on this server double income for two minutes. Your name appears as sponsor. |

1. Dla pierwszych siedmiu pozycji otwórz [Monetization → Passes → Create pass](https://create.roblox.com/docs/production/monetization/passes). Dodaj obraz, nazwę, opis i kategorię. Kliknij **Create pass**. Każdy wygląd ma własną stałą przepustkę. W ustawieniach sprzedaży przepustki ustaw cenę, włącz sprzedaż po sprawdzeniu uprawnienia w grze i zapisz zmiany.
2. Dla ostatniego (rain) otwórz [Monetization → Developer Products → Create developer product](https://create.roblox.com/docs/production/monetization/developer-products). Wgraj obraz, podaj nazwę, opis, kategorię i cenę. Kliknij **Save Changes**. To zakup wielokrotny. Paczek small i large NIE tworzysz: są wyłączone na premierę (`enabled = false` w ShopCatalog). Pozostaw sprzedaż poza grą wyłączoną, aby kupujący widział wycenę i właściwy serwer.
3. Na każdej karcie wybierz **⋯ → Copy Asset ID**. Przekaż koordynatorowi pary klucz i ID do pól robloxId w ShopCatalog. Nie kopiuj numeru grafiki. Po ponownej publikacji prywatnej sprawdź uprawnienia, ceny widoczne na koncie gracza, jednokrotną realizację ponowionego paragonu. Uwzględnij [warunki integracji sklepu](SKLEP.md), w tym odbiór deszczu po zapisie. Do czasu potwierdzenia działania ukryj oferty. Bez automatycznych okien zakupu.

## Odznaki

1. W **Creations** na kafelku gry wybierz [⋯ → Create Badge](https://create.roblox.com/docs/production/publishing/badges), potem **Upload Image**. Wgraj wskazany JPG, wpisz nazwę i opis, włącz odznakę i kliknij **Create Badge**.
2. Bezpłatny limit na grę to pięć odznak w okresie 24 godzin GMT. Utwórz pierwszych pięć, pozostałe trzy po odnowieniu limitu. Jeśli panel pokazuje opłatę, przerwij przed zatwierdzeniem.
3. W **Engagement → Badges** sprawdź aktywność. Z **⋯ → Copy Asset ID** przekaż identyfikatory według kluczy do [SocialConfig.badges](../src/shared/SocialConfig.luau). Po wpięciu sprawdź przyznawanie na kontach bez tych osiągnięć.

| Klucz | Plik | Nazwa EN | Opis EN |
| --- | --- | --- | --- |
| purchase | purchase.jpg | First Sweet | Make your first factory purchase. |
| factory | built.jpg | Golden Chimney | Complete your first factory. |
| first | rebirth1.jpg | New Recipe | Rebirth once. |
| fifth | rebirth5.jpg | Recipe Maker | Reach five rebirths. |
| tenth | rebirth10.jpg | Recipe Master | Reach ten rebirths. |
| feast | full.jpg | Candy Fountain! | Help fill the Giant Gobbler for the first time. |
| page | page.jpg | Page Turner | Complete a monster album page. |
| album | album.jpg | Monster Expert | Complete the monster album. |

## Ankieta i udostępnienie

1. W **Publish settings → Content ratings → Get a rating** przejdź przez [ankietę Roblox i IARC](https://create.roblox.com/docs/production/promotion/content-ratings). Wybierz typ **Game**. Na pytanie o treści z ograniczeniem wieku odpowiedz **No**. Sama skrócona ścieżka może dać „Content May Vary” z dostępem od 16 lat. Dla młodszych odbiorców przejdź pełną ocenę. Jeśli Roblox przygotował ocenę, sprawdź wypełnione odpowiedzi przed akceptacją.
2. Korzystaj z tabeli dla projektu. Przy rozbieżności odpowiedz według najbardziej dojrzałej treści dostępnej w wydaniu, również w płatnych wyglądach. W razie wątpliwości otwórz przykłady ikoną książki.

| Pytanie | Odpowiedź dla projektu |
| --- | --- |
| Humor fizjologiczny | Nie. Od 16.12.2026 Głodomór po napełnieniu brzucha wiwatuje i wypuszcza fontannę cukierków, bez beknięcia (dźwięk `Fx/Burp.luau` to jasne aura/pop/stinger). Ocena: Minimal. |
| Przemoc, krew, obrażenia, strach | Nie. Ogień i lód to komiczne reakcje bez ofiar. W motywie nawiedzonym sprawdź, czy duszki nadal są przyjazne. |
| Seks, nagość, randki, wulgaryzmy, używki, hazard | Nie. Serduszka oznaczają smak lub polubienie. |
| Zakupy cyfrowe | Tak przy działającym sklepie. Płatne losowania, handel płatnymi rzeczami, wypłaty pieniężne i NFT – nie. |
| Interakcje graczy, blokowanie, zgłaszanie, moderacja czatu | Tak przy standardowych funkcjach Robloxa i interakcjach społecznościowych. Ograniczenie do zaproszonych znajomych tylko jeśli włączono prywatne serwery. |
| Dokładna lokalizacja, propaganda, terroryzm, instrukcje przestępstw, tematy wrażliwe | Nie. |
| Spotkania jako główny cel, dowolna twórczość użytkowników, treści z innych gier | Nie. Gracz wybiera ustalone ulepszenia. |
| Rozmowy z AI, udostępnianie mediów, ciągły kanał lub autoodtwarzanie materiałów | Nie. Grafiki promocyjne są statyczne. |

3. Klikaj **Continue**, przejrzyj **Preview**, popraw przez **Back**, potwierdź **Send**. Po zmianie treści wpływającej na odpowiedzi wróć przez **Get a new rating**.
4. Sprawdź [wymagania dla grup wiekowych](https://create.roblox.com/docs/production/publishing/kids-and-select). Dla 16+ konto musi być w dobrym stanie i mieć co najmniej dwa dni. Potwierdź wiek twórcy i uzyskaj ocenę treści. Dla Kids i Select dochodzą weryfikacja twórcy, 2FA, pełna ankieta, kwalifikująca subskrypcja przez dwa kolejne miesiące albo opłata oraz ocena gry. Sprawdź wymogi panelu przed decyzją o kosztach. Próg oceny to 100 unikalnych rozgrywek kwalifikujących się aktywnych graczy ze sprawdzonym wiekiem w ciągu 60 dni. Samo ustawienie Public nie gwarantuje obecności w Kids i Select.
5. Przed otwarciem sprawdź na telefonie i komputerze pierwszą sprzedaż, powrót z zapisem, wspólną premię, teksty PL/EN oraz zgodność grafik ze stanem gry. Po moderacji obrazów wybierz [Publish settings → Manage Audience → Public → Save Changes](https://create.roblox.com/docs/production/publishing/publish-games-and-places#release-games). Sprawdź docelowe grupy wiekowe, widoczność i postęp oceny w **Manage Audience**.

## Wybór ikony

Przy 64 × 64 wybrałem **chili.jpg**. Żółty płomień przecina fioletową sylwetkę, widać oczy i cukierek na taśmie. W jednym spojrzeniu można połączyć smak z reakcją. W **mint.jpg** lód otacza twarz, lecz cukierek jest drobny. **berry.jpg** czytelnie pokazuje radość i truskawkę, ale słabiej wyróżnia mechanikę gry. To ocena wizualna. Po premierze porównaj wejścia z rekomendacji przy podobnej liczbie wyświetleń i sprawdź, ilu graczy zostaje do pierwszego chili.

## Cztery tygodnie po premierze

Propozycje do zatwierdzenia po analizie zachowania graczy. Zapowiadaj dopiero gotowe zmiany.

| Tydzień | Aktualizacja | Co sprawdzić |
| --- | --- | --- |
| 1 | Uprościć drogę od pierwszej maszyny do odbioru monet na telefonie. | Odsetek graczy z drugim zakupem w pierwszej minucie. |
| 2 | Dodać do albumu podgląd odkrytych reakcji smakowych. | Powtórne otwarcia albumu i ukończone strony. |
| 3 | Pokazać przy okienku wspólny postęp karmienia Głodomora. | Ile serwerów uruchamia deszcz ze sprzedaży. |
| 4 | Dodać podgląd wyglądu fabryki po następnej zmianie receptury. | Pierwsze odrodzenia i powroty kolejnego dnia. |

## Pięć krótkich filmów

Nagrywaj prawdziwą rozgrywkę w pionie, po 8–15 sekund. Oznacz przyspieszenie montażu.

1. **Co zjadł?** Zacznij od płomienia, cofnij do taśmy z chili i zakończ tym samym wybuchem ognia.
2. **Ogień czy lód?** Zestaw dwa okienka. Po lewej chili, po prawej lodowa mięta. Zatrzymaj na minach potworów.
3. **Gdzie jest klient?** Pokaż gazowany cukierek, a potem poprowadź kamerę za odlatującym potworem.
4. **Od truskawki do złotego komina.** Ten sam kadr działki co kilka zakupów, szybki montaż i finał z pełną taśmą.
5. **Jeszcze jeden cukierek.** Przeplataj sprzedaż u sąsiadów z brzuchem Głodomora. Zakończ deszczem i prawdziwym wskaźnikiem podwojenia dochodu.

## Miniatury 16.12

Cztery nowe miniatury 1920x1080 (assets/store/thumb_*.jpg) i dwie ikony A/B (icon2.jpg, icon3.jpg). Sprawdzone w 480x270 i 64x64: napisy i postacie czytelne. Pokazują tylko to, co jest w grze (wymiana, Głodomór, pupile i budka gwiazdek, taśma fabryki). Napisy są nałożone osobno, więc łatwo je zmienić.

Proponowana kolejność na stronie głównej Robloxa:
1. thumb_build.jpg: najjaśniejsza i najjaśniej tłumaczy gatunek (tycoon, taśma, monety), pasuje do wyszukiwań „candy tycoon”.
2. thumb_glutton.jpg: wielka postać i tłum potworków, widać zabawę społeczną w gromadzie.
3. thumb_trade.jpg: dwie duże postacie i napis czytelny nawet na małym kafelku, zachęca do grania ze znajomymi.
4. thumb_pets.jpg: najspokojniejsza, trafia w dzieci lubiące kolekcjonowanie.
Ikona do testu A/B z chili.jpg: icon3.jpg (twarz zajmuje cały kadr, czytelna w 64x64); icon2.jpg gorsza, bo twarz jest mała. Kolejność trzeba potwierdzić testem A/B, to hipoteza.
