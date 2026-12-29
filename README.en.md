# APIS · Hive in the Meadow

**Android 1.6.2-a9** · **Windows 1.6.2.0** · Godot 4.8 · English and Hungarian

[Watch the 90-second 4K tour](https://drive.google.com/file/d/1MPlQG4aQTIlXIlml1fOaUDF8pzVeFVC5/view) · [Android APK](#android-download) · [Windows download](#windows-download) · [Windows controls](#controls) · [Godot project](#godot-project) · [Magyar](README.md)

![A honey bee carrying pollen on the landing board](images/bee.jpg)

Follow a worker bee over a wildflower meadow to the landing board. Move close to the right wall of the hive to see the honey super and the brood below it. On the other side of the meadow, a trail leads into a termite mound, past the fungus gardens and down to the queen's chamber.

APIS is an interactive 3D natural history exhibit. You control the camera and the animals go about their day. For a 90-second tour, tap the play button on Android or press **F3** on Windows.

| The meadow | Queen and workers | European mantis |
| --- | --- | --- |
| ![Meadow](images/meadow.jpg) | ![Bees](images/queen.jpg) | ![Mantis](images/mantis.jpg) |

## Android download

**[Android APK · 433 MB](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2-a9/APIS-1.6.2-a9-Android-arm64.apk)** · [Illustrated guide in Hungarian · PDF](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2-a9/APIS-Android-utmutato.pdf) · [Release notes and checksums](https://github.com/OmmCyberDuke/APIS/releases/tag/v1.6.2-a9)

On a **64-bit ARM** phone or tablet, download just the APK. Open it from Downloads and select **Install** or **Update**. The app works offline. To switch to English, open the settings icon in the top right and choose **Hang és nyelv → Language → English**.

Use the left stick to move, the arrows on the right to change height and two fingers to zoom. Movement starts at 50% speed. Swipe up to look down. You can change both settings under **Controls**.

Open **Explore → Insects** and tap the **i** icon for the banded demoiselle. Choose **Visit** for the whole insect or **Macro** for a close-up.

| Species card | Visit | Macro |
| --- | --- | --- |
| ![Banded demoiselle information](images/android-card.png) | ![The damselfly on a leaf](images/android-visit.png) | ![Close-up of the damselfly’s eye](images/android-macro.png) |

*Captured from the a9 APK running on an Android 14 emulator.* If an insect appears incomplete, choose **Display → Insect rendering → Compatible**.

See the [Android Godot project](Android/README.md#english) to edit the mobile edition.

## Windows download

Use 64-bit Windows with a GPU that supports Godot’s Forward+ renderer. Allow about 8 GB of free space for the full ZIP and extracted folder.

### Google Drive

Choose one download. The ZIP contains the same **Apis.exe** along with the illustrated guide, the insect and flower albums, and license notices.

| Download | Size | Getting started |
| --- | --- | --- |
| [Full package · ZIP](https://drive.google.com/file/d/1Tbxe4aEOGFJ0eTppQSFGSIBZec8cJd_P/view) | 3.14 GB | Extract the entire folder and run **Apis.exe**. Open **Utmutato.html** for the illustrated guide. |
| [Standalone Apis.exe](https://drive.google.com/file/d/10P8QdQsAc19QiWyOg15167NX4L4BchHn/view) | 3.44 GB | Save the file to your computer and run it. The entire world and in-app species notes are included. |

The first launch can take half a minute or more. Press **F5** and select English at the top right. **F3** starts the tour and **Tab** opens the illustrated view selector.

### Download from GitHub

The [v1.6.2 release](https://github.com/OmmCyberDuke/APIS/releases/tag/v1.6.2) offers the same full ZIP in two parts. Skip this section if you downloaded the program from Drive.

1. Download [part 1](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2/Apis-1.6.2-Program-Windows-x64.zip.001) and [part 2](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2/Apis-1.6.2-Program-Windows-x64.zip.002) to **the same folder**. Keep the filenames.
2. Open the `.zip.001` file in [7-Zip](https://www.7-zip.org/) and extract the entire folder.
3. Run **Apis.exe** in the extracted folder.

If you have Python 3.9 or later, save the [download helper](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2/prepare_apis.py) in a writable folder and run the following command there. It downloads, joins and verifies the ZIP. Existing parts are read locally. You can extract the finished ZIP in Windows Explorer.

```powershell
py -3 prepare_apis.py
```

<details>
<summary>SHA-256 checksums for the Windows downloads</summary>

**Apis-1.6.2-Program-Windows-x64.zip**

```text
8848477d1a4b3fbe8fa88d904ab55386a9f94b01150d79a4e3bb3156aac120d1
```

**Apis.exe**

```text
d1851e2e34b1a37df3c993abd0fccf10ff18b45f827ca9715ba952a1d4c58e25
```

[Checksums for individual downloads](downloads.sha256)

</details>

## Controls

**Windows** · [Touch controls on Android](#android-download)

| Action | Control |
| --- | --- |
| Look around | Move the mouse. Right-click to switch between free look and the pointer. |
| Move | W A S D or the arrow keys. Q descends and E climbs. |
| Speed | Hold Shift for faster travel or Alt for small adjustments. |
| Zoom | Use the wheel to move closer, Ctrl + wheel to zoom in place. |
| Identify a species | Click its field label. Press Z to see the selected insect up close. |
| View selector and map | Tab and F2 |
| Hive and termite mound | 8 for the cutaway, U for the mound, Enter for the local tour |
| Meadow tour | F3 to start, pause or resume. Shift + F3 to restart. |
| Help and display | F1 and F5. Both panels have a language switch at the top right. |
| Go home | Home |

For free flight, try **Balanced** with **Automatic** 3D resolution. For close-ups, try **Maximum**. The interface stays sharp at lower 3D resolutions.

## Godot project

[Android project and export template](Android/README.md#english) · The steps below cover the **Windows project**.

The repository includes scenes, scripts, shaders, menus and audio. The larger meshes and textures ship in two release archives. Clone the repository or extract the GitHub source archive, then run this command from the project root.

```powershell
py -3 prepare_apis.py project
```

The helper uses the Python standard library. It restores 688 data files and [checks all 1,231 project files](source.sha256). To work offline, place [asset archive 1](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2/APIS-1.6.2-Assets-01.zip) and [asset archive 2](https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.2/APIS-1.6.2-Assets-02.zip) in `downloads` and add `--offline` to the command.

Open [source/project.godot](source/project.godot) in Godot 4.8. Wait for the import, then press F5 to run the main scene. For Windows exports, place the Godot 4.8 templates `windows_release_x86_64.exe` and `windows_debug_x86_64.exe` under `tools/templates` and create the `build` folder. The export path is `build/Apis.exe`. The illustrated guide and albums are included in the Windows release.

## Scope of the simulation

APIS models selected behaviors of bees and other insects. A Namibian termite nest is presented as an exhibit at the edge of a Central European meadow. The passages are shortened, the population is reduced and interior lighting is added for observation.

## Credits

The [asset register](source/Forrasok.txt) lists the original scans, photographs, modifications, creators and licenses. The [license directory](licenses/) contains the Godot and font notices. Each license applies to the material it identifies.
