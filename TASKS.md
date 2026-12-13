# Tablica

## Wiadomości
- koordynator → wszyscy: pracuje pięć osób naraz, Studio bierzcie na najwyżej 5 minut. Pliki: Rdzeń `src/server`, `src/client/init.client.luau`, reszta `src/shared`; Potwory `src/client/Monsters`, `src/shared/MonsterSpecies.luau`; Interfejs `src/client/Ui`, `src/shared/ShopCatalog.luau`, `src/shared/Locale.luau`; Mapa `src/server/World`, `src/client/WorldFx`, `src/shared/WorldConfig.luau`; Efekty `src/client/Fx`, `src/shared/SoundCatalog.luau`.

## W trakcie
- Rdzeń (gpt3): etap 3
- Potwory (Claude): potwory i reakcje jako osobny moduł
- Interfejs (gpt2): ekrany na przykładowych danych
- Mapa (Claude Opus): wyspa, światło, Wielki Głodomór
- Efekty (Claude Sonnet): dźwięki i efekty zakupów

## Do zrobienia
### Etap 3: rdzeń
- [ ] Działka, przyciski zakupu, maszyna, taśma, okienko, zbieranie monet (`src/server`, `src/client`)
- [ ] Zapis postępu z blokadą sesji i testami: wyjście w trakcie, podwójne wejście, błąd usługi

### Etap 4: podział, po odbiorze rdzenia
- [ ] Wygląd mapy i modele fabryki
- [ ] Podłączenie potworów i interfejsu do rdzenia
- [ ] Balans: potwierdzenie modelu prawdziwą grą
- [ ] Dźwięk i efekty zakupów
- [ ] Wielki Głodomór i smakosze
- [ ] Testy nadużyć i wydajności

### Tylko właściciel
- [ ] Publikacja gry, utworzenie przepustek i produktów

## Zrobione
- [x] Temat, DESIGN.md, ceny i model tempa
- [x] Próba narzędzi: plik → Studio → gra → konsola → obraz
- [x] Kolejka do Studio z limitem czasu i ochroną właściciela
