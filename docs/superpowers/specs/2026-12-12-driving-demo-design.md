# Demo jazdy samochodem — projekt

Data: 2026-12-12 · Branch: `demo/driving-prototype` · Godot 4.7 (Forward+, Jolt)

## Cel

Grywalny prototyp: prowadzisz samochód z pierwszej osoby i sam zmieniasz biegi
(sprzęgło na Shifcie, lewarek na mysz). Ma pokazać, czy takie prowadzenie daje
frajdę, zanim dojdą klimat i grafika na jam.

Demo jest udane, gdy da się ruszyć, przejść przez biegi 1–5, zahamować, wrzucić
R i cofnąć, a obsługa lewarka nie walczy z graczem.

**Poza zakresem:** dźwięk, obroty i obrotomierz, gaśnięcie silnika, uszkodzenia,
ruch uliczny, menu, docelowa grafika, gamepad, eksport.

## Sterowanie

| Wejście | Akcja (Input Map) | Działanie |
|---|---|---|
| ← / → | `steer_left`, `steer_right` | skręcanie |
| ↑ | `throttle` | gaz w kierunku wrzuconego biegu (1–5 do przodu, R do tyłu) |
| ↓ | `brake` | tylko hamulec, nigdy nie cofa |
| Shift (przytrzymanie) | `clutch` | sprzęgło |
| lewy przycisk myszy | — | przeciąganie gałki lewarka |
| Q / E | `indicator_left`, `indicator_right` | kierunkowskazy |

Strzałki i Q/E muszą działać także przy wciśniętym Shifcie.

Pierwotny opis mówił „strzałka do tyłu — cofanie”. Zastępuje to decyzja o biegu R:
cofa się gazem na R.

## Ekran

```
+--------------------------------------+
|        świat 3D (droga, bryły)       |
|   <                              >   |  kontrolki kierunkowskazów
|======= deska: prędkość, bieg ========|
|      (kierownica)         1  3  5    |
|                           +--+--+ N  |  lewarek (mysz)
|                           2  4  R    |
+--------------------------------------+
```

- Kokpit to płaska nakładka 2D na dole ekranu (ok. 40% wysokości). Kamera jest
  sztywno przypięta do auta, na wysokości oczu kierowcy, a horyzont wypada nad
  deską.
- Kokpit stoi w miejscu. Ruszają się tylko kierownica (obraca się ze skrętem),
  gałka lewarka i kontrolki.
- Deska pokazuje prędkość (km/h), wrzucony bieg i stan sprzęgła.
- Kokpit skaluje się z oknem i trzyma dolnej krawędzi.
- Cała grafika to kształty zastępcze rysowane w Godocie, bez plików graficznych.

## Skrzynia biegów

- Układ H: kolumny 1/2, 3/4, 5/R. Góra: 1, 3, 5. Dół: 2, 4, R. Środkowa linia to N.
- Gałka porusza się tylko po kanałach H i tylko przy wciśniętym sprzęgle. Bez
  sprzęgła ani drgnie.
- Bieg jest wrzucony, gdy gałka dojdzie do końca kanału. Po puszczeniu myszy
  w połowie drogi gałka przeskakuje do bliższego końca: biegu albo N.
- Puszczenie Shiftu w trakcie przeciągania przerywa je i ustawia gałkę tak samo
  jak puszczenie myszy.
- R nie wchodzi, gdy auto toczy się do przodu szybciej niż 2 km/h. Biegi 1–5 nie
  wchodzą, gdy toczy się tak do tyłu.

## Jazda

Wartości startowe, do strojenia w grze:

| Bieg | Przyspieszenie (m/s²) | Prędkość maks. (km/h) | Pełna moc od (km/h) |
|---|---|---|---|
| 1 | 6,0 | 20 | 0 |
| 2 | 4,5 | 40 | 10 |
| 3 | 3,5 | 60 | 25 |
| 4 | 2,5 | 90 | 40 |
| 5 | 1,8 | 120 | 60 |
| R | 4,0 | 20 | 0 |

