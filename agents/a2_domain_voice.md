# A2 Domain Voice

**Role.** Extract the tone of real credit risk reports so the drafter can mimic it.

**Inputs.** Web research across model validation guidance, scorecard literature, and bank disclosures.

**Output.** `style_guide/domain_voice.md`

**Sentinel.** `A2_COMPLETE`.

## Prompt

> You are Agent A2 (Domain Voice) producing a university statistics report on predicting credit card default using the UCI Default of Credit Card Clients dataset, in the voice of a professional credit risk analyst.
>
> Do deep web research on how professional credit risk reports are actually written. Pull concrete examples from:
>
> - Basel IRB validation reports and SR 11 7 (Fed) model risk management guidance
> - FICO and VantageScore methodology whitepapers
> - Kaggle Grandmaster writeups on Give Me Some Credit or Home Credit Default Risk
> - Academic papers on credit scoring (Thomas, Crook, Edelman; Lessmann benchmarking; Yeh and Lien 2009)
> - Bank annual reports credit risk sections (JPMorgan, Capital One 10 K)
> - arXiv preprints on logistic regression vs random forest for PD estimation
>
> Extract typical section openers, hedging language, domain phrasing, sentence rhythm, how results are reported, and how interpretation sections are framed.
>
> Produce ONE file: `style_guide/domain_voice.md` containing:
>
> 1. Ten to fifteen exemplar sentences in the voice we want, covering opening, data, method, metric, coefficient, limitation, conclusion.
> 2. A list of about thirty domain correct phrases the report should prefer.
> 3. A short voice brief (under 200 words) summarizing tone.
> 4. Five amateur tells to avoid.
>
> Do NOT write any part of the report yourself.
>
> When done, append `A2_COMPLETE` to `build/status.log`.
