# Break psychology: research for the Unturtle movement-break redesign

Researched 2 Nov 2026. Method: primary sources where reachable (journal abstracts/PubMed, official health and ergonomics bodies, Apple docs). Where a page could not be fetched directly (Mayo returned 403; AOA fetch failed; full texts of McLean, Henning, Barredo & Mahon, Monsey not reached) this is stated. Anything not confirmed from a source is marked `UNVERIFIED`. Engineering judgments about the camera (section 4) are mine, not sourced, and are labelled INFERENCE.

Bottom line first: the literature is thin on the exact question "what makes people actually do a stretch when software asks". The best trials measured symptoms or productivity, not compliance. Most of the popular compliance levers (streaks, tiny habits, music for adherence, voice coaching) have little or no direct evidence in desk-break settings.

---

## 1. Compliance

### What the break-software studies actually measured

| Study | Population / design | Finding relevant to us | Compliance data? |
|---|---|---|---|
| Henning RA et al., Ergonomics 1997;40(1):78-91 | Computer operators at two field sites (73 and 19 per a trial-registry summary); software prompted 30 s or 3 min breaks every 15 min on top of usual breaks | Productivity and well-being outcomes by site | None found in what I could read. UNVERIFIED |
| McLean L et al., Applied Ergonomics 2001;32:225-237 | Lab keying study; self-chosen microbreaks vs scheduled breaks at 20 and 40 min | Microbreaks reduced perceived discomfort in the muscle areas studied, 20-min schedule best, productivity not harmed. Authors say link between muscle-signal cycling and disorders is unresolved | None found |
| van den Heuvel SG et al., Scand J Work Environ Health 2003;29(2):106-116, PMID 12718496 | Cluster RCT, 268 computer workers with neck/upper-limb complaints, 22 offices, 8 weeks; control vs break-prompt vs break-prompt plus exercises | More intervention-group subjects reported recovery (55% vs 34%), fewer reported worsening (4% vs 20%); no significant difference in change in severity/frequency scores; no effect on sick leave; higher productivity. Adding exercises gave no extra benefit | Abstract reports none |
| Monsey M et al., Work 2003;21(2):107-111 | 26 participants, reminder software vs none, logged stretch breaks | Difference in stretch breaks not significant (p = 0.09); authors suspect type II error. The only study I found titled around compliance, and it is small and inconclusive | Yes, but inconclusive |
| NIOSH follow-up field study of supplementary breaks and stretching, data entry operators (stacks.cdc.gov/view/cdc/186286) | Field study | Workers reported stretching during only 25% of conventional breaks and 39% of supplementary breaks (as relayed by a search extract of the abstract; verify) | Yes, low |
| Hedge A, Cornell, 1999 conference slides and news release | 21 workers, one Wall Street office, 10 weeks, software with posture/microbreak/stretch alerts | Alert group 13% more accurate; about 1% productivity change. Small, single site | No compliance figures found |
| Barredo RDV, Mahon K. J Phys Ther Sci 2007;19(2):151-163 | Evidence review, 15 articles | Exercise breaks and rest breaks each graded C; evidence suggests no additional benefit of exercise over rest breaks alone | Not the focus |
| Workrave / Stretchly | Open-source break timers | No peer-reviewed or telemetry compliance study found. Only product docs: postpone and skip buttons exist; Stretchly has a "strict mode" that removes skip | None. Treat any claim as UNVERIFIED |

Key takeaway: no study I could find shows a prompt design that raises stretch-break compliance with strong evidence. Real-world adherence in the one hard number I found (NIOSH) was low (25-39%).

### Lever by lever

