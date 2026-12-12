# Deska rozdzielcza, GPS i siatka ulic — projekt

Data: 2026-12-12 · Branch: `demo/dashboard-gps` · Godot 4.7
Rozwija [demo jazdy](2026-12-12-driving-demo-design.md); to, czego tu nie ma, zostaje bez zmian.

## Cel

Kabina ma wyglądać i zachowywać się bardziej jak w prawdziwym aucie, a jazda ma
dostać cel, do którego prowadzi GPS w telefonie.

**Nie-cele:** dźwięk, gaśnięcie silnika, ruch uliczny, znaczniki celu w świecie 3D,
ulice jednokierunkowe, podpowiedzi skrętów, grafika z plików, menu gry.

**Porażka, nawet jeśli działa:** deska zasłania horyzont, kierownica zasłania
w spoczynku zegary lub strzałki, lewarek obsługuje się gorzej niż dziś.

## Ograniczenia

- Spike: proste i działające. Bez nowych testów; istniejące testy, które przestają
  pasować przez celową zmianę, poprawia się lub usuwa.
- Grafika to kształty rysowane w Godocie. Kokpit to nadal nakładka 2D i skaluje się
  z oknem (1152×648, 1536×648, 1152×864).
- Kokpit nie zna auta ani świata: dostaje stan do pokazania, `main.gd` łączy części.

## Podejścia

**Mapa** (wybrał człowiek): siatka ulic (**wybrana** — GPS ma co liczyć), pętla
z dwiema drogami na przełaj (mniej pracy, krótkie trasy), obecna pętla (GPS
pokazuje niewiele).

**Układ deski** (wybrał człowiek): jak w aucie (**wybrany**), zegary na środku
ekranu (czytelniej, mniej jak w aucie).

**Trasa:** `AStar2D` na grafie skrzyżowań (**wybrane**), siatka nawigacyjna (ścina
przez pasy drogi i place).

**Obraz mapy:** rysunek 2D z danych o drogach (**wybrany**), kamera z góry
w `SubViewport` (koszt renderowania, mniej czytelnie).

## Świat

- Siatka 5 × 5 skrzyżowań co 120 m: osie dróg na x i z ∈ {-240, -120, 0, 120, 240}.
- Teren 600 × 600 m z niewidzialnymi ścianami. Droga 10 m z przerywaną linią
  środkową (przerywaną także przez skrzyżowania nie trzeba czyścić).
- Słupki i niskie bryły przy drogach (co najmniej 8 m od osi), większe bryły
  wewnątrz kwartałów jako punkty orientacyjne. Stały seed.
- Auto startuje jak dziś: (0, 0, 40), przodem w stronę -Z.

## GPS i cel

- Cel to losowy punkt na drodze, co najmniej 300 m trasy od auta.
- Trasa to najkrótsza droga po ulicach od auta do celu, przeliczana na bieżąco
  (kilka razy na sekundę). Auto poza drogą liczy się od najbliższego punktu drogi.
  Trasa może kazać zawrócić.
- Cel osiągnięty, gdy auto jest do 12 m od niego (nie trzeba się zatrzymywać).
  Telefon pokazuje „Jesteś na miejscu” przez 3 s, potem losuje się nowy cel.
- **Telefon** w uchwycie na środku deski, zawsze widoczny. Pokazuje tylko dystans
  do celu w kilometrach z dwoma miejscami po przecinku („1,20 km”).
- **Klik w telefon** otwiera dużą mapę na środku ekranu: ulice, cała trasa, auto
  (strzałka z kierunkiem), cel, dystans. Północ (-Z) u góry. Zamyka ją klik w mapę,
  ponowny klik w telefon albo Esc. Gra się nie zatrzymuje, auto słucha klawiszy.

## Kierownica

- Obrót ±450° (2,5 obrotu od oporu do oporu) proporcjonalnie do skrętu.
- Skręt dochodzi do pełnego w ok. 1 s (dziś 0,25 s) i tak samo wraca. Promienie
  skrętu auta bez zmian.

## Zegary

- **Prędkościomierz** 0–140 km/h i **obrotomierz** 0–8000 obr/min z czerwonym polem
  od 6500: okrągłe tarcze ze wskazówką i opisaną skalą. Bez cyfrowego odczytu.
- Obroty (model tylko do wskazań, nie wpływa na napęd):
  - bieg wrzucony i sprzęgło puszczone: `6500 × |prędkość| / prędkość maks. biegu`,
    nie mniej niż 900, nie więcej niż 8000;
  - luz albo wciśnięte sprzęgło: z gazem 5000, bez gazu 900.
- Wskazówka obrotomierza nie przeskakuje, tylko dochodzi do wartości w ułamku sekundy.
- Silnik nie gaśnie.

## Deska

```
+------------------------------------------------+
|                  świat 3D                      |
|      ____________            +-----+           |
|  ___/ (RPM) <> (km/h)\___    | GPS |   _______ |
| |    .-''''''''-.        |   |1,2km|  | 1 3 5 ||
| |   /            \  ))   |   +-----+  | +-+-+ ||
| |  |------()------|      | [nawiewy]  | 2 4 R ||
+------------------------------------------------+
```

- Po lewej kierownica (większa niż dziś, dół może wychodzić poza ekran), za nią
  daszek z zegarami widocznymi przez wieniec. Pośrodku telefon w uchwycie
  i nawiewy, po prawej konsola z lewarkiem.
- Deska zajmuje dolne ok. 40% ekranu; daszek i telefon mogą lekko wystawać wyżej.
- **Kierunkowskazy:** dwie żółte strzałki w daszku między zegarami. Zgaszone są
  widoczne jako ciemny zarys, włączona miga. Znikają strzałki z rogów ekranu.
- Lewarek działa jak dziś, zmienia się tylko oprawa.
- Z deski znikają: numer biegu, cyfrowa prędkość i napis „SPRZĘGŁO” (gałka nadal
  zmienia kolor przy wciśniętym sprzęgle).

## Menu debug

Klawisz **F1** (akcja `debug_toggle`) pokazuje i chowa panel w lewym górnym rogu:
bieg, sprzęgło, obroty, prędkość (km/h), kąt kierownicy. Domyślnie ukryty.

## Zostawione implementującemu

Kolory, proporcje, rozmiary, nazwy węzłów i plików, podział na skrypty, liczba
i wielkość brył, pozostałe liczby nienazwane wyżej.

## Sprawdzanie

Sprawdzenie składni, istniejące testy (`bash scripts/run-tests.sh`), jedno
uruchomienie gry i odczyt logów. Wygląd i wrażenia z jazdy ocenia człowiek.
