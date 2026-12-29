# UI reels, in Flutter

UI ideas by Shailesh Kharat ([@dexter.in.the.terminal](https://instagram.com/dexter.in.the.terminal)) and [Maveric InfoTech](https://instagram.com/mavericinfotech), built in Flutter. One app, one folder per reel.

| Reel | Code | Extra files |
| --- | --- | --- |
| **Diya switch**: dark mode you light with a match | [`lib/reels/diya`](lib/reels/diya) | [`shaders/diya_flame.frag`](shaders/diya_flame.frag) |
| **Volume in mercury**: a glass dial that fills with liquid metal | [`lib/reels/mercury`](lib/reels/mercury) | [`shaders/mercury.frag`](shaders/mercury.frag) |
| **OTP ticket**: a code field that punches every digit out of a ticket | [`lib/reels/ticket`](lib/reels/ticket) | |

## Run it

    cd app
    flutter pub get
    flutter run

Works on Android and iPhone (iOS 16 or later). Tap a card to open a reel. Long press to come back.

## Use one reel in your own app

1. Copy its folder from `lib/reels`, plus `lib/shared`, and its shader if the table lists one.
2. Copy `fonts`, then the `shaders` and `fonts` lines from `pubspec.yaml`.
3. Show it: `FitScreen(child: DiyaReel())`, or the reel you copied

## Diya switch: what to change

| To change | Edit |
| --- | --- |
| Number of lamps | `count` in `thousand_lamps.dart` |
| Space between lamps | `21.5` in `thousand_lamps.dart` |
| How fast night spreads | `1.35` (seconds) in `diya_controller.dart` |
| Colours, day and night | `theme.dart` |
| The two screens | `home_screen.dart`, `settings_screen.dart` |

## Volume in mercury: what to change

| To change | Edit |
| --- | --- |
| Speed of the beat | `bpm` in `mercury_dial.dart` |
| Colours, quiet to loud | `_cool`, `_warm`, `_hot` in `mercury_reel.dart` |
| Size and number of spikes | `1.86` in `height()`, `mercury.frag` |
| How tall they get | `1.75` in the last line of `height()` |

The app keeps time by itself and plays no sound; the music in the reel was added to the video. To use it with your player, set the player's volume from `dial.volume`, and set `dial.beat` from its position: `seconds * bpm / 60`.

The liquid is drawn by the phone's graphics chip, pixel by pixel. If an older phone struggles, lower the `120` steps in `mercury.frag`.

## OTP ticket: use it for real

Copy one file, [`otp_ticket.dart`](lib/reels/ticket/otp_ticket.dart). No packages needed.

    OtpTicket(
      onSubmit: (code) => api.verify(code), // return true when the code is right
      onState: (state) {}, // typing, checking, wrong, right
    )

It is a real text field: the number keyboard, paste, delete and filling in the code from an SMS all work. If `onSubmit` throws, it counts as a wrong code. Set `length` for 4 digits. Colours and font are at the top of the file.

## Licence

[MIT](../LICENSE), copyright Shailesh Kharat and Maveric InfoTech. Use it in your own apps, paid work included. Keep the copyright notice with the code.

The fonts, Figtree and Bricolage Grotesque, have their own licence: SIL Open Font License.

Want something like this in your app? DM **PROJECT** to [@dexter.in.the.terminal](https://instagram.com/dexter.in.the.terminal) or [@mavericinfotech](https://instagram.com/mavericinfotech).
