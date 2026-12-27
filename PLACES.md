# Places: the exact spec

Pictures are in `designs/` (390 x 844, saved at 2x). `designs/source/` has the exact sizes and positions. `art/` has the new drawings. Names, finds, dates and streaks in the pictures are made up. Never ship them.

## Colors

| Place | Background | Ink | Panel / its text | Card back / dots | Main button / its text | Tab bar / its text | Headings |
|---|---|---|---|---|---|---|---|
| Garden | `#BFE9FF` sky, `#8FD86F` grass, `#8A4F2A` soil | `#16401F` | `#2C7A3A` / white | `#FF9D3C` / `#FF8412` | `#FFC93F` / `#3D2B00` | white / `#16401F` | Baloo 2 |
| Backyard | `#FF8A5C`, `#6CC46A` hill | `#3D1503` | white / `#3D1503` | `#4AA3F0` / `#2F8FE0` | `#3D1503` / white | white / `#3D1503` | Baloo 2 |
| Records | `#6A4BE0` | white | `#2A1A70` / white | `#FF5B8D` / `#FF3B76` | `#FFC93F` / `#3D2B00` | `#17122E` / white | Lilita One |
| Old room | stripes `#FFB3C8` and `#FFA5BE`, 26 pt each | `#4D0B26` | white / `#4D0B26` | `#7A5CF0` / `#6544E6` | `#D81E5B` / white | white / `#4D0B26` | Baloo 2 |
| Campsite | `#24346E` sky, `#1C5A4C` and `#174A3F` trees | white | `#FF7D45` / `#2B0F02` | `#45AD50` / `#2F9A3D` | `#1A2550` / white | `#101942` / white | Lilita One |
| Diner | `#FFD6C9`, `#D8321F` counter | `#5A0F0A` | `#1C7674` / white | `#D8321F` / `#B92413` | white / `#0F4C4A` | `#5A0F0A` / white | Lilita One |

The selected tab is `#FFC93F` with dark text everywhere. Deck colors never change. "Or pick a deck" is white on the diner counter.

## Words

`{Name}` is whatever the person calls them.

| Place | Card line on Home | Heading over the finds | Side strip | Save button | When it lands |
|---|---|---|---|---|---|
| Garden | {Name}'s got stories | {Name}'s garden | {Name}'s garden | Plant it in the garden | It's in the garden! |
| Backyard | {Name} knows everything | On {Name}'s line | {Name}'s backyard | Hang it on the line | It's on the line! |
| Records | Play {Name}'s B-side | {Name}'s records | {Name}'s records | Put it on the shelf | It's on the shelf! |
| Old room | {Name} before {Name} | {Name}'s old room | {Name}'s old room | Tape it on the wall | It's on the wall! |
| Campsite | {Name}'s campfire story | By {Name}'s fire | {Name}'s campsite | Hang it by the fire | It's by the fire! |
| Diner | Order up, {Name} | {Name}'s orders | {Name}'s diner | Put it on the rail | Order's up! |

"{Name} before {Name}" only works for family titles like Mom or Nana. For a real name, use "{Name}, way back".

## What a find looks like, and how it lands

Every landing stays under 1.2 seconds in total, with the same confetti, sound and haptics the fridge already uses. With Reduce Motion on, it just fades in.

| Place | A find is | It lands by |
|---|---|---|
| Garden | A flower with a white sign. Rotate sunflower, tulip, daisy | Growing up out of the soil, then a small sway |
| Backyard | A T-shirt with the find's icon on it, and a white label. Rotate cream, pink, blue | Getting pegged on, then swinging once |
| Records | An album cover with the record peeking out | Sliding onto the shelf, record popping out last |
| Old room | A taped-up poster | Dropping on, then the tape sticks |
| Campsite | A lantern with the icon inside, and a white label. Rotate red, green, blue | Hooking onto the string, then lighting up |
| Diner | An order ticket, numbered by order | Sliding along the rail, then a small wiggle |

- Home shows the newest 3. The rest are in Collection.
- With 0, 1 or 2 finds, the next empty spot is a dashed outline that says "Next one goes here". The records shelf always has room for it.
- Long finds wrap to 3 lines, then cut off with "...". Tapping any find opens it in full.
- A find keeps its own icon when the place changes.
