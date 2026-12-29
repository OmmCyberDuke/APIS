# APIS · Android 1.6.2-a9

[Android APK · ARM64](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2-a9/APIS-1.6.2-a9-Android-arm64.apk) · [Képes útmutató](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2-a9/APIS-Android-utmutato.pdf) · [English](#english)

A telefonra csak az APK kell. A réten a **Felfedezés → Rovarok** lapon nyisd meg a kis **i** jelet. A **Megnézem** megmutatja a teljes rovart, a **Makró** gombbal egy részletét vizsgálhatod meg.

## A mobilprojekt megnyitása

1. Töltsd le a [teljes androidos Godot-projektet](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2-a9/APIS-1.6.2-a9-Android-Godot.zip) és bontsd ki egy üres mappába. A ZIP-ben a mobilváltozat kódja, modelljei, textúrái és az exportáláshoz szükséges sablon is benne vannak. A Windows-kiadás adatcsomagjait kihagyhatod.
2. A Godot 4.8 szerkesztőben nyisd meg a `source/project.godot` fájlt. Várd meg az importálást, majd az F5 billentyűvel indítsd a főjelenetet. A mobilváltozat a Compatibility megjelenítőt használja.
3. Saját exporthoz állítsd be a Godot Android-eszközeit és hozd létre a `build` mappát a `source` mellett. Az **Android** profil aláíratlan ARM64-es csomagot készít. A `templates` mappában a Godot módosított exportsablonja van. Ha saját kiadást telepítesz a hivatalos mellé, válassz másik csomagnevet, és a saját kulcsoddal írd alá.

Saját exportnál az aláírás előtt futtathatod a [kiegészítő ellenőrzést](verify_export.py). A Gitben elérhető segéd a ZIP mellé is letölthető. A projekt gyökeréből futtasd a `python verify_export.py build/APIS-unsigned.apk` parancsot. A program külön `build/APIS-checked.apk` példányban ellenőrzi az erőforrásokat és pótolja a második ikonhivatkozást. Ez a példány még igazításra és aláírásra vár.

A Gitben a szerkeszthető kódot és a kisebb fájlokat találod. A nagy fájlokat a fenti teljes ZIP tartalmazza. A [fájljegyzék](source.sha256) a kibontott projekt fájljaihoz tartozik. A [forrásjegyzék](source/Forrasok.txt) és a [licencek](source/licenses/) az egyes anyagok felhasználási feltételeit tartalmazzák.

A [Godot 4.8 módosításai](godot-4.8-android.patch) az érintés befejezésekor kapott utolsó koordinátákat és az alkalmazás háttérből való visszatérésekor az OpenGL rajzfelület újralétrehozását kezelik. Ezeket a változásokat a ZIP-ben lévő sablon már tartalmazza.

## English

Install only the APK on your phone. Open **Explore → Insects** and tap the **i** icon. **Visit** shows the insect, and **Macro** brings a detail into view.

### Open the mobile project

1. Download the [complete Android Godot project](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2-a9/APIS-1.6.2-a9-Android-Godot.zip) and extract it into an empty folder. It includes the mobile code, assets and export template. The Windows data packs are separate.
2. Open `source/project.godot` in Godot 4.8, let the editor import the assets and press F5. The mobile edition uses the Compatibility renderer.
3. To export your own build, configure the Godot Android tools and create a `build` folder next to `source`. The **Android** preset produces an unsigned ARM64 package. The APK inside `templates` is a custom engine template. To install your own version alongside the official release, use a different package name and sign with your own key.

For custom exports, download the optional [export check](verify_export.py) from Git into the extracted project folder. Before signing, run `python verify_export.py build/APIS-unsigned.apk` there. It checks the resources and restores the second icon reference in a new `build/APIS-checked.apk` copy. Align and sign that copy with your own tools.

The Git checkout contains code and small resources. The complete ZIP above includes the large files. See the [checksums](source.sha256), [credits](source/Forrasok.txt) and [licenses](source/licenses/).

The bundled template includes [two Godot 4.8 changes](godot-4.8-android.patch) for final touch coordinates and OpenGL surface recreation when resuming the app.
