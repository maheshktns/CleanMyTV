# Style E: cinematic landing + Apple TV-style rows

`home_style` switches Home between the classic layout (the default) and **Style E**:

* **Landing page** (focus in the dock): the wallpaper full screen, a big thin clock with the date under it on the
  left, the weather on the right (icon, temperature, condition, today's high and low), a dark gradient at the
  bottom for readability, one row of up to five dock apps on a frosted glass band near the bottom, and a small
  "All apps" hint under it. The pills, greeting and stats line are hidden.
* **Scrolled page** (Down from the dock): the dock row moves to the top of the screen, the wallpaper turns into
  a blurred, darker copy, a small weather and clock sit in the top-right corner, and the other apps follow in rows
  of five. The last row is **Inputs**, **Memory** (with the free RAM), **Bluetooth** and **Settings**, which do
  what the matching pills did. Up from the first row, Back, or Home goes back to the landing page.

Focus is a solid white ring with a soft shadow, so it shows on white tiles (YouTube) too. Manrope is the UI
font in both styles.

## Keys (config.xml defaults, all settable in config.json)

| Key | Default | Meaning |
| --- | --- | --- |
| `home_style` | `"classic"` | `"e"` turns Style E on; anything else is classic. Safe mode always shows classic. |
| `show_weather` | `true` | Style E's weather. It only applies in Style E, and the classic style never goes online for it. |
| `weather_latitude` | `18.67` | Latitude for the forecast (Pimpri-Chinchwad). |
| `weather_longitude` | `73.71` | Longitude for the forecast. |
| `weather_place` | `"Pimpri-Chinchwad"` | Shown after the condition ("Partly cloudy · Pimpri-Chinchwad"); `""` hides it. |
| `weather_units` | `"c"` | `"c"` for Celsius or `"f"` for Fahrenheit. |

Style E always uses five columns, the dock row with its glass band, no rows below the dock on the landing page,
no cinematic shelf, no dock title and no stats line, whatever `columns`, `rows_below_dock`, `dock_row`,
`dock_glass`, `dock_title`, `cinematic_home` and `show_stats` say. Those keys keep their values for the classic
style.

### Weather

The forecast comes from [Open-Meteo](https://open-meteo.com/) (free, no key) on a background thread, at most
every 30 minutes while Home is on screen, with 8-second timeouts. The last good answer is kept in the app's
files (`weather-<hash>.json`, one per place and unit) and shown at once on the next start, if it is less than six hours old. Without an
answer, the weather block is simply hidden: there are no error messages. It uses the INTERNET permission that
Search already had.

### Wallpaper

Style E uses the launcher's usual wallpaper, so a photo works the same way as in the classic style:

* Put the photo at `/sdcard/Android/data/com.gathin.tvhome/files/wallpaper.jpg` (any size up to 4K; it is
  scaled to cover the screen). Theme pushes with `tools/theme.sh` copy it there.
* Or put several in `.../files/wallpapers/` and set `"wallpaper_rotation_minutes"` (for example 30) to rotate
  them.
* Or pick one on the TV in Launcher settings → Wallpaper.
* `"wallpaper": false` switches it off. `"wallpaper_dim"` (0 to 90) darkens a bright photo. The landing page
  already has its own gradient at the bottom, so start with 0 to 15.

The scrolled page's blur is a 96×54 copy of the photo made once per picture and stretched over the screen.
That is cheap enough for the TV, so there is no blur shader running per frame.

## Recommended config.json

```json
{
  "home_style": "e",
  "dock_apps": [
    "com.google.android.youtube.tv",
    "com.amazon.amazonvideo.livingroom",
    "in.startv.hotstar",
    "org.jellyfin.androidtv"
  ],
  "weather_latitude": 18.67,
  "weather_longitude": 73.71,
  "weather_place": "Pimpri-Chinchwad",
  "weather_units": "c",
  "wallpaper_dim": 10
}
```

The package names are the usual Android TV ones (YouTube for TV, Prime Video, JioHotstar, Jellyfin). Check them
on the TV with `adb shell pm list packages | grep -iE "youtube|amazon|hotstar|jellyfin"`, because some TVs ship
other builds. Up to five dock apps fit; a fifth one (for example a Live TV app) goes at the end of the list.

## Turning it off

Set `"home_style": "classic"` (or remove the key) and push the theme again. Home then looks and behaves exactly as
before, apart from the Manrope font. Safe mode also always starts classic.

## Notes

* The four system tiles are not apps. They cannot be moved or hidden and are not saved in the tile order.
  Holding OK on **Settings** opens the menu the Settings pill had on hold (Launcher settings, Reorder, ...), so
  those stay reachable without the pills.
* If anything in Style E's setup fails, Home logs `TvHome.StyleE` and shows the classic header instead, so Home
  stays usable.
* With `app_library` on, the "App library" button stays at the very end of the grid, under the system row.
