# CleanMyTV

My own take on the [CleanYourTV](https://github.com/Gathin23/cleanyourtv) home screen: a clean, ad-free,
Apple TV-style Home for a Google TV, with a big clock, live weather, HD wallpapers and one-press system tiles.

![Home screen](docs/screenshots/home.jpg)

Running every day on a Skyworth SW-22AE NF Google TV (Android 11). Google TV itself stays installed: nothing
is uninstalled or disabled.

## What's new

### 1. A cinematic Home screen

A full-screen wallpaper, a big thin clock with the date, and the weather on the right (temperature, condition,
today's high and low). Your five favourite apps sit on a frosted-glass dock at the bottom.

![Home screen with the glass dock](docs/screenshots/home-glass.jpg)

### 2. All your apps, Apple TV-style

Press Down and the dock slides to the top, the wallpaper blurs, and the rest of your apps follow in neat rows.
Popular apps (Prime Video, YouTube, JioHotstar, Netflix, ZEE5, Sony LIV, Jellyfin, Wholphin, VLC) get full-size
HD tiles instead of small icons.

![All apps](docs/screenshots/apps.jpg)

### 3. A system row at the bottom

One press for the things you actually need:

- **Inputs**: a pop-up list of HDMI 1 / 2 / 3 and AV.
- **Memory**: a ring shows free RAM, and pressing it closes apps running in the background.
- **Bluetooth**: opens the "pair a remote or accessory" screen directly.
- **Settings**: the TV's settings. Press and hold a tile for more options.

![System row with the Inputs list open](docs/screenshots/system-row.jpg)

### 4. HD wallpapers you control

Around 40 HD landscape photos that change on their own. On the new **Display** page you choose how often
(5 min, 10 min, 20 min, 1 hour, or Always the same one), skip to the next photo, or pin your favourite.

| Display settings | Pin a photo |
|---|---|
| ![Display page](docs/screenshots/display.jpg) | ![Pin a photo](docs/screenshots/pin-photo.jpg) |

The Display page also sets apps per row (4, 5 or 6), the All apps background, and the dock style
(Solid, Glass or Clear).

### 5. Google TV is one tile away

A **Google TV** tile opens the original Google TV home when you want its recommendations. Pressing **Home**
brings you straight back to CleanMyTV.

![Google TV tile](docs/screenshots/google-tv-tile.jpg)

### 6. Home always means CleanMyTV

Whatever app you are in (YouTube, Hotstar, Settings), the remote's **Home** button comes back here, including
after the TV sleeps or restarts. It works with Google TV still installed, using a small "Home button" helper
that you switch on in the TV's accessibility settings.

## Can I use it on my TV?

This is a personal project, not a ready-made app, and it has been tested on one TV only. The changes are kept
as patches (the numbered folders, applied in order) on top of the CleanYourTV launcher.

If you have an Android TV or Google TV and want a cleaner Home screen, start with the original
[CleanYourTV](https://github.com/Gathin23/cleanyourtv). It supports hundreds of TV models and explains every
step, including how to undo it.

## Credits

- [CleanYourTV](https://github.com/Gathin23/cleanyourtv) by Gathin (MIT License): the launcher this is built on.
- Weather from [Open-Meteo](https://open-meteo.com/).
- [Manrope](https://fonts.google.com/specimen/Manrope) font (SIL Open Font License).

## Developer notes

The rest of this repo is the working log of how each feature was built and tested on the TV: instructions,
reports, logs and the patches themselves. See [00-README.md](00-README.md).
