<p align="center">
  <img src="Opal/Assets.xcassets/AppIcon.appiconset/icon_256.png" width="128" alt="Ikona Opala">
</p>

<h1 align="center">Opal</h1>

<p align="center">Dynamic Island dla MacBooka. Czarna wyspa wokół notcha, która rozwija się po najechaniu myszą.</p>

<p align="center">
  <img src="docs/start.png" width="616" alt="Rozwinięta wyspa z zegarem i najbliższym wydarzeniem">
  <br>
  <img src="docs/minutnik.png" width="616" alt="Minutnik i Pomodoro w wyspie">
  <br>
  <img src="docs/okno.png" width="616" alt="Okno Opala z wyborem motywu">
</p>

## Co potrafi

**W wyspie**

- **Muzyka** ze Spotify i Apple Music: okładka, przewijanie, przyciski i tekst piosenki przewijany razem z utworem.
- **Kalendarz** z widokiem tygodnia i przyciskiem „Dołącz” przy spotkaniach Zoom, Google Meet i Teams.
- **Pogoda** na najbliższe godziny dla wybranego miasta.
- **Dźwięk**: głośność, wyciszenie i wybór wyjścia.
- **Minutnik** i Pomodoro.
- **Schowek**: 30 ostatnio skopiowanych rzeczy. Domyślnie wyłączony.

**Przy zwiniętym notchu**

- okładka i korektor podczas słuchania muzyki,
- odliczanie minutnika,
- podłączenie ładowarki i niski poziom baterii,
- podłączenie słuchawek z poziomem ich baterii,
- przypomnienie 5 minut przed spotkaniem i w chwili rozpoczęcia,
- ostrzeżenie do godziny przed deszczem lub burzą.

**Na ekranie blokady**

- pełnoekranowy odtwarzacz w kolorach okładki, z tekstem piosenki,
- cztery style: klasyczny, płyta winylowa, sam tekst i minimalistyczny.

Zębatka w prawym górnym rogu wyspy otwiera okno Opala. Wybierzesz w nim motyw, także taki w kolorach okładki grającego albumu albo z trzech własnych kolorów, oraz zmienisz kolejność zakładek i powiadomienia. Opal uruchamia się sam przy logowaniu, co też możesz tam wyłączyć. O nowej wersji powiadomi Cię w wyspie i zainstaluje ją jednym kliknięciem, a w oknie Opala, w „Aktualizacje”, przeczytasz, co się zmieniło. Na pełnym ekranie wyspa się chowa.

## Wymagania

- macOS 14 lub nowszy
- Xcode 16 lub nowszy, żeby zbudować aplikację

Opal jest zaprojektowany dla MacBooka z notchem. Na ekranie bez notcha wyspa pojawia się na środku górnej krawędzi.

## Instalacja

W Terminalu, w folderze projektu:

```bash
xcodebuild -project Opal.xcodeproj -scheme Opal -configuration Release -derivedDataPath build build
ditto build/Build/Products/Release/Opal.app /Applications/Opal.app
open /Applications/Opal.app
```

Przed aktualizacją zakończ działającego Opala z menu na pasku.

Żeby tylko wypróbować aplikację, otwórz `Opal.xcodeproj` w Xcode i naciśnij ⌘R.

## Zgody

macOS pyta o nie dopiero wtedy, gdy są potrzebne:

| Zgoda | Do czego służy |
| --- | --- |
| Automatyzacja: Spotify, Muzyka | odczyt utworu i sterowanie odtwarzaniem |
| Kalendarze | wydarzenia i przypomnienia o spotkaniach |
| Wklejanie z innych aplikacji | historia schowka |

Aplikacja jest podpisana lokalnie, więc po aktualizacji system może zapytać ponownie.

## Prywatność

- Opal nie ma konta, reklam ani statystyk.
- Historia schowka jest tylko w pamięci i znika po zamknięciu aplikacji. Hasła skopiowane z menedżerów haseł są pomijane, ale hasła skopiowanego ze zwykłego tekstu Opal nie rozpozna.
- Do Open-Meteo trafia wpisywana nazwa miasta i współrzędne wybranego miejsca, a na początku Warszawy.
- Do LRCLIB trafia tytuł, wykonawca i długość utworu, gdy tekst piosenki jest włączony w wyspie lub pokazywany na ekranie blokady.
- Okładki ze Spotify są pobierane z serwerów Spotify.
- Co kilka godzin Opal sprawdza na GitHubie, czy jest nowa wersja. Możesz to wyłączyć.

## Źródła danych

- Pogoda i wyszukiwanie miast: [Open-Meteo](https://open-meteo.com), licencja [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
- Teksty piosenek: [LRCLIB](https://lrclib.net)

## Ograniczenia

- Ekran blokady i wykrywanie pełnego ekranu korzystają z prywatnych funkcji macOS, więc aktualizacja systemu może je zepsuć.
- Nie każda piosenka ma tekst w LRCLIB.
- Gry, które tylko rozciągają okno na cały ekran, mogą nie zostać wykryte.

## Licencja

Opala możesz za darmo pobrać i używać. Nie wolno go zmieniać, sprzedawać ani udostępniać dalej. Szczegóły są w pliku [LICENSE](LICENSE).
