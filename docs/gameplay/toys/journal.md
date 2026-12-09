# Toys · Journal

Toys are built only from Stav's ideas (GDD rule 1). Code: `game/toys/journal/<variant>/`. Nothing here is used by the real game. Earlier Claude-made journal toys are archived as learning reference, not canon: `game/toys/_archive/journal/` (note: `game/toys/_archive/NOT_CANON_journal.md`).

## Stav's journal ideas

Answers from Stav, 2026-12-08, via the project chat (relayed by the coordinator):

1. It's a **physical notebook**. Opening it in 3D spaces should be **slightly dangerous if someone happens to be watching**.
2. **Who writes it:** a mix of **entries that appear automatically**, **notes the player writes**, and **pinned photos** (photos are viewed in the journal).
3. **Voice:** the reporter's **dry humor**.
4. It can be **confiscated in searches**, and it's **evidence against you**. If it's confiscated, the game **goes into overdrive**: you either **go back and get it**, or it's **sold to the regime and starts the manhunt**. Losing the journal is **extremely dangerous**. You **lose access for this run until you get it back**; if you can't get it back, it's a **99% chance to lose**. **Winning despite not having the journal** triggers one of the endings: **you escape, but the truth never comes out.**
5. It **points to things not yet found**: open leads (unanswered questions, "more to find" marks).
6. **What you saw and what you can prove are clearly marked** (photos and documents count as proof).
7. **Toys to build:** both page layouts, and the risky moment of opening it in 3D.
8. **Test text:** sample entries built only from things he has already decided, with nothing invented.

Also decided: only knowledge carries over between runs. Decision screens are journal pages with an authored photo attached. The language is gibberish that clears through knowledge across runs. Graphics: PS1 jank in the style of The Heilwald Loophole.

"Both page layouts" was read as the two layouts named in the earlier question: **notebook pages** and a **board with string**.

## Toys

| # | Toy | Built from | What it tries |
|---|---|---|---|
| 1 | `notebook_pages` | Ideas 1, 2, 5, 6, 8 | The journal as notebook pages, one tab per kind of knowledge from GDD 06 (rules, words, people, places, routes, rumors), plus "Open leads" and "My notes". "The journal learns something" writes the next sample entry in by itself. Each entry has an I SAW THIS or PROOF mark, open leads in red ("more to find"), a pinned placeholder photo where there is one, and a line for your own note. "Fake death" starts a new run and everything stays. |
| 2 | `string_board` | Ideas 1, 2, 5, 6, 8 | The same journal and entries as a board: entry cards in columns, open leads as "?" cards on a string, pinned placeholder photo, your own note cards ("Pin a note"). Drag cards, pan, zoom. Positions and notes are saved. |
| 3 | `open_in_3d` | Ideas 1, 4 | First person in a gray-box room with the camera toys' placeholder soldier on a beat. Tab opens the notebook (it covers half the view). If the soldier sees you reading long enough, you're searched and it's confiscated: Tab no longer works, it sits at the guard post, and a timer counts down until it's sold to the regime (manhunt screen). E takes it back; being seen while taking it gets you searched again. Keys 1-3: how long he must watch before searching. T: whether you can walk while reading. |

**Sample entries** (`game/toys/journal/_shared/entries.json`) only restate things Stav has decided; each lists its source. They're in plain wording, not the reporter's dry-humor voice, which is Stav's to give. Leads like "Who are they?" are just the open question each decided fact leaves.

**Placeholders, not design (round 1):** how long the soldier must watch (0.4 / 1.5 / 3 s), the 90 s until it's sold, the guard post as where it ends up, being searched again if seen taking it back, whether you can walk while reading, the notebook's look and colors, and the photo.

### How to run

Open `game/` in Godot 4.7, open `res://toys/toy_menu.tscn`, press **F6**, then pick a toy under `journal`. Esc returns to the menu. Or from PowerShell:

```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path "$env:USERPROFILE\iCloudDrive\Personal\Projects\Game - Foreign Relations\game" res://toys/toy_menu.tscn
```