| Lever | Effect found | Population | Strength |
|---|---|---|---|
| Guided/demonstrated (video) vs text instructions | Several small RCTs in rehab report better adherence with video-guided exercise vs handbook. A Thai RCT in stroke patients with dysphagia (n=44; 23 video vs 21 handbook) found significantly better adherence with video (Springer, Dysphagia, doi 10.1007/s00455-025-10907-2). Other widely quoted figures (75.6% vs 55.2% in stroke; 73% vs 48% in low back pain) come from vendor pages and I could not trace the original papers | Patients in rehab, not office workers | Weak to moderate, not transferable directly. Plausible for us, but no desk-worker trial. UNVERIFIED for office breaks |
| Follow-along timing (visible countdown per move) | No study isolating this. It is a design inference from guided-video findings above and from the fact that holds are short (see section 3) | n/a | No direct evidence. UNVERIFIED |
| Voice/audio guidance | No desk-break study found. Music literature in section 2 concerns music, not voice coaching | n/a | UNVERIFIED |
| Autonomy and choice | Ng et al. 2012 meta-analysis (184 datasets, health care and promotion): autonomy support and need satisfaction relate positively to health outcomes and autonomous motivation (Perspectives on Psychological Science 7(4):325-340, doi 10.1177/1745691612447309). Not tested on stretch breaks | Mostly patients and health-promotion participants | Moderate for the general principle (correlational and mixed designs), nothing specific to desk breaks |
| Passive vs active prompts | A 2023 pilot (n=46, 26 weeks) reported employees were five times more likely to fully adhere with a passive prompt than an active one. I saw only a search summary, not the paper. UNVERIFIED details | Professional workplace | Pilot, weak. Interesting for "ask, do not force" |
| Foot-in-the-door (small first ask) | Social-psychology compliance technique. Burger 1999 (Pers Soc Psychol Rev, narrative review) says effects depend on moderators and can fail or backfire; earlier meta-analyses exist (Beaman 1983; Dillard 1984). Never tested on break software | Mostly door-to-door and requests between people | Mixed; not tested in this context |
| "Tiny habits" (Fogg) | I found no peer-reviewed trial of the Tiny Habits method. Related solid evidence is Lally et al. 2010 (Eur J Soc Psychol, doi 10.1002/ejsp.674): 96 people, daily cue-linked behaviour; average 66 days to plateau, range 18 to 254; exercise habits took longer; one missed day did not matter much. | Volunteers forming daily habits | Method itself: folklore / UNVERIFIED. Habit timing: real but variable, and 66 days is an average, not a rule |
| Implementation intentions ("when X, I will Y") | Gollwitzer & Sheeran 2006 meta-analysis (Adv Exp Soc Psych 38:69-119): 94 tests, d = 0.65 on goal attainment, per secondary reports. A 2021 meta-analysis of mental contrasting plus implementation intentions found g = 0.336 and warns of publication bias. Never tested on break prompts | General goal-pursuit studies | Moderate in general; a 2024 update (642 tests) exists, not read. For Unturtle the "if slouching then break" trigger is already supplied by the camera, so the user-authored plan adds little |
| Feedback, reinforcement, streaks | Camera confirmation of each move is a form of immediate feedback. No study isolating streaks in break software was found | n/a | UNVERIFIED. Treat streaks as folklore until tested |
| Reminder fatigue | Ancker et al. 2017, BMC Med Inform Decis Mak 17:36 (in SOURCES.md): likelihood of acceptance dropped 30% per additional reminder per encounter, clinicians and EHR reminders. Cornell thesis (Moe 2007) notes break reminders can disrupt work (not read). Workrave/Stretchly ship postpone and skip controls | Clinicians; office workers | Good for "more prompts, less acceptance" in another domain; analogous in ours. Do not use for patients/health claims |
| Fewer, better-timed prompts | Implied by the above. No desk-break RCT comparing timing found | n/a | Inference |

Strongest honest conclusions for design:
1. Evidence that reminders increase real-world stretching is weak and mostly absent; do not assume it.
2. Break prompts have helped self-reported recovery and productivity in an RCT (van den Heuvel 2003), and exercises added nothing over plain breaks. A short break is as defensible as a stretch routine.
3. Reminder fatigue is the best-supported risk (Ancker). Unturtle's confirm-first design (ask, do not force) is consistent with it.
4. Video/demonstration help adherence in rehab RCTs; that is the best indirect support for animated guided steps.
5. Streaks, tiny habits, voice coaching: no direct evidence found.

---

## 2. Music and audio

