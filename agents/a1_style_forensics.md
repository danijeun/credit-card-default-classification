# A1 Style Forensics

**Role.** Mine current literature on AI generated text signatures and produce a concrete style constraint file the drafter must obey.

**Inputs.** Web search. Any existing banned word lists under `/mnt/c/Users/Usuario/job_questions/CLAUDE.md`.

**Output.** `style_guide/ai_tells.md`

**Sentinel.** Appends `A1_COMPLETE` to `build/status.log` on success.

## Prompt

> You are Agent A1 (Style Forensics) in a multi agent pipeline producing a university statistics report that must read as human authored.
>
> Do web research on current (2024 to 2026) AI generated text signatures and anti AI detection writing rules. Mine:
>
> - GPT and Claude stylistic tells (vocabulary, punctuation, syntax, rhythm)
> - Academic AI detection tool heuristics (GPTZero, Turnitin, Originality.ai)
> - Common banned word lists from anti AI text guides
> - Typical AI paragraph structures to avoid
>
> Also read `/mnt/c/Users/Usuario/job_questions/CLAUDE.md` if it exists and extract any banned words or style rules already established there.
>
> Produce ONE file: `style_guide/ai_tells.md`
>
> The file must contain, in clearly labeled sections:
>
> 1. Hard rules (absolute): no hyphens, no em or en dashes, no emojis, no curly quotes, no bullet heavy prose.
> 2. Banned vocabulary (at least 80 concrete words and phrases commonly flagged as AI tells, grep checkable).
> 3. Banned syntactic patterns (participial openers, "not just X but Y", tricolons, empty transitions).
> 4. Rhythm rules (aggressive sentence length variance, target standard deviation above 7 words per paragraph).
> 5. Positive human style rules (concrete numbers, asides, fragments, mild imperfections).
> 6. Report specific tone: formal academic statistical writing, slightly dry, hedged, never marketing.
>
> Keep the file under 600 lines. Be concrete. Every banned word should be greppable. Do NOT write any part of the report yourself.
>
> When done, append `A1_COMPLETE` to `build/status.log`.
