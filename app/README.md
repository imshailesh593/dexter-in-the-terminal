# UI reels, in Flutter

UI ideas by Shailesh Kharat ([@dexter.in.the.terminal](https://instagram.com/dexter.in.the.terminal)) and [Maveric InfoTech](https://instagram.com/mavericinfotech), built in Flutter. One app, one folder per reel.

| Reel | Code | Extra files |
| --- | --- | --- |
| **Diya switch**: dark mode you light with a match | [`lib/reels/diya`](lib/reels/diya) | [`shaders/diya_flame.frag`](shaders/diya_flame.frag) |
| **Volume in mercury**: a glass dial that fills with liquid metal | [`lib/reels/mercury`](lib/reels/mercury) | [`shaders/mercury.frag`](shaders/mercury.frag) |
| **OTP ticket**: a code field that punches every digit out of a ticket | [`lib/reels/ticket`](lib/reels/ticket) | |
| **Swipe to shred**: delete a row like a sheet of paper, and undo it | [`lib/reels/shred`](lib/reels/shred) | |
| **Falling basket**: what you add to the cart really drops in | [`lib/reels/basket`](lib/reels/basket) | |
| **Slide to pay**: roll a coin into the slot, get a receipt | [`lib/reels/pay`](lib/reels/pay) | |
| **Password lock**: a better password builds a better lock | [`lib/reels/lock`](lib/reels/lock) | |
| **Smile rating**: 1 to 5, by pulling the mouth | [`lib/reels/smile`](lib/reels/smile) | |
| **Shoot the sun**: dark mode with a bow and arrow | [`lib/reels/arrow`](lib/reels/arrow) | |
| **Eclipse switch**: slide the moon over the sun for dark mode | [`lib/reels/eclipse`](lib/reels/eclipse) | |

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

## Swipe to shred: use it for real

Copy one file, [`shred_to_delete.dart`](lib/reels/shred/shred_to_delete.dart). No packages needed. Use it where you would use `Dismissible`.

    ShredToDelete(
      key: ValueKey(mail.id),
      onDeleted: () => setState(() => mails.remove(mail)),
      child: MailRow(mail),
    )

A short pull lets go of the row again. For Undo, put the item back in your list with a new key and `restored: true`; [`shred_reel.dart`](lib/reels/shred/shred_reel.dart) shows how. `strips` sets how many pieces it is cut into.

## Falling basket: use it for real

Copy one file, [`falling_basket.dart`](lib/reels/basket/falling_basket.dart). No packages needed. Put `FallingBasket(key: basket)` last in a `Stack`, above your page.

    final basket = GlobalKey<FallingBasketState>();

    basket.currentState!.add('orange', from: pictureContext, radius: 30, child: picture);
    basket.currentState!.remove('orange', to: pictureContext); // jumps back out

`child` is any widget, so your own product photos work; round ones look best. The basket only draws. Keep the real cart, with prices and amounts, in your own state. It stops working when everything lies still, so it doesn't use battery.

## Slide to pay: use it for real

Copy one file, [`slide_to_pay.dart`](lib/reels/pay/slide_to_pay.dart). No packages needed.

    SlideToPay(
      label: 'Slide to pay ₹480',
      onPay: () => bank.pay(480), // return true when the money went through
      receipt: MyReceipt(),
    )

This is only the button. Connect `onPay` to your payment gateway, and let your server confirm the payment before you return true. If `onPay` throws, the coin comes back. Before trying again, check that the first payment did not go through after all. The words and colours are in the file.

## Password lock: use it for real

Copy one file, [`password_lock.dart`](lib/reels/lock/password_lock.dart). No packages needed.

    PasswordLock(controller: password) // follows your own text field

Call `breakOpen()` on its state when someone submits a weak password, and `isStrong(password)` to check one. The rules are at the top of the file; each one bolts on a plate. Check the password on your server too, and compare it with a list of leaked passwords: `Password@1` meets all four rules and is still a bad password.

## Smile rating: use it for real

Copy one file, [`smile_rating.dart`](lib/reels/smile/smile_rating.dart). No packages needed.

    SmileRating(value: stars, onChanged: (v) => setState(() => stars = v))

You get a whole number from 1 to 5. Screen readers see a slider. Set `happy: true` after sending and the face jumps for joy.

## Shoot the sun: use it for real

Copy one file, [`arrow_switch.dart`](lib/reels/arrow/arrow_switch.dart). No packages needed. Wrap your page in it:

    ArrowSwitch(
      dark: dark,
      onChanged: (v) => setState(() => dark = v), // or change your app's theme here
      child: MyPage(),
    )

Hold the switch, pull away from it and let go. A short pull does nothing, and a plain tap shoots by itself. Your page keeps its state: scroll position and typed text stay. `bottom` moves the switch up or down.

## Eclipse switch: use it for real

Copy one file, [`eclipse_switch.dart`](lib/reels/eclipse/eclipse_switch.dart). No packages needed. Give it a builder for your page:

    EclipseSwitch(
      dark: dark,
      onChanged: (v) => setState(() => dark = v),
      builder: (context, dark) => MyPage(dark: dark),
    )

- Use the `dark` that the builder gives you. While the moon moves, the switch shows both looks at once.
- `onChanged` is called once, when the change is final. If the moon is let go too early, it rolls back and nothing is called.
- A plain tap works too, and screen readers see it as a "Dark mode" switch.
- The sun sits 124 from the bottom of the page. Change that with `bottom:`, and keep that part of your page empty.

## Licence

[MIT](../LICENSE), copyright Shailesh Kharat and Maveric InfoTech. Use it in your own apps, paid work included. Keep the copyright notice with the code.

The fonts, Figtree and Bricolage Grotesque, have their own licence: SIL Open Font License.

Want something like this in your app? DM **PROJECT** to [@dexter.in.the.terminal](https://instagram.com/dexter.in.the.terminal) or [@mavericinfotech](https://instagram.com/mavericinfotech).