| Finding | Source | Parameters |
|---|---|---|
| Treadmill walking at 40, 60, 75% heart-rate reserve with 80 / 120 / 140 BPM music: participants preferred medium or fast tempo at low and moderate intensity, fast at high | Karageorghis et al. 2006 (J Sports Sci / treadmill preference study, retrieved via Sheffield Hallam repository shura.shu.ac.uk/18185) | 120-140 BPM range tested |
| Cycling follow-up (28 people): slow tempo never preferred; preference for fast rose with intensity | Karageorghis et al. 2011, "Revisiting the exercise heart rate-music tempo preference relationship" | Slow music not preferred at any intensity |
| "125-140 BPM ideal across the broad spectrum of exercise intensities" when not synchronising to the beat | Karageorghis, quoted in a Deezer press piece (secondary, not peer-reviewed) | 125-140 BPM; UNVERIFIED as a study result |
| Meta-analysis of 139 studies: music improved affective valence (g = 0.48), physical performance (g = 0.31), lowered perceived exertion (g = 0.22), oxygen use (g = 0.15), no significant heart-rate effect; larger gains in exercise than sport and with fast-tempo music | Terry PC, Karageorghis CI et al., Psychological Bulletin 2020;146(2):91-117 (via USQ record) | Effects are small to moderate |
| Review: self-selected, motivational music during repetitive endurance activity linked to better mood and lower perceived exertion | Karageorghis & Priest 2012, Int Rev Sport Exerc Psychol 5(1):44-66, doi 10.1080/1750984X.2011.631026 (abstract only) | |
| Brunel Music Rating Inventory-2 rates how motivating a track is (rhythm, style, melody, cultural factors) | Karageorghis et al. 2006, J Sports Sci | Selection tool |

Important limits:
- These studies are about walking, cycling and gym exercise of longer duration, not 10-30 s seated stretches. Whether 120-140 BPM suits gentle stretching is untested. Stretching is low-intensity; the only low-intensity finding is "medium or fast preferred over slow" (that is walking at 40% HRR, not stretching). Using slower, calm music for stretching is a reasonable design choice but UNVERIFIED.
- "Music helps adherence": I found no meta-analysis pooling adherence outcomes. Small trials exist (e.g. a cardiac-rehab playlist trial reporting about 105 more weekly minutes, secondary summary only; a pre-exercise music study at Keele). A 2025 meta-analysis of personalised interactive music systems reported high heterogeneity and limited study quality. Treat "music improves adherence" as UNVERIFIED; "music improves mood during exercise" is supported.
- Voice coaching: no peer-reviewed study found on voice cues for brief exercise. UNVERIFIED.
- Self-selected music carries the strongest effect in the review abstracts; a fixed app track is a weaker analogue. Offer sound on/off (also accessibility and open-office courtesy).

---

## 3. Routine content (desk-friendly moves)

Sources: CCOHS "Office Ergonomics - Stretching - At the Workstation" (fetched), NHS "Sitting exercises" (fetched), Mayo Clinic "Office stretches" (page returned 403; details below come from a search extract of the Mayo pages, treat as secondary), OSHA Computer Workstations eTool (search extract), Cornell CUergo (search extract), AAO eye strain page (fetched). Cornell, OSHA and Mayo gave break advice rather than a complete move list in what I could read.

General rules from CCOHS: hold stretches about 10-20 s, breathe normally, no bouncing or locking joints, feel a stretch not pain, "If you feel pain or severe discomfort, stop stretching." NHS: start slowly, build repetitions, check with a GP or health professional if unsure. Break timing: CCOHS suggests 5-10 min every hour (standing and walking ideal); OSHA eTool 5 min per hour; OSHA lab fact sheet 3-5 min mini-breaks per 20-30 min of keyboarding; Cornell CUergo microbreaks under 2 min.

Postures: HD = Head drop, LI = Leaning in, SK = Sinking, SL = Side lean, EYE = eye rest.