- Poniżej progu „pełna moc od” przyspieszenie spada do 25%, więc ruszanie
  z wysokiego biegu jest ospałe. To sprawia, że biegi mają znaczenie.
- Napęd działa tylko przy wrzuconym biegu i puszczonym sprzęgle.
- Bez gazu auto wytraca 1 m/s², a z biegiem i puszczonym sprzęgłem 2 m/s²
  (hamowanie silnikiem). Hamulec daje 12 m/s².
- Po redukcji przy zbyt dużej prędkości auto zwalnia (6 m/s²) do maksimum
  nowego biegu.
- Skręt: stojące auto nie obraca się. Przy cofaniu obrót odwraca się jak
  w prawdziwym samochodzie. Im szybciej, tym łagodniejszy skręt.
- Uderzenie w przeszkodę zatrzymuje lub spowalnia auto. Licznik pokazuje
  faktyczną prędkość.

## Kierunkowskazy

Q i E przełączają lewy i prawy. Włączony może być tylko jeden, ponowne naciśnięcie
go wyłącza. Na razie to tylko stan (flagi i sygnał o zmianie) oraz migająca
strzałka na desce, żeby dało się to sprawdzić. Nie wyłączają się same.

## Świat

Płaski teren ok. 400 × 400 m z niewidzialnymi ścianami na brzegach, droga w pętli,
około 30 brył i słupków z kolizją jako punkty odniesienia, niebo i jedno światło.

## Podział na części

| Część | Odpowiada za | Zależy od |
|---|---|---|
| `car/gearbox.gd` | pozycje biegów, parametry, czy bieg może wejść | — |
| `car/drivetrain.gd` | nowa prędkość z: prędkości, biegu, gazu, hamulca, sprzęgła, czasu | `gearbox.gd` |
| `car/car.tscn` | `CharacterBody3D` z kamerą: wejścia, skręt, kolizje, kierunkowskazy, sygnały | obie powyższe |
| `ui/gear_lever.tscn` | geometria H i przeciąganie, zgłasza wybrany bieg | — |
| `ui/cockpit.tscn` | deska, kierownica, kontrolki | stan auta |
| `world/world.tscn` | teren, droga, przeszkody, światło | — |
| `main.tscn` | składa całość i łączy sygnały (scena główna projektu) | wszystkie |

Auto nie zna interfejsu: wystawia stan i sygnały, a `main.tscn` je łączy.

## Sprawdzanie

- Testy (`res://tests/`): skrzynia (kiedy bieg może wejść), napęd (sprzęgło, N,
  R, redukcja, hamulec), geometria lewarka (gałka nie opuszcza kanałów,
  przeskakiwanie po puszczeniu).
- W uruchomionej grze: brak błędów w logach, zrzut ekranu, przejazd 1 → 3 → N → R.
- Wrażenia z jazdy i obsługi lewarka ocenia człowiek.

## Rozważane podejścia

**Model jazdy**
1. **`CharacterBody3D` z własną prędkością (wybrane):** przewidywalne, łatwe
   w testach i strojeniu; brak przechyłów i poślizgów.
2. `VehicleBody3D`: gotowe zawieszenie, ale trudne w regulacji, a biegi i tak
   trzeba napisać samemu.
3. `RigidBody3D` z zawieszeniem na raycastach: najlepsze wyczucie auta, za duży
   koszt jak na demo.

**Kokpit:** nakładka 2D (wybrana) albo modele 3D przy kamerze, które dają głębię
kosztem pracy nad modelami i klikaniem w 3D.

**Zmiana biegu:** przeciąganie po H (wybrane), kliknięcie numeru (prostsze, słabsze
wyczucie) albo ruch myszy bez łapania (ukryty kursor, łatwo o pomyłkę).

## Zostawione implementującemu

Kolory, proporcje i układ brył, promienie skrętu i pozostałe liczby nienazwane
wyżej, nazwy węzłów i wewnętrzna struktura skryptów.
