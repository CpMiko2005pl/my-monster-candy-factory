# Krótkie misje

Karta u góry pokazuje jeden cel. Przed zakupem pierwszej maszyny wskazuje darmowy start. Ten krok nie zużywa numeru misji i nie wypłaca monet. Zadania dzienne w menu pozostają niezależne.

## Początek

| Numer | Cel |
| --- | --- |
| 1 | Kliknij maszyny 30 razy |
| 2 | Ulepsz raz |
| 3 | Zbierz równowartość 15 s dochodu |
| 4 | Dokonaj zakupu na płytce |
| 5 | Złap dowolną niespodziankę |
| 6 | Kliknij maszyny 45 razy |
| 7 | Podaj smakoszowi |
| 8 | Ulepsz dwa razy |
| 9 | Uruchom Cukrowy Szał |
| 10 | Zbierz równowartość 25 s dochodu |

Później serwer przechodzi cyklicznie przez siedem rodzajów celów. Pomija powtórki, pełną fabrykę przy zakupie i niedostępne ulepszenia. Przy wyborze uwzględnia portfel, stos i 60 s dochodu. Wstęp też ma zastępstwo, gdy zadanie jest niedostępne. Po około 70 s gry bez ukończenia zakupu, ulepszenia, niespodzianki, obsługi lub Szału serwer proponuje klikanie pod tym samym numerem. Zmiana nie daje wypłaty. Kliknięcia i zebrane monety nie mają terminu. Zakres 20–90 s jest celem tempa gry. Szybkie kliknięcia i zakupy mogą go skrócić.

## Serwer i zapis

Reguły i wartości są w `src/shared/Missions/init.luau`. Wypłata to 20 s dochodu z chwili wybrania celu, co piąty raz 40 s. Serwer zaokrągla w dół, pilnuje limitu portfela, dopisuje monety i zamienia cały rekord `p.mission` przed powrotem z obsługi zdarzenia. Nie ma żądania odbioru. Sesja zapisuje rekord razem z portfelem. Brak pola w starszym zapisie oznacza pierwszy cel.

Rebirth zachowuje numer i postęp. Nagroda przelicza się na nową fabrykę, żeby nie przenosić wypłaty z końca gry na start. Przy zbieraniu monet zostaje ten sam ułamek celu z zaokrągleniem w dół. Bez maszyny karta wskazuje najpierw darmowy zakup.

Serwer bierze zakup, zebranie ze stosu (także taśmą), obsłużenie smakosza i rebirth z Goals. Każda udana operacja LevelUp liczy się raz, również MAX. Clicks przekazuje liczbę zaakceptowanych kliknięć i rozpoczęcie Szału. Surprises zalicza zakończone zdarzenie uczestnikowi. Samo trafienie meteorytu lub piniaty nie wystarcza.

Klient czyta jeden atrybut `Player.Mission` o formacie `numer:rodzaj:postęp:cel:nagroda`. Przy rodzaju `start` widać darmową maszynę. Zmiana numeru uruchamia rozpad karty, dźwięk i efekty Juice, w tym konfetti nad potworami. Pierwszy odczyt niczego nie odtwarza. Teksty w `Missions/Text` korzystają z Language i Locales. Położenie podaje `Ui.Layout.compute`.

## Próby 15.12

- Cztery testy `tests/missions*.luau` obejmują reguły, migrację, zapis, dziewięć języków, odrzucanie fałszywych żądań i zaliczanie prawdziwych zdarzeń serwera.
- Obejrzany arkusz `.agenci/zrzuty/misje/arkusz.jpg` pokazuje PC 1450 × 764 i Galaxy A06 705 × 338 w symulatorze. Karta miała 328 × 56 i 248 × 44 px. Na PC doszedłem do zbierania, na telefonie do piątej karty z prezentem +198. Logi gry bez błędów. Próba korzystała z ruchu postaci i żądań wywołanych skryptem w Studio.
- Nie oceniałem brzmienia, klatek rozpadu ani czytelności konfetti. Nie mierzyłem czasu pełnego przejścia z nagrodami ani wydajności na fizycznym telefonie. Na telefonie pasek postępu jest krótki, dokładną wartość pokazuje licznik.