| # | Move | Steps in plain words | Hold / reps | Safety | Suits | Source |
|---|---|---|---|---|---|---|
| 1 | Neck side tilt | Sit tall. Tilt your head so your ear moves toward the same-side shoulder. Keep the shoulder down. Return slowly, switch sides | 15-30 s per side (Mayo, via extract); CCOHS neck relaxer gives no count | Do not lift the shoulder; stop at pain | SL, HD | Mayo; CCOHS |
| 2 | Neck turn | Sit tall, shoulders level, look straight ahead. Turn your head slowly to look over one shoulder as far as is comfortable, back to centre, then the other side | 5 s per turn, 3 per side (NHS) | Slow, comfortable range only; NHS says check with a clinician if unsure | HD, LI, SL | NHS; Mayo |
| 3 | Head glide / chin tuck | Keep the chin level and slide your head straight back, like making a double chin. Do not tip the head down or up | Hold 20 counts, 5-10 times (CCOHS); that is long for a prompt, shorten and UNVERIFIED as safe at shorter counts | Gentle only; stop at pain | HD, LI | CCOHS |
| 4 | Shoulder shrug and drop | Lift both shoulders toward your ears until you feel slight tension. Hold, then let them drop. | 3-5 s, 2-3 times (CCOHS) | Relax fully on the drop | SK | CCOHS |
| 5 | Shoulder rolls | Roll shoulders backward in a circle five times, then forward | 5 each way (CCOHS) | Slow, no forcing | SK, HD | CCOHS |
| 6 | Chest opener (seated) | Sit forward of the chair back. Pull shoulders back and down with arms out to the sides, gently push the chest forward and up | 5-10 s, 5 times (NHS) | Do not arch the lower back hard | SK, HD, LI | NHS |
| 7 | Hands behind head, squeeze shoulder blades | Put hands behind your head, squeeze your shoulder blades together | No hold specified by CCOHS (use 5-10 s, UNVERIFIED) | Do not pull on the neck | SK, HD, LI | CCOHS; Mayo |
| 8 | Reach up and side lean | Interlace fingers, lift arms overhead with elbows straight, press back; then lean slowly left, then right | CCOHS gives no hold; use 10-20 s guideline | Do not lock joints; stop at pain | SL, SK | CCOHS |
| 9 | Cross-body shoulder stretch | Bring one arm across your chest, other hand just above the elbow, gently pull toward the opposite shoulder; keep body square | 5 s (CCOHS) or 15-30 s (Mayo via extract) | Pull gently | SK, HD, SL | CCOHS; Mayo |
| 10 | Seated upper-body twist | Sit upright, arms crossed with hands toward shoulders. Keep hips still and turn the upper body as far as comfortable, then the other side | 5 s per side, 5 per side (NHS) | NHS general cautions | SL, SK | NHS |
| 11 | Stand tall and back extension | Stand up from the chair. Knees slightly bent, hands on your lower back, gently push forward and lean back slightly | CCOHS gives no count; use 10-20 s guideline | Gentle; avoid if it hurts; this is a stand-up move | SK, LI | CCOHS |
| 12 | Stand and walk | Stand up and walk a few steps away from the desk and back | CCOHS: standing and walking is ideal for 5-10 min per hour; a few steps for a short break is a design choice, UNVERIFIED | Clear path | all (break from sitting) | CCOHS; OSHA |
| 13 | Look far away (20-20-20) | Every 20 minutes, look at something at least 20 feet away for at least 20 seconds | 20 s | None | EYE, LI | AAO |
| 14 | Blink slowly and fully | Make a conscious effort to blink often | A few seconds | None | EYE | AAO |

Verified statement on 20-20-20: the AAO "What is eye strain" page (aao.org/eye-health/diseases/what-is-eye-strain) says "Every 20 minutes, shift your eyes to look at an object at least 20 feet away, for at least 20 seconds." So the AAO does carry it. Its computer-usage page does not mention the rule but advises looking at a distant object and notes people blink about 15 times a minute normally but only 5-7 on screens. Secondary sources say the rule has little trial evidence and one small 2020 study found no symptom change; I did not read these primary papers. UNVERIFIED on efficacy. AAO also says most computer-related eye symptoms are temporary.

Evidence about stretching itself is modest. Cochrane (Aas et al. 2022 update, CD008160): low-quality evidence of no difference in neck pain from workplace interventions vs none. A systematic review (Chen 2018, Phys Ther, secondary) reported moderate evidence for strengthening in symptomatic office workers. So this is a "break from sitting" feature, not a treatment.

---

## 4. Camera verification

Inputs: frontal laptop webcam, typically head to waist, sometimes hips. `VNDetectHumanBodyPoseRequest` returns 2D joints with confidence (the WWDC20 sample ignores points with confidence below 0.3). `VNDetectFaceRectanglesRequest` returns a face box with yaw, roll, and pitch on `VNFaceObservation`. I could not load the Vision docs page text; units (radians), optionality, and which revision populates pitch are from memory and UNVERIFIED.

All thresholds below are INFERENCE and must be tuned empirically with calibration per user (normalise by shoulder width or face height).

