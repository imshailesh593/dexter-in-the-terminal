# UI reels, in Flutter

UI ideas by Shailesh Kharat ([@dexter.in.the.terminal](https://instagram.com/dexter.in.the.terminal)) and [Maveric InfoTech](https://instagram.com/mavericinfotech), built in Flutter. One app, one folder per reel.

| Reel | Code | Extra files |
| --- | --- | --- |
| **Diya switch**: dark mode you light with a match | [`lib/reels/diya`](lib/reels/diya) | [`shaders/diya_flame.frag`](shaders/diya_flame.frag) |

## Run it

    cd app
    flutter pub get
    flutter run

Works on Android and iPhone (iOS 16 or later). Tap a card to open a reel. Long press to come back.

## Use one reel in your own app

1. Copy its folder from `lib/reels`, plus `lib/shared`, and its shader if the table lists one.
2. Copy `fonts`, then the `shaders` and `fonts` lines from `pubspec.yaml`.
3. Show it: `FitScreen(child: DiyaReel())`

## Diya switch: what to change

| To change | Edit |
| --- | --- |
| Number of lamps | `count` in `thousand_lamps.dart` |
| Space between lamps | `21.5` in `thousand_lamps.dart` |
| How fast night spreads | `1.35` (seconds) in `diya_controller.dart` |
| Colours, day and night | `theme.dart` |
| The two screens | `home_screen.dart`, `settings_screen.dart` |

## Licence

[MIT](../LICENSE), copyright Shailesh Kharat and Maveric InfoTech. Use it in your own apps, paid work included. Keep the copyright notice with the code.

The fonts, Figtree and Bricolage Grotesque, have their own licence: SIL Open Font License.

Want something like this in your app? DM **PROJECT** to [@dexter.in.the.terminal](https://instagram.com/dexter.in.the.terminal) or [@mavericinfotech](https://instagram.com/mavericinfotech).
