# Tuna design

How Tuna guides a player to the right pitch. The owner chose this direction in December 2026, after
trying an interactive prototype. "Still to settle" at the end lists what isn't decided.

## The idea

A round pool of water with real depth, seen at an angle. When the string is in tune, the water is
flat, calm and blue. When it's off, the centre turns into a vortex:

- **Too low:** the water sinks into a whirlpool.
- **Too high:** the water rises into a twisting peak.

Tightening the string lifts the water and loosening it lowers it, so the player brings the water
level with the rim.

The colours are midnight and coral. Low darkens from the pool's blue to midnight, almost black at the
bottom. High warms from coral to pale peach at the tip. Nothing should look violet or purple,
including where the colours meet the blue. The values come from the prototype:

| | Edge | Centre |
| --- | --- | --- |
| Low, midnight | `#00407E` | `#000D1C` |
| High, coral | `#FF6236` | `#FFC49A` |

Under the pool are the string's name and one plain instruction, such as "Tighten a little". There is
no needle, no left and right scale, and no number of cents. When the phone is on its side, the words
are beside the pool instead.

The screen is always dark, so the water stands out. While the microphone isn't allowed or is busy, a
message about it takes the place of the words.

## What the player sees

| Situation | Water | Words |
| --- | --- | --- |
| Nothing heard yet | Flat, still and grey | "Pluck a string" |
| Too low | Whirlpool | String name, "Tighten a little", "Tighten" or "Tighten a lot" |
| Too high | Twisting peak | String name, "Loosen a little", "Loosen" or "Loosen a lot" |
| Almost there | Very slight vortex | String name, "Almost there" |
| In tune | Flat and blue; one ripple runs outward and the rim lights up | String name, "In tune" |
| Unsure which string | Choppy, neither sinking nor rising | "Which string is this?" and a button for each of the two likely strings |
| String has faded | The last shape, dimmed and still | The last words stay |
| Noisy room | Choppy and grey | "It's noisy here. Pluck closer to the phone." |

Grey water matters: a silent room must never look like a string that's in tune.

### The words

The instruction is steady, not nagging. It changes only once the pitch is clearly past a boundary,
so it never flickers between two phrases. "Clearly past" is 1 cent beyond the 4 cent boundary, 3
beyond 20 and 10 beyond 100, in either direction. The first reading of a string has no words to keep,
so it goes by the boundaries alone.

The two E strings need different names, such as "Low E" and "High E".

### In tune

Within 3 cents, held for half a second, so passing through the note doesn't count. Once there, it
stays in tune until the pitch is more than 6 cents off.

Going past 3 cents or falling silent starts the half second again. A new string starts afresh. The
same string plucked again carries on, so one that was in tune still is unless it's now more than 6
cents off.

### A string far off pitch

The vortex gets deeper and faster with distance, but it never stops responding: even far away, a
small turn of the peg visibly changes it. Near the note, small differences show most. Even right on
the note there's a very slight vortex until the string counts as in tune, so flat, blue water always
means in tune.

The starting boundaries for the words are 4, 20 and 100 cents.

### An unsure string

A pitch about halfway between two strings could be the lower one too high or the higher one too low.
Tuna asks instead of guessing, because the wrong guess tells the player to tighten a string that
should be loosened, and that can break it. Asking for another pluck wouldn't help: the pitch would be
the same.

Tapping a name starts the guidance for that string. This is the only time tuning needs a tap.

Once Tuna knows the string, by hearing it clearly or by being told, it keeps to that string while the
pitch moves gradually. It must not change its mind halfway through a turn of the peg. A pluck that
clearly belongs to another string moves to that one.

### A quiet or noisy room

When a string fades, the last reading stays, dimmed, so the player can look up after turning the peg.
The next pluck brings it back to life. A sound that isn't close to any string is treated the same way:
the last words stay, dimmed. "Which string is this?" and its buttons aren't dimmed, because the player
can still answer.

## Tilt

A slider beside the pool changes the viewing angle to suit where the phone is: on a table, on a knee
or propped up. It starts at 42° above the water's surface and runs from 25° to 70°. It stops short of
straight down, where a dip and a peak look alike. Tuna remembers the angle.

## Accessibility

- **The water is never the only signal.** The words always say the same thing, and shape as well as
  colour separates low from high.
- **VoiceOver:** the pool is decorative. Tuna announces the string and the instruction together, such
  as "A string, low. Tighten a little." It speaks when the words change, not with every reading. The
  tilt slider is adjustable and labelled "Viewing angle".
- **Dynamic Type:** all text scales. At large sizes the pool shrinks to make room, and the words are
  never cut off. If there still isn't room, the screen scrolls.
- **Reduce Motion:** nothing spins or ripples. The shape and colours still show direction and
  distance, easing from one to the next, and in tune is the lit rim.

## Not built yet

- Nothing tells noise from silence. Until something does, a noisy room looks like "Nothing heard yet".
- VoiceOver doesn't announce changes yet. It speaks through the phone while the microphone is listening. Check on a real iPhone that
  Tuna doesn't take its voice for a string.

## Later

Some of these choices could become settings in a future release, such as how close counts as in tune
or how much the words say. The first release ships with the choices above.

## Still to settle

- The exact numbers, including how far counts as clearly past a boundary, after trying them on a real
  guitar.
