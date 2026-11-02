# Unturtle: INDUX 5.0 online-round submission

**Deadline: Thursday 15 Oct 2026, 3:30 PM IST** (Devpost locks then, even though the brochure says 16 Oct).
**Theme:** 10 · Environment, Health & Safety (its scope lists "worker ergonomics"). Submit as your own problem statement.

## What's in here

| Required item | File | Notes |
|---|---|---|
| Abstract | `1_Abstract/Unturtle_Abstract.pdf` | One A4 page. `Unturtle_Abstract.txt` is the same text, ready to paste into Devpost. |
| Presentation (PPT) | `2_Pitch_Deck/Unturtle_Pitch_Deck.pptx` | 14 slides with speaker notes. Covers approach, tech stack, feasibility and novelty. `Unturtle_Pitch_Deck.pdf` is the safe upload. |
| 3-minute video pitch | `3_Video_Pitch/Unturtle_Video_Pitch.mp4` | Team intro and solution walkthrough, AI narration, burned-in captions during the demo. Script in `Unturtle_Video_Script.txt`. |
| Supporting | `4_Prototype/` | The working browser prototype shown in the video. See its README to run it. |
| Supporting | `SOURCES.md` | Every statistic and competitor claim, with links, plus claims we deliberately avoid. |

## Before you submit

1. **Team details are filled in:** Team Unturtled, with Pranav Bhaven Savla (Team Lead), Nivedita Pallai and Akepati Gunavathi. They appear on deck slides 1 and 14, in the abstract footer, and on the video's team card and end card. On Devpost and the Google Form, enter the same three names and list Pranav as Team Lead. The Team Lead handles all official communication with the organisers, so Pranav should be the one who registers and submits.
2. **Fonts.** The deck uses Bricolage Grotesque (free, Google Fonts). Install the four files in `2_Pitch_Deck/fonts/` before opening the PPTX in PowerPoint. Google Slides has the font built in. If a form only takes one file, upload the PDF.
3. **Upload to both channels**, as the source of truth suggests: Devpost (abstract text, deck, video) and the university's "Submit PPT / Pitch Deck" Google Form.
4. **Re-check competitors** if time allows. The comparison on slide 11 was checked against official pages on 14 Oct 2026.

## Why "Unturtle"

"Turtle neck" is a common name for head-forward hunching. The original name, SlouchLock, promised a lock the spec now rules out ("Never use an unavoidable system lock"), and "slouch" scolds the user. Unturtle names the fix, not the fault, and gives the deck a mascot.

## Honesty notes (for the interview round)

- The demo runs the real prototype with live MediaPipe pose detection. The webcam feed is a Pexels stock clip; the video labels this on screen, along with the 30× demo clock.
- The 69% figure counts any work-related musculoskeletal disorder, not neck or back pain alone. Neck was the most affected region.
- On-device processing and personal calibration already exist in other apps. What we claim as new is reminders that adapt to how you respond, plus a break you confirm, with no lock.
- The ~15 ms per frame was measured on an Apple M4 in Chrome. Windows is untested.
