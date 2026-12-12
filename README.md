# Skyway Orbit — Garmin vívoactive 6 Watch Face

Open-source tactical & telemetry AMOLED watch face by **Skyway Labs** built natively in Monkey C for the Garmin **vívoactive 6** (390×390 AMOLED, Connect IQ SDK 9.3.1).

👉 **[Live Visual Showcase & Colorway Gallery](https://rivasmario.github.io/skyway-orbit/)**

![Skyway Orbit — Fenix Orange & Cyan](docs/images/theme_1.png)

## Features (v1.2.0)
- **10 Built-In AMOLED Colorways** (switchable directly on-watch via *Watch Face → Customize* or Connect IQ phone settings):
  - **Fenix Orange & Cyan** *(default)*, **Starbucks Steel & Green**, **Titanium Slate Gray**, **Coyote FDE & Olive**, **Classic Yellow**, **Cyber Cyan & Coral**, **Tactical Amber**, **Night Ops Red**, **Phosphor Green**, **Stealth Mono + Red**
- **20 Swappable Curved Rim Gauges** (native `Graphics.getVectorFont()` + `dc.drawRadialText()` with live goal/illumination progress arcs):
  - **Tactical / Field (default layout):** WGS84 MGRS 4-digit Grid (`15S UD 43 02`), BMNT / Sunrise / Sunset / EENT Civil Twilight, Military Zulu (`ZULU 0101Z`), Geo Coordinates (`38.86N 94.80W`), Moon Illumination % (`MOON 7%`), Julian Day of Year (`DOY 345`)
  - **Fitness & Weather:** Calories, Humidity, UTC Time, Steps, Distance, Body Battery, Stress, Feels Like, Wind Speed, Rain %, Battery Days, Active Min/Wk, Week #, Off
- **11 Swappable Corner Telemetry Rings:**
  - Bluetooth, Notifications, Body Battery Ring, Step Goal Ring, Moon Illumination Ring, Do Not Disturb, Stress Ring, Active Min Ring, Alarms, Rain % Ring, Off
- **NVG-Safe Red-Only AOD:** Optional toggle renders burn-in-safe Always-On Display in ultra-low-glare tactical red (`#660000`) regardless of daytime theme.
- **Zero Extra GPS Drain:** MGRS, Geo Coordinates, and BMNT/EENT twilight compute from your watch's last Activity/Position/Weather fix and cache it in on-watch `Storage`.

## Building Locally (Windows)
1. Install the [Garmin Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/), activate SDK 9.3+, and download the **vívoactive 6** device pack.
2. Generate a free developer key (`~/.garmin/developer_key.der` — never commit your key).
3. Build:
   ```powershell
   .\build.ps1           # Debug .prg for simulator
   .\build.ps1 -Release  # Release .prg for USB sideloading (GARMIN\APPS)
   .\build.ps1 -ExportIq # Store/Beta .iq package for apps.garmin.com/developer
   ```

## License
MIT — free to fork, customize, and sideload.