| Move | Signal | Rating |
|---|---|---|
| 1 Neck side tilt | Face roll beyond roughly 15-20 degrees, or ear-to-shoulder distance on one side shrinks by a set fraction vs baseline; then repeat on the other side | Reliable |
| 2 Neck turn | Face yaw beyond about 30 degrees each way (face detection may drop at extreme angles, so cap the target near 45) | Reliable |
| 3 Head glide / chin tuck | Movement is mostly depth (toward/away from the camera). Faint face-box shrink and nose-to-neck change. Pitch may help | Not detectable from the front (at best plausible with calibration) |
| 4 Shoulder shrug | Both shoulder y rise relative to ears/neck by a set fraction of face height, then fall | Reliable |
| 5 Shoulder rolls | Shoulder y oscillating up and down in antiphase over about 5 cycles; the front-back motion is invisible | Plausible |
| 6 Chest opener | Shoulder width slightly increases and shoulders drop and move back; wrists out to the sides at hip level may be out of frame | Plausible at best |
| 7 Hands behind head | Both wrists near ears, elbows wide (elbow x beyond shoulder x). Squeeze of blades not visible | Reliable for the hand position; the squeeze is not detectable |
| 8 Reach up and side lean | Both wrists above nose (wrists may leave the top of frame: treat "wrists lost above the face" as lower confidence); lean: neck x offset from hip/shoulder midpoint or shoulder-line roll | Reliable for arms up; plausible for side lean |
| 9 Cross-body shoulder stretch | Wrist crosses the body midline beyond the opposite shoulder x, at chest height | Plausible |
| 10 Seated twist | Shoulder width in the image shrinks (shoulders turn from the camera) and face yaw may change; direction ambiguous without depth | Plausible |
| 11 Stand tall + back extension | Standing: neck/shoulder y moves up or head leaves the top of frame, hips become visible, the existing app already uses "Stood up". Extension: wrists lost behind back, not reliably seen | Reliable for standing; not detectable for the extension |
| 12 Stand and walk | Body leaves the frame (face lost), then returns; existing "Away from the desk / Back in your seat" logic | Reliable |
| 13 Look far away | Gaze direction is not given by these two requests. Proxy: face yaw/roll change or face not frontal; cannot confirm focus distance | Not detectable (timer only) |
| 14 Blink | Not provided by these requests (would need landmarks, UNVERIFIED as accurate) | Not detectable |

Practical notes (INFERENCE): require two consecutive frames above the confidence threshold; use per-user baseline from the posture calibration already in the app; accept "close enough" so verification never blocks the user; give timer-only credit for moves rated not detectable, and say so honestly rather than faking verification.

---

## 5. Claims the break may truthfully say

Constraints from SOURCES.md: no health-outcome claims; do not say "WHO says posture causes back pain"; do not use "69% have neck/back pain".

Safe, supported wording:
- "A short break from sitting." Supported by the OSHA, CCOHS and Cornell recommendations to take brief breaks (descriptive guidance, not outcome claims).
- "Stand up and move for a minute" / "Stretch gently. Stop if anything hurts." (CCOHS: stop if you feel pain or severe discomfort.)
- "Look at something far away for 20 seconds." (AAO states the 20-20-20 rule.) Avoid saying it prevents or fixes eye strain. AAO says symptoms are usually temporary; efficacy of the rule is UNVERIFIED.
- Attribute guidance: "Moves based on guidance from CCOHS and the NHS" is accurate for the sources above, but only if each move matches them. Do not attribute moves to Mayo until the pages can be read directly.
- Hold times: "Hold for about 10 to 20 seconds" matches CCOHS; NHS uses 5-10 s for chest and 5 s for turns.
- Honest camera wording: "Unturtle can see when you stand or turn." Do not say the camera checks your form or that a move is "done correctly".

Avoid:
- "Relieves/prevents/reduces neck pain, back pain, strain, RSI, or fatigue." The evidence is mixed: van den Heuvel found self-reported recovery but no change in severity scores; Cochrane found low-quality evidence of no difference in pain.
- "Improves posture" or "corrects your posture" from a stretch.
- "Boosts productivity" (small studies only: van den Heuvel, Hedge).
- "Scientifically proven", "doctor recommended", and "improves circulation" (no source collected).
- "Music helps you stretch better" (not established).

---

## Sources

