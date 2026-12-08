> **Learning reference, not canon.** Written by Claude without Stav's input (2026-12-08). Do not use as story content. See [NOT_CANON.md](/docs/archive/story/NOT_CANON.md).

# The language: *Marri* (the tongue of Mar)

**Status:** proposed, 2026-12-08. Built to be **learnable from context** (Chants of Sennaar style) and readable at PS1 resolution. The gameplay thread owns how words are logged; see [../gdd/06_journal.md](../gdd/06_journal.md#language-learning).

## Design goals

1. **Few, regular parts.** A player who learns 3 prefixes/suffixes can decode dozens of compounds. Each "aha" multiplies.
2. **Shouted words matter first.** The first words a player needs are the ones soldiers shout. Learning them turns deaths into non-events.
3. **Not a real language.** No borrowings that sound like one specific real language. Sounds are deliberately plain.

## Sounds

- Consonants: **k t p m n s h r l d g**
- Vowels: **a e i o u**
- Syllables: consonant + vowel, optionally ending in **n m k l**. No clusters. (*tok*, *nema*, *duun*, *hasko*.)
- Stress on the first syllable. Shouted words are short.

## Grammar the player can discover

| Piece | Meaning | Example |
|---|---|---|
| **u-** | not, without | *sen* water ➜ *u-sen* "without water" = **the Dry** |
| **-sa** | honorific, for the Leader and the State only | *Oma-sa* "the Father" (the Gardener). Leaving it off is a crime. |
| **-ka!** | command | *nema* bow ➜ *Nema-ka!* "Bow!" |
| doubling | plural / many | *guro* foreigner ➜ *guro-guro* "foreigners" |
| compounding | noun + noun | *nam* eat + *pesh* paper ➜ *nam-pesh* "ration card" |
| word order | subject, object, verb | *Guro pesh tena-ka!* "Foreigner, papers, show!" |
| **o / u** | yes / no | The simplest pair in the game. Answering *u* to a soldier is a lesson. |

## Script

A syllabic script. Each glyph is one **consonant shape** plus one **vowel mark**:

- 11 consonant shapes built from 2 to 4 strokes (blocky, readable at 8 to 12 px).
- 5 vowel marks: a dot, a bar, a hook, a ring, nothing.
- So 55 basic glyphs, plus a final-consonant tick.
- The honorific *-sa* has a **special glyph**, a small sun, that is always drawn larger. It is the first glyph every player recognises, because it is on every poster.

Style thread: please design the shapes in `art/style/` (consonant shapes as a 5×5 pixel grid works well). Story thread holds the mapping.

## Starter lexicon (about 40 words)

Grouped by when a player tends to need them. **Gameplay** says why it matters.

### Shouted at you (learn first)

| Word | Meaning | Gameplay |
|---|---|---|
| *Tok-ka!* | Stop! | Keep moving and you're shot. |
| *Nema-ka!* | Bow! | Anthem, statues, officials. |
| *Pesh tena-ka!* | Show papers! | Checkpoints. |
| *Guro* | foreigner | Said whenever you're noticed. Hearing it a lot = suspicion rising. |
| *ulam* | forbidden (*u-* + *lam* allowed) | On doors, signs, the camera. |
| *lam* | allowed | Rare. Worth noticing. |
| *o / u* | yes / no | Every interrogation. |

### The State and its garden

| Word | Meaning | Gameplay |
|---|---|---|
| *Oma-sa* | the Father (the Gardener) | On every poster. |
| *Dasun-sa* | the Sower (the founder) | Older statues. |
| *Oma-sen* | the Dew ("Father's water") | Ration taps, offered cups. |
| *sen* | water | Clean water is rare and valuable. |
| *kel* | shadow | "*Oma-sa kel ulam*": the statue-shadow rule, written on plaza stones. |
| *tova* | comrade, friend | A greeting. *u-tova* = enemy. |
| *pira* | count | Roll calls, the camp. (Also the commandant's name.) |
| *tenda* | tend (watch, police) | Tender = police. |
| *loro* | weed (arrest) | *Loro-ka!* means you are being arrested. |
| *rasso* | re-soil (camp) | Your sentence. |

### Daily life

| Word | Meaning | Gameplay |
|---|---|---|
| *nam* | eat | Food stalls, ration halls. |
| *nam-pesh* | ration card | Barter's most valuable item. |
| *pesh* | paper, document | Papers, passes. |
| *ten / u-ten* | open / closed | Doors, shops, the border. |
| *hira* | morning | Timetables. |
| *nok* | night, curfew | Loudspeaker countdown. |
| *suda* | sleep | *U-suda* = the Unsleeping. |
| *kaso* | gift (bribe) | Bribes are always "gifts". |
| *tabak* | cigarettes | The real currency. |
| *gol* | go | Directions. |
| *maro* | river | Signs to the port. |
| *hasko* | airplane | Signs to the airport. |
| *mar* | home, the country | In the country's name. |
| *duun* | garden (the visions) | Whispered. Not an official word. |
| *ira* | eye | Cult graffiti: an open eye. |
| *tem* | die | Graffiti, threats, the camp. |
| *Hesh* | the black orchid; also the mountain | The source of the Dew. A late word. |

### Phrases worth a run each

| Phrase | Meaning | Unlocks |
|---|---|---|
| *Oma-sa u-suda.* | The Father does not sleep. | Cult password; a shrine door. |
| *U-sen tova.* | Dry friend. | Resistance recognition (but say it to the wrong person…). |
| *Guro hasko gol.* | Foreigner, airplane, go. | Asking the way to the airport. Works, and gets you reported. |
| *Kaso, tova.* | A gift, comrade. | The universal bribe opener. |

## Rendering in game

- Before a word is learned: glyphs only.
- When the player has a guess: glyphs with the guess in brackets, e.g. *[forbidden?]*.
- When confirmed: the translation renders, glyphs fading behind it. The world visibly becomes readable.
- Speech: barks in Marri with subtitles in glyphs (style thread to decide voice; see [../gdd/13_open_questions.md](../gdd/13_open_questions.md)).
