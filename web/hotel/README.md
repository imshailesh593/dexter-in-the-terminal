# Pick a room by its window

Hotel booking without the list. Every dark window is a free room: tap one and its light comes on, book it, then open the door.

## Run it

The page needs a small web server, because browsers don't load modules from a double-clicked file.

```
cd web/hotel
npx serve
```

Then open the address it prints. There is nothing to build. three.js 0.170 loads from a CDN, so you need to be online.

## Make it yours

| To change | Where |
| --- | --- |
| Which rooms are taken | `BOOKED` in `scene.js` (1 = taken, ground row first) |
| Room numbers and prices | `number` and `price` at the top of `app.js` |
| Rooms in a row, floors | `COLS` and `FLOORS` in `scene.js`. `BOOKED` must have the same shape |
| The name on the roof | `RIVERSIDE` in `scene.js` |
| Booking and the door | The two marked lines in `app.js`: call your booking API and your door lock's own SDK there |

## How it works

The rooms aren't models. Each window is flat, and a shader works out which wall, bed or lamp you would see through it from where the camera stands. That is why forty rooms stay light to draw.

Guests can also pick from a list of free rooms, which works with a keyboard and a screen reader. With "reduce motion" on, the camera jumps instead of flying.

This is a front end only: nothing is really booked or unlocked. The fonts have their own licence, the SIL Open Font License.
