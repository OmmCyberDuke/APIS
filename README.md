# APIS · Kaptár a réten

**Android 1.6.2-a9** · **Windows 1.6.2.0** · Godot 4.8 · Magyar és angol menü

[4K-s bejárás · 90 mp](https://drive.google.com/file/d/1MPlQG4aQTIlXIlml1fOaUDF8pzVeFVC5/view) · [Android APK](#letöltés-androidra) · [Windows letöltés](#letöltés-windowsra) · [Windows-irányítás](#irányítás) · [Godot-projekt](#a-godot-projekt) · [English](README.en.md)

![Virágport szállító háziméh a kaptár röpdeszkáján](images/bee.jpg)

Repülj át a pipacsok fölött, keress egy virágporral hazatérő méhet, és kövesd a kaptár bejáratáig. A fa oldalához közelítve láthatóvá válik a méztér és a fiasítás. A rét szélén a termeszvár járatain át a gombakertekhez és a királynő kamrájához juthatsz el.

Az APIS szabadon bejárható 3D-s természetrajzi bemutató. Te irányítod a kamerát. Az állatok közben önállóan mozognak. A másfél perces körutat Androidon a lejátszás gombbal, Windowson az **F3** billentyűvel indíthatod.

| A rét a kaptárral | A méhanya és a dolgozók | Az imádkozó sáska |
| --- | --- | --- |
| ![Rét](images/meadow.jpg) | ![Méhanya](images/queen.jpg) | ![Imádkozó sáska](images/mantis.jpg) |

## Letöltés Androidra

**[Android APK · 433 MB](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2-a9/APIS-1.6.2-a9-Android-arm64.apk)** · [Képes útmutató · PDF](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2-a9/APIS-Android-utmutato.pdf) · [Kiadási jegyzetek és ellenőrző összegek](https://github.com/OmmCyberDuke/APIS/releases/tag/v1.6.2-a9)

A **64 bites ARM** telefonra vagy táblagépre csak az APK-t töltsd le. Nyisd meg a Letöltések mappából, majd válaszd a **Telepítés** vagy a **Frissítés** gombot. A verziószámot a **Kijelző** lapon találod. Az alkalmazás internetkapcsolat nélkül is használható.

A bal oldali karral haladhatsz, a jobb oldali nyilakkal emelkedhetsz és süllyedhetsz. Húzd szét két ujjad a nagyításhoz. Kezdetben a mozgás sebessége 50%, és felfelé húzva lefelé nézel. Mindkettőt módosíthatod az **Irányítás** lapon.

Próbáld ki a **Felfedezés → Rovarok** lapon a sávos szitakötőt. Koppints az **i** jelre, majd válassz a két nézet közül.

| A faj adatlapja | Megnézem | Makró |
| --- | --- | --- |
| ![A sávos szitakötő adatlapja](images/android-card.png) | ![A teljes szitakötő egy levélen](images/android-visit.png) | ![A szitakötő szeme közelről](images/android-macro.png) |

*A képek az a9-es APK futása közben, Android 14-es emulátoron készültek.* Ha egy rovar részben hiányzik, válaszd a **Kijelző → Rovarok megjelenítése → Kompatibilis** beállítást.

A mobilváltozat szerkesztéséhez lásd az [androidos Godot-projektet](Android/README.md).

## Letöltés Windowsra

64 bites Windows és a Godot Forward+ megjelenítőjét támogató videokártya szükséges. A teljes csomag letöltéséhez és kicsomagolásához körülbelül 8 GB szabad tárhelyet ajánlunk.

### Google Drive

Elég az egyik fájlt letöltened. A ZIP ugyanazt az **Apis.exe** fájlt tartalmazza a képes útmutatóval, a rovar- és virágalbummal, valamint a licencekkel együtt.

| Letöltés | Méret | Indítás |
| --- | --- | --- |
| [Teljes csomag · ZIP](https://drive.google.com/file/d/1Tbxe4aEOGFJ0eTppQSFGSIBZec8cJd_P/view) | 3,14 GB | Bontsd ki a teljes mappát, majd indítsd el az **Apis.exe** fájlt. A képes útmutatót az **Utmutato.html** fájlban találod. |
| [Önálló Apis.exe](https://drive.google.com/file/d/10P8QdQsAc19QiWyOg15167NX4L4BchHn/view) | 3,44 GB | Mentsd a gépedre, majd indítsd el. A teljes bejárható világ és a programon belüli fajleírások ebben is elérhetők. |

Az első betöltés fél percig vagy tovább is eltarthat. Az **F3** elindítja a körutat, a **Tab** megnyitja a képes helyszínválasztót.

### Letöltés a GitHubról

A [v1.6.2 kiadás](https://github.com/OmmCyberDuke/APIS/releases/tag/v1.6.2) ugyanezt a teljes ZIP-et kínálja két részben. Ha a Drive-ról már letöltötted a programot, ezt a részt kihagyhatod.

1. Mentsd a [ZIP első részét](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2/Apis-1.6.2-Program-Windows-x64.zip.001) és a [második részét](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2/Apis-1.6.2-Program-Windows-x64.zip.002) **ugyanabba a mappába**. Hagyd meg a fájlneveket.
2. Nyisd meg a `.zip.001` fájlt a [7-Zip](https://www.7-zip.org/) programmal és bontsd ki a teljes mappát.
3. Indítsd el a kicsomagolt mappában az **Apis.exe** fájlt.

Ha van Python 3.9 vagy újabb a gépeden, a [letöltő](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2/prepare_apis.py) önállóan is használható. Mentsd egy írható mappába és onnan indítsd az alábbi paranccsal. Letölti, összefűzi és ellenőrzi a ZIP-et. A meglévő részeket helyben olvassa. A kész ZIP-et a Windows Intézővel is kibonthatod.

```powershell
py -3 prepare_apis.py
```

<details>
<summary>A Windows-fájlok SHA-256 ellenőrző összegei</summary>

**Apis-1.6.2-Program-Windows-x64.zip**

```text
8848477d1a4b3fbe8fa88d904ab55386a9f94b01150d79a4e3bb3156aac120d1
```

**Apis.exe**

```text
d1851e2e34b1a37df3c993abd0fccf10ff18b45f827ca9715ba952a1d4c58e25
```

A részek és az adatcsomagok külön is [ellenőrizhetők](downloads.sha256).

</details>

## Irányítás

**Windows** · [Érintéses irányítás Androidon](#letöltés-androidra)

| Művelet | Irányítás |
| --- | --- |
| Körülnézés és kurzor | Egérmozgatás, jobb kattintás a váltáshoz |
| Haladás | W A S D vagy a nyilak, Q lefelé, E felfelé |
| Sebesség | Shift gyorsít, Alt lassít |
| Közelítés | Görgő a mozgáshoz, Ctrl + görgő a helyben nagyításhoz |
| Fajleírás és makró | Kattints a fajjelölőre. A kijelölt rovart a Z mutatja közelről. |
| Nézetválasztó és térkép | Tab és F2 |
| Kaptár és termeszvár | 8 a metszethez, U a termeszvárhoz, Enter a helyi bejáráshoz |
| Réti körút | F3 elindít, megállít és folytat. Shift + F3 újrakezd. |
| Súgó és grafika | F1 és F5. A jobb felső sarokban nyelvet is válthatsz. |
| Visszatérés | Home |

Barangoláshoz próbáld ki az **Egyenletes** profilt **Automatikus** 3D felbontással. Makrófotókhoz a **Maximális** profil adja a legtöbb részletet. A kezelőfelület élessége független a 3D felbontástól.

## A Godot-projekt

[Android-projekt és exportsablon](Android/README.md) · Az alábbi lépések a **Windows-projektre** vonatkoznak.

A tárolóban találod a jelenetet, a kódot, az árnyalókat, a menüket és a hangokat. A nagy modellek és textúrák két adatcsomagban vannak. A GitHub **Source code** archívumának kibontása vagy a klónozás után a projekt gyökeréből futtasd a következő parancsot.

```powershell
py -3 prepare_apis.py project
```

A segédprogram a Python szabványos könyvtárát használja. Az összesen 688 nagy fájlt visszahelyezi a projektbe, majd [mind az 1231 fájlt ellenőrzi](source.sha256). Kézi letöltéshez tedd az [első](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2/APIS-1.6.2-Assets-01.zip) és a [második](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2/APIS-1.6.2-Assets-02.zip) adatcsomagot a `downloads` könyvtárba, és add meg a `--offline` kapcsolót.

Nyisd meg a [source/project.godot](source/project.godot) fájlt a Godot 4.8 szerkesztőben. Várd meg az importálást, majd az F5-tel indítsd a főjelenetet. A Windows-exporthoz a Godot 4.8 x86-64 sablonjait másold a `tools/templates` mappába `windows_release_x86_64.exe` és `windows_debug_x86_64.exe` néven. Hozd létre a `build` mappát. Az export helye `build/Apis.exe`. A kiadás útmutatója és albumai a kész Windows-csomag részei.

## A bemutató határai

A méhcsalád és a többi rovar viselkedését szemléltető modellek adják. A közép-európai rét szélén egy namíbiai termeszfészek külön bemutatómodellje látható. A megfigyeléshez rövidebb járatokat, kisebb egyedszámot és mesterséges belső világítást használunk.

## Alkotók és források

A rovarfelmérések és a képi anyagok készítőit, a módosításokat és a hozzájuk tartozó licenceket a [forrásjegyzék](source/Forrasok.txt) sorolja fel. Külön olvasható a [Godot és a betűtípusok licencszövege](licenses/). Az egyes anyagok licence a megjelölt alkotásokra vonatkozik.
