# Research index — লোককথা (Phase R2)

Scope: understand Bengali folk-horror conventions, vocabulary and pacing so that
Episode 01 is original work in that tradition. **No story text was copied into
this repository.** Every narrative node, line of dialogue, character and place
in `data/narrative/episode_01.json` was written for this project.

Access date for all entries: 2026-12-05.

## 1. Genre sample

| Source | URL | What it is | Rights | Use |
| --- | --- | --- | --- | --- |
| StoryMirror — Bengali horror listing | https://storymirror.com/read/bengali/story/horror | User-submitted Bengali horror/thriller shorts, read-online | Author-held; platform terms do not grant redistribution | Titles, tags and synopses read only. Recurring settings noted: a night halt, a palace, a hospital, a village road. No text reproduced. |

Observations from the listing (themes only, not plots): first-person narration,
an ordinary domestic object or place turning hostile, a witness who is not
believed, and endings that leave the event unexplained. Episode 01 uses those
conventions with an entirely separate plot, cast and village.

## 2. Folklore reference

| Source | URL | Rights | Use |
| --- | --- | --- | --- |
| Banglapedia — *Folk Beliefs and Practices* | https://en.banglapedia.org/index.php/Folk_Beliefs_and_Practices | Banglapedia content is published for reference; quoted only in summary | Establishes that Nishi, Shankchunni, Penchapechi and similar spirits are living rural beliefs, and that unnatural or unhappy deaths are the folk explanation for them. |
| Wikipedia — *Ghosts in Bengali culture* | https://en.wikipedia.org/wiki/Ghosts_in_Bengali_culture | CC BY-SA 4.0; summarised, not copied | Defines **nishi dak** (a night call in a familiar voice) and **aleya** (marsh light said to lead travellers astray). |
| Wikipedia — *Shakchunni* | https://en.wikipedia.org/wiki/Shakchunni | CC BY-SA 4.0; summarised | Marriage-attachment motif; kept as glossary background, not used as an antagonist in Episode 01. |
| The Daily Star — *Bits of Halloween in Bangladesh's ghostly lore* | https://www.thedailystar.net/entertainment/theatre-arts/news/bits-halloween-bangladeshs-ghostly-lore-4023076 | News article, referenced | Confirms the nishi dak warning pattern: those who answer are said not to return; also notes a natural explanation (methane) for aleya. |
| The Daily Star — *Ghosts in Bangla literature and culture* | https://www.thedailystar.net/books-literature/news/ghosts-bangla-literature-and-culture-3226356 | News article, referenced | Confirms aleya as a marsh-light temptation and the "maach diye ja" fisherman motif. |
| USC Digital Folklore Archives — *Bengali Legend: Shakchunni* | https://folklore.usc.edu/bengali-legend-shakchunni | Archive entry, referenced | Oral-report framing used as a model for witness statements in the episode. |
| The Hindu BusinessLine — *Glossary of Indian ghosts* | https://www.thehindubusinessline.com/blink/cover/glossary-of-indian-ghosts/article32980324.ece/amp | Article, referenced | Notes that nishi dak has no fixed gender and adopts a beloved's voice. |

## 3. Public-domain primary collection

| Source | URL | Rights | Use |
| --- | --- | --- | --- |
| Lal Behari Day, *Folk-Tales of Bengal* (1883; Goble illustrated edition 1912), Project Gutenberg eBook #38488 | https://www.gutenberg.org/ebooks/38488 | Public domain in the USA; author died 1894, so public domain in most jurisdictions; Project Gutenberg trademark/licence applies to the PG edition as distributed | Structural study of the frame-tale voice and the village-and-ghost repertoire. No tale retold, no character reused. |
| Wikisource copy of the same collection | https://en.wikisource.org/wiki/Folk-tales_of_Bengal | Public domain (PD-old) | Cross-check of the table of contents and the storyteller framing. |
| Internet Archive copy | https://archive.org/details/folktalesofbenga38488gut | Public domain in the USA | Redundancy check of the same public-domain text. |
| Rabindranath Tagore, *The Hungry Stones and Other Stories*, Project Gutenberg #2518 | https://www.gutenberg.org/ebooks/2518 | Public domain in the USA; Tagore died 1941, so Bangladesh's life+60 term expired in 2002 | Confirms which Tagore stories had early English translations and how the frame narratives were handled. No sentence reused. |
| Rabindranath Tagore, *Mashi and Other Stories*, Project Gutenberg #34757 | https://www.gutenberg.org/ebooks/34757 | Public domain (same as above) | Second translation reference for the Tagore chapter set. |
| Bengali Wikisource | https://bn.wikisource.org/ | Public domain Bengali texts, PD-old | Title and publication context for the Tagore stories. |
| Bangladesh Copyright Act 2023 | https://bdlaws.minlaw.gov.bd/act-details-1452.html | Statute, referenced | Life-plus-60 term applied to both authors. |

The Gutenberg texts were **not** committed. Chapter 1 adapts Day's "A Ghostly
Wife" (tale XIV); Chapters 2–8 adapt Tagore and Day works named in
`docs/research/RIGHTS_REGISTER.md`, which records the specific source, year and
rights basis for each. Every scene and line of English is new writing; the
public-domain originals supply premise and folk figures only.

## 4. What was deliberately not done

- No bulk scraping of StoryMirror or any other site.
- No complete copyrighted story stored in the repository or in Git history.
- No real village, family or event presented as a documented haunting.
- No claim that the narrator is a recording of a real person.

## 5. Continuity

`data/episodes/catalog.json` (schema 2) records for each chapter: title
(bn/en), author, source title/book/URL/year, rights (`public_domain`),
classification (`traditional_folklore` / `literary_adaptation`), adaptation note,
cover and voice status. `docs/research/RIGHTS_REGISTER.md` is the release gate.
`docs/provenance/ASSET_REGISTER.md` records assets.

The archived Episode 01 is **original fiction**. Its village, household,
characters, the lantern puzzle, the three clues and all three endings were invented for this
project. Where it uses a folk term (নিশি, শাঁখচুন্নি, আলেয়া) it does so as a
cultural reference and explains the term in the in-game glossary.