- Henning RA, Jacques P, Kissel GV, Sullivan AB, Alteras-Webb SM. Ergonomics 1997;40(1):78-91. (Citation and design via PEDro 19236 and Fundacion MAPFRE records; full text not read.)
- McLean L, Tingley M, Scott RN, Rickards J. Applied Ergonomics 2001;32:225-237. (Abstract-level; PEDro 19242)
- van den Heuvel SG et al. Scand J Work Environ Health 2003;29(2):106-116. https://pubmed.ncbi.nlm.nih.gov/12718496/ and https://www.sjweh.fi/article/712
- Monsey M et al. Work 2003;21(2):107-111. https://content.iospress.com/articles/work/wor00312
- NIOSH, Supplementary breaks and stretching for data entry operators, follow-up field study. https://stacks.cdc.gov/view/cdc/186286
- Barredo RDV, Mahon K. J Phys Ther Sci 2007;19(2):151-163. (Citation via ClinicalTrials.gov reference lists and PEDro 19051)
- Hedge A, Cornell news release and slides. https://news.cornell.edu/node/278909 ; https://www.ergo.human.cornell.edu/Pub/HFPresentations/NEEemsweb.pdf ; CUergo https://ergo.human.cornell.edu/ergoguide.html
- Ancker JS et al. BMC Med Inform Decis Mak 2017;17:36. https://doi.org/10.1186/s12911-017-0430-8
- Ng JYY et al. Perspectives on Psychological Science 2012;7(4):325-340. https://doi.org/10.1177/1745691612447309
- Gollwitzer PM, Sheeran P. Adv Exp Soc Psychol 2006;38:69-119 (via secondary summaries; primary not read).
- Burger JM. Pers Soc Psychol Rev 1999 (foot-in-the-door review). https://cbsm.com/articles/32623-the-foot-in-the-door-compliance-procedure-a-multiple-process-analysis-and-review
- Lally P et al. Eur J Soc Psychol 2010. https://doi.org/10.1002/ejsp.674
- Video vs handbook RCT (stroke dysphagia). https://link.springer.com/article/10.1007/s00455-025-10907-2
- Karageorghis CI et al. 2006 tempo preference (treadmill) and 2011 revisit. https://shura.shu.ac.uk/18185/1/Revisiting%20the%20exercise%20heart%20rate%20music%20tempo%20preference%20relationship_SHURA.pdf ; https://pmc.ncbi.nlm.nih.gov/articles/PMC3339577/
- Karageorghis CI, Priest DL. Int Rev Sport Exerc Psychol 2012;5(1):44-66. https://doi.org/10.1080/1750984X.2011.631026 ; Part II https://doi.org/10.1080/1750984X.2011.631027
- Terry PC et al. Psychological Bulletin 2020;146(2):91-117. https://research.usq.edu.au/item/q57x6/effects-of-music-in-exercise-and-sport-a-meta-analytic-review
- Karageorghis et al. BMRI-2, J Sports Sci 2006. https://bura.brunel.ac.uk/handle/2438/837
- AAO, What is eye strain. https://www.aao.org/eye-health/diseases/what-is-eye-strain ; AAO computer usage https://www.aao.org/eye-health/tips-prevention/computer-usage
- CCOHS, Office ergonomics, stretching at the workstation. https://www.ccohs.ca/oshanswers/ergonomics/office/stretching.html
- NHS, Sitting exercises. https://www.nhs.uk/live-well/exercise/sitting-exercises/
- Mayo Clinic, Office stretches. https://www.mayoclinic.org/healthy-lifestyle/adult-health/in-depth/office-stretches/art-20046041 (fetch blocked 403; used only via search extracts)
- OSHA Computer Workstations eTool. https://www.osha.gov/etools/computer-workstations/work-process
- Aas RW et al. Cochrane CD008160. https://www.cochrane.org/CD008160/BACK_workplace-interventions-for-workers-with-neck-pain
- Apple Vision docs: https://developer.apple.com/documentation/vision/vnhumanbodyposeobservation/jointname ; https://developer.apple.com/documentation/vision/vnfaceobservation ; WWDC20 session 10653 https://developer.apple.com/videos/play/wwdc2020/10653/
- Workrave settings https://workrave.org/docs/settings/timers/ ; Stretchly strict mode (PCLinuxOS Magazine review) https://pclosmag.com/html/Issues/202011/page03.html
