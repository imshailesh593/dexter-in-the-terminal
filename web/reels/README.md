# Reel pages

Each page below is one reel, running live in the browser. Most are real 3D with [three.js](https://threejs.org). There is nothing to install and nothing to build.

| Comment word | Page | What it shows |
| --- | --- | --- |
| HOME | [Blueprint to home](house.html) | For builders and architects. |
| CITY | [City of sales](city.html) | All your shops, one look. |
| SUN | [Drag the sun](sun.html) | A time picker people enjoy. |
| DESK | [Hotel front desk](desk.html) | Every room in one look. |
| BAR | [Liquid glass bar](bar.html) | A tab bar that flows. |
| PAINT | [Paint the wall](paint.html) | See the colour before you buy it. |
| REPORT | [Report in plain words](report.html) | What the number means for you. |
| RING | [Ring in the light](ring.html) | Jewellery, turned by hand. |
| ROLE | [Same screen, two people](roles.html) | Staff sell. The owner sees profit. |
| DRIFT | [Snow to sea](sea.html) | A travel site in one scroll. |
| STREET | [Streets light up](streets.html) | Delivery tracking you can feel. |
| ORDER | [Track my order](order.html) | Where it is. What’s in it. |
| TYPE | [Type it, done](type.html) | An admin panel you talk to. |
| WARM | [Warm the room](warm.html) | A light dial for smart homes. |
| WATCH | [Watch, taken apart](watch.html) | A product page you scroll through. |
| SALARY | [Where the salary went](salary.html) | Spending you can see. |
| SEAT | [Your seat, your view](cinema.html) | See the screen before you pay. |

## Run it

Browsers block modules opened straight from disk, so start a small server in this folder:

```sh
python3 -m http.server 8000
```

Open <http://localhost:8000> and pick a page. It plays by itself. Scroll or drag to move through it by hand.

## Use it in your own project

- **The page:** everything special to one reel is in its own `.html` file. Names, prices and colours are near the top.
- **`kit.js`:** the frame around the page, the timing, and a small 3D studio (lights, reflections, glow).
- **`looks.js`:** the title and the background colours of each reel.
- **Your own buttons:** the pages follow a timeline: `run(length, t => { … })` draws the page at time `t`. To make it react to people, change `t` from your own scroll, drag or tap events.
- **These are design demos.** Bookings, refunds and payments do nothing here. Connect them to your own server.
- **`roles.html`:** the frost is only the look. Check the role on the server and never send private numbers to the wrong person.

The brands, people and prices are made up. The code is [MIT](../../LICENSE). The fonts, Bricolage Grotesque and Figtree, are under the SIL Open Font License.