## Questions for Stav after playing

- Pages or board, or something else?
- What does the player write: free text like here, or something else?
- Where does a confiscated notebook go, how long until it's sold, and what happens if you're seen taking it back?
- Can you walk while reading?
- Sample entries in the reporter's voice: will you write a few?

## Feedback log

| Date | Toy | Stav's notes |
|---|---|---|
| 2026-12-08 | all | "I really like the string board system, improve upon it like in Shadows of Doubt. About opening it in public, lets drop that, but we will add the option for it to get lost in a text scene." |

## Verdict

Stav, 2026-12-08: **the string board** is the journal, to be improved **like Shadows of Doubt**. **Opening it in public is dropped**; instead the notebook **can get lost in a text scene**. `notebook_pages` and `open_in_3d` moved to `game/toys/_archive/journal_not_chosen/`. How exactly to improve the board: asking Stav.

## Stav's string board answers (2026-12-08)

From the project chat (relayed by the coordinator):

1. **What to take from Shadows of Doubt:** to brainstorm with Stav in this thread.
2. **Anything he doesn't want from it:** nothing named.
3. **What gets pinned:** a mix. The **game auto-pins key facts**, the **player pins extras**.
4. **Strings:** the **player draws them** and the **game checks them**. A **correct connection unlocks a new lead or fact**. A **wrong connection does nothing**: the string just stays, **no feedback**.
5. **When:** **anytime**; the **game pauses while the board is open**.
6. **How photos, documents and leads look on the board:** to brainstorm with Stav in this thread.
7. **Losing the notebook in a text scene** works **the same as confiscation**: the board is **locked until you recover it**, or it's **sold to the regime and the manhunt starts**.

## String board, round 2 (built from the answers above)

`game/toys/journal/string_board` now does:

- **Pinning (answer 3):** facts marked key pin themselves when the journal learns them. Other facts wait in a "Not pinned yet" list for the player to pin. Player note cards are still there.
- **Strings (answer 4):** right-drag from card to card. The game checks the pair against `connections` in `entries.json`. A correct pair unlocks a new fact, which pins itself. A wrong pair does nothing, and the string stays, with no feedback. "Undo my last string" removes one.
- **Pause (answer 5):** Tab switches between the board and a stand-in "run" with a clock. The clock stops while the board is open.
- **Lost in a text scene (answer 7):** a stand-in button loses the notebook. The board is locked, and a timer runs in run time. Recover it, or it's sold to the regime and the manhunt starts.

The three correct connections only join facts Stav has already linked himself: the car-flipping cult with the drug cult (story 10), the crash with guest clothing (guest-clothing rule), smugglers with film (camera 4, core loop 10).

**Placeholders, not design:** which facts count as key (here: everything except the photo and the document), right-drag as the way to draw, the 90 s until a lost notebook is sold, the stand-in run screen, the board's look. Still brainstorming with Stav: what to take from Shadows of Doubt (answer 1), how photos, documents and leads look on the board (answer 6).

## Stav's answers on Shadows of Doubt and looks (2026-12-08)

In his words, in this thread:

1. "no menu on each pin"
2. "just red string"
3. "sticky notes"
4. "no clutter, unnecessary"
5. "photos should look like a polaroid with a place to write a line underneath"
6. "documents should open as letters, they should never be too long as to bore the player"
7. "open leads should look like red boxes with questions to answer"

## String board, round 3 (built from the answers above)

- No pin menus. Strings are plain red string. The per-card note lines are gone (less clutter); notes are **sticky notes** ("Add a sticky note").
- **Photos** are polaroids with a line to write underneath.
- **Documents** are letter cards; "Open" shows the letter, "Fold it back" closes it. The letter text is a placeholder for Stav to write.
- **Open leads** are red boxes with the question. When a fact the player unlocks answers it, the box shows ANSWERED (in the sample: connecting the two cult cards answers "Who are they?"). Showing answered leads this way is a placeholder reading of "questions to answer".
