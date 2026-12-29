# Capital Models in General Insurance

How much capital is enough for an insurer, and why should anyone believe the answer? This report follows that question from the simplest possible model, a table of twenty imagined years, to the way real models are built, regulated, used and doubted. It is written from a UK point of view, and describes the position as of 22 December 2026, except that the passages about our own model date from 27 December 2026 or later.

**What it covers.** Parts 1 to 3 explain what a capital model is, how a set of simulated futures becomes one figure, and which version of that figure UK rules demand. Part 4 describes what else the model is used for. Parts 5 to 8 show how one is built. Parts 9 and 10 are about keeping it credible, and about where models have fallen short. Part 11 asks what all this means for a model of our own.

**What it is not.** It is not a specification for building a model, a guide to complying with the rules, or advice about any insurer. Life insurance is left out, and other countries' rules appear only for comparison.

**What you need.** You should be comfortable with averages, standard deviations and the idea of a probability distribution, and know roughly what an insurer does. Insurance and regulatory terms are explained where they first matter, and collected in Appendix D. The formulas can be skipped without losing the argument.

**How to read it.** The parts build on each other, so reading in order works best. A shorter route is the Summary, Parts 1, 2, 4 and 5, section 10.1 and Part 11. Three conventions run throughout:

- **The example is invented.** One small insurer returns in most parts, so that figures can be checked by hand. "In our example" always means made-up numbers.
- **Our own reasoning is marked.** Where a conclusion is ours and not a source's, the text says *(our inference)*.
- **Guidance is attributed.** "Lloyd's expects" and "the PRA expects" report guidance; "must" is kept for rules. A § sign, or a section number inside a link, refers to the source. "Section 4.2" in plain text refers to this report.

**How it was checked.** Once the text was written, its cited statements were compared with their sources and the example's figures were recalculated. The errors found were corrected. Section 9.7, on software, was added later. Its cited statements were then compared with their sources in a separate pass, and its program was run again and printed the figures shown. The passages about our own model, in the Summary and Part 11, were written after these checks, which therefore did not cover them. Some things could not be opened, or were not read in full:

- **Textbooks.** The books by McNeil, Frey and Embrechts; Klugman, Panjer and Willmot; Embrechts, Klüppelberg and Mikosch; and Glasserman were not available. The standard results credited to them have not been checked against the books.
- **Abstracts.** Three papers, marked in Appendix E, were read only in abstract.
- **Second-hand reports.** Andrew Bailey's 2015 speech, the Financial Services Authority's 2007 briefing and S&P's criteria were seen only as other documents report them.
- **Two documents known from related pages.** For the revised SS26/15 we read the PRA's web page and not the published PDF. For the Lloyd's Standard Model we read the guidance and not the spreadsheet.
- **Commercial software.** We have used none of the commercial products in section 9.7. WTW's product pages would not open, so what we say about Igloo rests on trade press. None of the three videos was watched: two are known from their listings and a few still images, and Moody's from its listing alone. The survey shares taken from LCP's chart were read by eye.

Appendix E lists the points that remain open.

## Contents

- [Summary](#summary)
- [Notation](#notation)
- [Part 1. Twenty Possible Years: What a Capital Model Is](#part-1-twenty-possible-years-what-a-capital-model-is)
  - [1.1 Why an Insurer Holds More Than It Expects to Pay](#11-why-an-insurer-holds-more-than-it-expects-to-pay)
  - [1.2 A Small Insurer and Twenty Futures](#12-a-small-insurer-and-twenty-futures)
  - [1.3 A Working Definition, and What It Excludes](#13-a-working-definition-and-what-it-excludes)
  - [1.4 Why a Model Rather Than a Formula](#14-why-a-model-rather-than-a-formula)
  - [1.5 How We Got Here](#15-how-we-got-here)
- [Part 2. From Futures to a Capital Number](#part-2-from-futures-to-a-capital-number)
  - [2.1 The Balance Sheet Behind the Number](#21-the-balance-sheet-behind-the-number)
  - [2.2 Two Ways to Read a Tail: VaR and TVaR](#22-two-ways-to-read-a-tail-var-and-tvar)
  - [2.3 What "1 in 200" Does and Does Not Mean](#23-what-1-in-200-does-and-does-not-mean)
  - [2.4 One Year or Ultimate](#24-one-year-or-ultimate)
  - [2.5 Three Audiences, Three Numbers](#25-three-audiences-three-numbers)
- [Part 3. The Version UK Rules Ask For](#part-3-the-version-uk-rules-ask-for)
  - [3.1 SCR, MCR and the Ladder of Intervention](#31-scr-mcr-and-the-ladder-of-intervention)
  - [3.2 Standard Formula, Partial Model, Full Model](#32-standard-formula-partial-model-full-model)
  - [3.3 The Firm's Own View: ORSA](#33-the-firms-own-view-orsa)
  - [3.4 Lloyd's: One Market, Several Requirements](#34-lloyds-one-market-several-requirements)
  - [3.5 The Same Question Elsewhere](#35-the-same-question-elsewhere)
- [Part 4. What the Model Is Used For](#part-4-what-the-model-is-used-for)
  - [4.1 Planning and Risk Appetite](#41-planning-and-risk-appetite)
  - [4.2 Buying Reinsurance](#42-buying-reinsurance)
  - [4.3 Sharing Capital Between Lines](#43-sharing-capital-between-lines)
  - [4.4 Pricing and Return on Capital](#44-pricing-and-return-on-capital)
  - [4.5 Investment, Acquisitions and Rating Agencies](#45-investment-acquisitions-and-rating-agencies)
  - [4.6 What the Uses Demand of the Design](#46-what-the-uses-demand-of-the-design)
- [Part 5. One Simulated Year, Start to Finish](#part-5-one-simulated-year-start-to-finish)
  - [5.1 The Map](#51-the-map)
  - [5.2 Following Year 20](#52-following-year-20)
  - [5.3 How Finely to Divide the Business](#53-how-finely-to-divide-the-business)
  - [5.4 What Goes In: Data, Plan and Bought-In Models](#54-what-goes-in-data-plan-and-bought-in-models)
- [Part 6. The Risks, One at a Time](#part-6-the-risks-one-at-a-time)
  - [6.1 Ordinary and Large Claims](#61-ordinary-and-large-claims)
  - [6.2 Catastrophe](#62-catastrophe)
  - [6.3 Reinsurance](#63-reinsurance)
  - [6.4 Reserves](#64-reserves)
  - [6.5 Investments and the Economy](#65-investments-and-the-economy)
  - [6.6 Reinsurers and Other Debtors](#66-reinsurers-and-other-debtors)
  - [6.7 Operational Risk, Liquidity and Risks That Cut Across](#67-operational-risk-liquidity-and-risks-that-cut-across)
- [Part 7. Putting the Risks Together](#part-7-putting-the-risks-together)
  - [7.1 Same Risks, Different Capital](#71-same-risks-different-capital)
  - [7.2 Three Ways to Link Risks](#72-three-ways-to-link-risks)
  - [7.3 Where Links Belong, and How to Check Them](#73-where-links-belong-and-how-to-check-them)
  - [7.4 Back to a Number, and to Its Parts](#74-back-to-a-number-and-to-its-parts)
- [Part 8. Choosing the Inputs, and Knowing How Wrong They Might Be](#part-8-choosing-the-inputs-and-knowing-how-wrong-they-might-be)
  - [8.1 From Data to a Chosen Parameter](#81-from-data-to-a-chosen-parameter)
  - [8.2 Expert Judgement](#82-expert-judgement)
  - [8.3 Parameter and Model Uncertainty](#83-parameter-and-model-uncertainty)
  - [8.4 Simulation Error](#84-simulation-error)
- [Part 9. Keeping a Model Credible](#part-9-keeping-a-model-credible)
  - [9.1 A Year in the Life](#91-a-year-in-the-life)
  - [9.2 People, Effort and Software](#92-people-effort-and-software)
  - [9.3 Who Answers for It](#93-who-answers-for-it)
  - [9.4 Validation: Trying to Prove It Wrong](#94-validation-trying-to-prove-it-wrong)
  - [9.5 Permission, Standards and Change](#95-permission-standards-and-change)
  - [9.6 Use, and Talking to the Board](#96-use-and-talking-to-the-board)
  - [9.7 The Software Itself](#97-the-software-itself)
- [Part 10. Where Models Fall Short](#part-10-where-models-fall-short)
  - [10.1 The Live Problem: Optimistic Profit](#101-the-live-problem-optimistic-profit)
  - [10.2 Limits That Better Work Cannot Remove](#102-limits-that-better-work-cannot-remove)
  - [10.3 What Past Surprises Had in Common](#103-what-past-surprises-had-in-common)
  - [10.4 Unsettled Questions](#104-unsettled-questions)
- [Part 11. What This Means for a Model of Our Own](#part-11-what-this-means-for-a-model-of-our-own)
  - [11.1 Questions to Settle First](#111-questions-to-settle-first)
  - [11.2 Four Possible Shapes](#112-four-possible-shapes)
  - [11.3 Habits Worth Building In From the Start](#113-habits-worth-building-in-from-the-start)
- [Further Reading](#further-reading)
- [Appendix A. Reserve Risk Formulas](#appendix-a-reserve-risk-formulas)
  - [A.1 The Triangle and the Chain Ladder](#a1-the-triangle-and-the-chain-ladder)
  - [A.2 Mack: The Standard Error to Ultimate](#a2-mack-the-standard-error-to-ultimate)
  - [A.3 Merz and Wüthrich: The Standard Error Over One Year](#a3-merz-and-wüthrich-the-standard-error-over-one-year)
  - [A.4 The Bootstrap](#a4-the-bootstrap)
  - [A.5 What None of Them Includes](#a5-what-none-of-them-includes)
- [Appendix B. Other Regimes](#appendix-b-other-regimes)
  - [B.1 European Union: Solvency II](#b1-european-union-solvency-ii)
  - [B.2 United States: Risk-Based Capital](#b2-united-states-risk-based-capital)
  - [B.3 Bermuda: BSCR](#b3-bermuda-bscr)
  - [B.4 Switzerland: Swiss Solvency Test](#b4-switzerland-swiss-solvency-test)
  - [B.5 International Groups: the ICS](#b5-international-groups-the-ics)
- [Appendix C. Lloyd's Calendar and Thresholds](#appendix-c-lloyds-calendar-and-thresholds)
  - [C.1 The Annual Cycle](#c1-the-annual-cycle)
  - [C.2 Deadlines for Model Changes](#c2-deadlines-for-model-changes)
  - [C.3 Thresholds](#c3-thresholds)
- [Appendix D. Glossary](#appendix-d-glossary)
- [Appendix E. Sources and Open Points](#appendix-e-sources-and-open-points)
  - [E.1 Sources](#e1-sources)
  - [E.2 Open Points](#e2-open-points)

## Summary

**What a capital model is.** An insurer expects to pay its claims from premiums and reserves. Capital is there for when that is not enough. A capital model simulates many possible futures for the insurer's balance sheet, and uses them to judge how much capital it needs and which risks create the need. This report starts with a tiny one: an invented insurer with £60m of its own funds, two lines of business, and twenty equally likely versions of next year (Part 1).

**From futures to a number.** Twenty futures become one figure only after five choices: the measure, the confidence level, the horizon, whose question is being answered, and the balance sheet behind it. For our insurer, five defensible sets of choices give anything from £16.0m to £57.3m, and each covers only one risk. At the 1-in-200 level that UK regulation uses, twenty years contain no direct evidence at all. The answer comes from a fitted curve, and in the example the choice of curve alone moves it by £15m (Part 2).

**What UK rules ask for.** The rules settle most of those choices. The Solvency Capital Requirement is the loss of own funds that has only a 1-in-200 chance of being exceeded over the next year. A firm may calculate it with a standard formula or, if the Prudential Regulation Authority (PRA) permits, with its own model. Every insurer in the main regime, Solvency UK, must also assess its needs in its own terms. Lloyd's asks more of its syndicates: a full model, and a second figure that follows claims until they are finally settled (Part 3).

**What else it is for.** The same futures show how likely the business plan is to be missed, whether reinsurance is worth its price, and which lines earn their keep. In the example, a cover that costs a net £2.0m a year removes £14.6m of required capital at the report's teaching level, a milder measure than the regulator's. It is worth buying if capital costs more than 13.7% a year. Three ways of sharing capital between lines put one line's return at 16.9%, 18.4% or 20.0%, either side of an 18% target, although nothing about the business differs. Such uses shape the design: every simulated year has to be stored, and losses have to be modelled before reinsurance (Part 4).

**How it is built.** Each simulated year runs through a chain: the economy and other shared drivers, losses, reinsurance, reinsurers that fail to pay, operational losses, and the closing balance sheet (Part 5). Every risk has its usual techniques, and a judgement that matters more than the technique. For new business it is the average loss, for catastrophes how far to depart from a bought-in model, and for old claims what to add for events the record has never seen (Part 6).

**How risks combine.** Which bad outcomes arrive together can matter as much as how bad each one is. Merely re-pairing the example's property and liability figures moves required capital from £20.0m to £57.5m, again at the teaching level. In Lloyd's published figures, diversification removes about half of the total. The usual checks show what a model assumes about these links, not whether it is right (Part 7).

**How wrong it might be.** The error that is easiest to measure, from running a limited number of simulations, is the smallest. In the example it is about £2m wide on a 1-in-200 loss of £147.3m. Fitting the right kind of curve to only twenty years of data gives, 95 times in 100, anything from £116m to £181m. Where data run out, somebody's judgement is the answer. It needs a named owner, alternatives, and a statement of what would prove it wrong (Part 8).

**Why anyone should believe it.** Most of the work lies outside the calculation, in documenting, testing, explaining and controlling change. Experience cannot confirm a 1-in-200 figure, so validation leans on imagined disasters and on asking what would ruin the firm. A testing process in which nothing ever fails is a bad sign (Part 9).

**Where models fall short.** The most persistent error is hopeful profit. Assume that every loss in the example will be 5% lower, and expected profit rises by £4.0m while required capital falls by £6.5m. The PRA has raised the problem since 2018, and in June 2026 reported "systemic model drift". Other limits cannot be cured, only allowed for. Past surprises mostly came from something that was missing, not from something measured badly (Part 10).

**What this means for a model of our own.** A first model now exists. It is written in Julia and runs in a container. Its purpose is to show how required capital, and its split between the classes, change when only the link between the classes changes, so it takes the first of the four shapes that Part 11 compares, a transparent teaching model. Apart from that link, the two classes share a claims inflation driver, which is on by default. Part 11 lists what to settle first: the purpose, the balance sheet, the horizon, the risks and the data. It then compares the four shapes, namely a transparent teaching model, a one-year model of an invented UK insurer, a syndicate-style model with both horizons, and a deep study of one component.

## Notation

The table lists the symbols used in more than one place, with the section where each first appears. Symbols needed only once are defined beside their formula. Appendix A reuses some letters with its own meanings, which it declares.

| Symbol | Meaning | First used |
|---|---|---|
| $X$, $X_i$ | Total loss; loss of line or risk $i$ | 2.2, 4.3 |
| $p$ | Confidence level, such as 0.995 | 2.2 |
| $\mathrm{VaR}_p$ | Value at Risk: the loss not exceeded with probability $p$ | 2.2 |
| $\mathrm{TVaR}_p$ | Tail Value at Risk: the average of VaR over all levels above $p$ | 2.2 |
| $K$, $K_i$ | Required capital; the amount allocated to line $i$ | 2.2, 4.3 |
| $\rho$, $\rho_{ij}$ | Correlation, and nothing else; the correlation between risks $i$ and $j$ | 3.2 |
| $R(\cdot)$ | A general risk measure | 4.3 |
| $\mathrm{E}[\cdot]$, $\mathrm{Var}(\cdot)$ | Expected value; variance | 4.3, 6.1 |
| $N$, $C$, $S$ | Number of claims; size of a claim; their total | 6.1 |
| $\lambda$ | Average number of events in a year | 6.1 |
| $\alpha$ | Emergence factor | 6.4 |
| $\Phi$ | Standard normal distribution function | 7.2 |
| $\lambda_U$ | Tail dependence, unrelated to $\lambda$ | 7.2 |
| $C_{i,k}$ | Cumulative claims for origin year $i$ after $k$ years | Appendix A |

Variance is written $\mathrm{Var}$, with a small final r, and Value at Risk is written $\mathrm{VaR}$. Money is in pounds, and "£m" means millions. **Teaching level** always means a TVaR at 90%, less premium, on one year of new business (section 2.2). Figures at the regulatory level are labelled 99.5% VaR. The two should not be compared.

## Part 1. Twenty Possible Years: What a Capital Model Is

*What is a capital model, and why would an insurer build one?*

An insurer sells a promise about next year without knowing what next year will hold. A capital model writes down many versions of that year, works out what each would do to the insurer, and asks what they have in common. This part builds a very small one by hand, before any theory, so that later terms have something to refer to. It then says what the finished object is, what it is often mistaken for, why a firm would build one when a formula is available, and how the industry came to rely on them.

### 1.1 Why an Insurer Holds More Than It Expects to Pay

Two sums of money stand behind an insurer's promises. The first is meant to pay the claims it expects: premiums for cover still to be provided, and reserves for events that have already happened. The second is **capital**, which belongs to the owners and absorbs the shortfall when claims, or anything else, turn out worse than expected. US actuarial standards define capital in just this way, as the funds held over and above those backing the liabilities ([Major and Mildenhall, §1.1][mm26]).

The case for holding capital is protection. The Prudential Regulation Authority (PRA), which supervises UK insurers, says capital lets a firm absorb losses, and allows for uncertainty in what its assets and liabilities are worth, so that it is less likely to be unable to pay claims ([PRA approach document, paragraph 72][praapp]). The case against holding more is cost. Investors supply the money and want a return on it, and policyholders end up paying part of that return in their premiums. An insurer with unlimited capital would be perfectly safe, and too expensive to buy from. "How much is enough?" is therefore a real trade-off, and it has no answer until somebody says how safe is safe enough.

Insolvency is only the last in a series of bad outcomes. Long before it, a firm may miss its earnings target, lose its credit rating, or find the regulator taking a close interest. Major and Mildenhall list more than a dozen such events and note that all of them are closely tied to the size of the year's loss, and that most can be softened by holding more capital ([§3.1][mm26]). Management cares about the whole list. So a useful model has to describe ordinary bad years as well as ruinous ones.

### 1.2 A Small Insurer and Twenty Futures

Here is an invented insurer. It writes two lines of business: **property**, which pays for damage from fires and storms, and **liability**, which pays when its customers are held responsible for harming someone else. It opens the year with assets of £160m and reserves of £100m, so its capital is £60m. For the coming year it will collect premiums of £50m for property and £40m for liability, after paying its expenses and the cost of its reinsurance.

The next table shows twenty versions of that coming year. They are not twenty years in sequence. Each is a complete alternative to the others, all equally likely, and only one year will actually happen. Losses are net, meaning after reinsurers have paid their share, and the result is the £90m of premium less the total loss.

| Simulated year | Property loss (£m) | Liability loss (£m) | Total loss (£m) | Result (£m) |
|---:|---:|---:|---:|---:|
| 1 | 30 | 20 | 50 | 40 |
| 2 | 32 | 45 | 77 | 13 |
| 3 | 34 | 22 | 56 | 34 |
| 4 | 35 | 28 | 63 | 27 |
| 5 | 36 | 35 | 71 | 19 |
| 6 | 38 | 24 | 62 | 28 |
| 7 | 39 | 50 | 89 | 1 |
| 8 | 40 | 26 | 66 | 24 |
| 9 | 41 | 30 | 71 | 19 |
| 10 | 42 | 38 | 80 | 10 |
| 11 | 43 | 21 | 64 | 26 |
| 12 | 44 | 33 | 77 | 13 |
| 13 | 46 | 29 | 75 | 15 |
| 14 | 47 | 55 | 102 | −12 |
| 15 | 49 | 25 | 74 | 16 |
| 16 | 51 | 40 | 91 | −1 |
| 17 | 54 | 23 | 77 | 13 |
| 18 | 58 | 80 | 138 | −48 |
| 19 | 70 | 36 | 106 | −16 |
| 20 | 90 | 31 | 121 | −31 |
| **Average** | **45.95** | **34.55** | **80.5** | **9.5** |

Read the last column first. On average the insurer makes £9.5m, and in fifteen years out of twenty it makes something. In the other five it loses money: slightly in year 16, noticeably in years 14 and 19, and badly in years 18 and 20.

Now look at why. Year 20 is a property disaster, with liability claims below their average. Year 18 is the reverse: property is somewhat worse than usual, but liability claims are more than twice their average. The firm's two worst years have different causes. A manager who studied only storms would have prepared for year 20 and been surprised by year 18, which is worse.

Notice also what never happens in the table. The worst property year and the worst liability year are different years, so the two disasters never arrive together. Adding the worst figure in each column gives £170m, but the worst total is £138m. The gap is **diversification**, and it is the main reason for modelling the lines side by side. It is also an assumption. Nothing in the table proves that the two disasters could not coincide, and Part 7 shows what happens to the answer if they do.

Finally, compare the results with the £60m of capital. The worst year costs £48m, so on this evidence the insurer survives every future it has imagined. That is reassuring only as far as the evidence goes. Twenty futures are very few, and the table leaves a great deal out: changes in the £100m of old reserves, falls in the value of the assets, reinsurers that do not pay, tax. It also pretends that the cost of each year's claims is fully known by the end of the year, which is seldom true of liability. Later parts add these back. The table itself will return in most of them, because nearly every idea in this report can be seen in it.

### 1.3 A Working Definition, and What It Excludes

That exercise contained everything a capital model needs. There were inputs (premiums, an opening balance sheet, a view of how losses behave), a set of simulated futures, a distribution of results, and some readings taken from it. That gives a working definition:

> A **capital model** simulates many possible futures for an insurer's balance sheet, and uses the resulting distribution to judge how much capital the insurer needs and which risks create that need.

A real model differs in scale and detail more than in kind. RSA, the UK arm of an international group, reports that one run of its model consists of 100,000 simulations, each a different possible outcome for its future cash flows and balance sheets, with one year of new business included ([RSA solvency report 2025, section E.3][rsa25]). Our table is the same object with twenty rows.

The definition matters because insurers run several other models that look similar. The table below separates them by the question each answers.

| Model | The question it answers | Its place in a capital model |
|---|---|---|
| Pricing model | What should this policy, or this class, cost? | Informs the assumed losses on new business |
| Reserving model | What will past events finally cost? | Gives the starting point for reserve risk |
| Catastrophe model | What could storms, floods or earthquakes do to these properties? | Supplies simulated catastrophe losses |
| Business plan | What do we intend to happen? | Supplies volumes, premiums and a central view |

The first three each cover one source of loss, and the plan describes one future. Only the capital model puts them on one balance sheet and asks how they behave together. It is also only as good as they are: an optimistic plan makes the capital model optimistic too, a problem that Part 10 treats as the live one.

One more distinction is worth having early. The simulation engine is often called the **kernel**. The phrase **internal model** covers much more: the data, processes, governance and everyday use around the kernel ([Lloyd's Capital Guidance, §4.5][lcg]). When a regulator permits an internal model, it is judging all of that, and most of the work described in Part 9 lies outside the kernel.

The names have changed over time. Older papers speak of dynamic financial analysis, or DFA, and UK documents from the 2000s speak of ICA (individual capital assessment) models, after a regime described in section 1.5. "Economic capital model" usually means that the firm chose its own standard of safety. These are largely the same kind of object put to different purposes *(our inference)*.

### 1.4 Why a Model Rather Than a Formula

An insurer does not have to build any of this. UK rules offer a **standard formula**, which turns a firm's premiums, reserves and assets into a capital requirement using prescribed factors. Most firms use it. Of 105 UK and Gibraltar non-life insurers studied at the end of 2025, 84 used the standard formula, 7 a mixture of formula and model, and 14 a full model. Yet the 84 accounted for only 37% of the total requirement by value ([Milliman][mill26]). Models are chiefly the choice of larger firms.

The reason is fit. A formula has to use factors that are reasonable for the market as a whole. It knows little about what makes one firm different: that its liability customers are unusually risky, say, or that its two lines rarely suffer together. Direct Line made this contrast in its 2024 report, describing a model that was [withdrawn a year later][dlgrev]: the model was calibrated mainly to its own data, and the formula to industry data ([section E.4][dlg24]). The PRA, for its part, says it forms a view on whether a firm's chosen method, formula or model, adequately reflects that firm's particular risks ([paragraph 88][praapp]).

A model also shows its working. A formula returns a number and a breakdown of it. Our table tells you that year 18 was the worst, that liability caused it, and what would have to change for it to hurt less. Most of the uses in Part 4 depend on being able to ask such questions.

The price is considerable. A model needs data, specialist staff and many judgements, and then other people have to be persuaded to believe it. It also creates a temptation, since whoever chooses the assumptions influences the answer. The PRA says plainly that firms should not use internal models as a way to lower their capital requirements ([paragraph 90][praapp]).

### 1.5 How We Got Here

The thread running through this history is a move away from fixed margins, the same for everyone, and towards each firm's own assessment of its risks. The table gives the main steps.

| Date | Step | What changed |
|---|---|---|
| 1903 | Filip Lundberg's model of an insurer's surplus ([preface][mm26]) | Claims treated as a random process, and ruin as something with a probability |
| 1973 | First European non-life directive ([Article 16][dir73]) | A common margin, set as fixed percentages of premiums or claims |
| 1982 to 1988 | UK actuaries' Solvency Working Party ([1988 report][wp88]) | Simulation of a whole insurer, on a personal computer |
| 1990s | Dynamic financial analysis in North America ([1996 paper][dfa96]) | Assets and liabilities modelled together |
| 2005 | Individual Capital Adequacy Standards in the UK ([HMRC manual][hmrc], [NAIC][naic09]) | Each firm assesses its own capital, and the regulator responds |
| 2016 | Solvency II ([EIOPA][eiopa]) | One risk-based standard across the EU, met by formula or model |
| 2024 | Solvency UK ([PS15/24][ps1524]) | EU-derived law replaced by PRA rules from 31 December 2024 |

The 1973 margin shows what the later steps were reacting to. It was the higher of two results. One took 18% of premiums up to a threshold and 16% above it; the other took 26% and 23% of average claims in the same way. Either was then reduced for reinsurance, by no more than half. The rule was simple, but it could not see risk. Two insurers with the same premiums, claims and reinsurance recoveries needed the same margin, even if one covered village shops and the other covered hurricanes.

The Solvency Working Party, for which C. D. Daykin and G. B. Hey wrote the 1988 report, took the opposite approach. It simulated a company's cash flows, with random inflation, asset returns and claim payments, and by April 1988 offered the program on a diskette. Its members argued that solvency would be better controlled by an expert report on each company's financial strength than by adjusting the existing formula. That is recognisably the idea behind today's regime.

It took what the US regulators' association later called "a rash of insolvencies" to turn the idea into regulation ([NAIC][naic09]). From January 2005 the Financial Services Authority, the UK regulator of the day, required firms to assess their own capital and then gave each its own guidance in response. The standard it chose, a one-year view at a confidence level of 99.5%, is still in use. A UK actuarial working party that reported a few years later found that this had established capital modelling firmly in the UK industry, and that firms had begun to use their models to steer the business as well ([section 1.3][crozet]). Solvency II and then Solvency UK kept the same basic measure.

A history of ideas can make the outcome look inevitable, and it was not. Each step gave firms more freedom to describe their own risks, and so gave everyone else more reason to ask whether the description was honest. That question returns in Parts 9 and 10. First there is a simpler one. We have twenty futures, and the regulator wants one number. Part 2 shows how to get from one to the other, and how many choices are made on the way.

## Part 2. From Futures to a Capital Number

*How does a set of possible futures become one figure for the capital an insurer needs?*

It becomes one figure only after somebody has made five choices: which **measure** to read off the distribution, at what **confidence level**, over what **horizon**, on whose **basis** (a regulator's, the firm's own or a rating agency's), and from which **balance sheet**. Change any of them and the same futures give a different number. This part takes the balance sheet first, because everything else is measured against it, and then the other four in turn. It ends with one insurer and five defensible answers.

### 2.1 The Balance Sheet Behind the Number

A regulator's view of an insurer starts with what it owns and what it owes, both at realistic current values. What is left over is called **own funds**. In our example that is £160m of assets less £100m of reserves, or £60m. (Some subordinated debt, which is repaid only after policyholders, can count as well: [Own Funds 2][of].) Three things about the real version matter to anyone modelling it.

**The reserves are not a cautious guess.** For regulatory purposes they are called **technical provisions**, and their value is the amount the firm would have to pay to hand its obligations to another UK insurer immediately ([Technical Provisions 2.2][tp]). That amount has two parts:

- The **best estimate** is the average of all the possible future payments, weighted by probability and discounted for the time value of money ([3.1][tp]). It covers claims that have already happened, and also future claims on policies the firm is already committed to ([Further Requirements 21][tpfr]). It is meant to be neither prudent nor optimistic.
- The **risk margin** is added because no one would take on uncertain liabilities for their average cost alone. It represents the cost of holding capital against them until they are settled, charged at 4% a year ([1.2 and 4.1][tp]).

Because the best estimate is an average, reserves will prove too low in many of the possible futures. Capital, not caution hidden in the reserves, is supposed to deal with that. Our example treats the whole £100m as best estimate and leaves out the risk margin and discounting.

**Own funds vary in quality.** What counts is whether the money will really be there to absorb a loss. Rules sort own funds into three tiers. Paid-up share capital and retained surplus normally sit in Tier 1, some subordinated debt in the lower tiers, and deferred tax assets, whose value depends on future profits, in Tier 3 ([Own Funds 3A and 3F][of]). Limits then apply to how much of each tier may count towards the main requirement, the Solvency Capital Requirement, or SCR:

| Limit against the SCR | Share of the SCR |
|---|---|
| Tier 1 | At least 50% |
| Tier 3 | Less than 15% |
| Tier 2 and Tier 3 together | No more than 50% |

These limits are in rule [4A.1][of]. As of 22 December 2026 the same page also showed an older and looser set in chapter 4, which an amending instrument deletes from 31 December 2026 ([PRA2026/30][ps22i]). So a firm can own plenty of capital and still find that part of it does not count. Our example avoids the issue by assuming that all £60m is Tier 1.

**The balance sheet is not the published accounts.** It starts from accounting values where they fit, but replaces the reserves with technical provisions, and recognises **deferred tax** on the difference between the solvency and tax values of each item ([Valuation 11][val]). A large loss therefore also changes the tax position, and part of it may be recovered through lower future tax, if future profits are likely enough. The example ignores tax, which makes its losses look somewhat worse than they would be.

With the balance sheet in place, two words that are easily confused can be pinned down. Capital **held** is own funds: a fact about today. Capital **required** is a loss, namely how far own funds could fall in a bad enough future. Dividing the first by the second gives the **coverage ratio**. The Lloyd's market as a whole, for example, reported coverage of 200% at the end of 2025, so it held twice what its one-year requirement demanded ([Lloyd's solvency report 2025][lsfcr25]). A model mostly works on the second figure. The first is the yardstick it is held against.

### 2.2 Two Ways to Read a Tail: VaR and TVaR

To turn twenty futures into a requirement we need a rule for reading the bad end, or **tail**, of the list. Sort the totals from section 1.2 from best to worst. The five largest are 91, 102, 106, 121 and 138.

The first rule picks a point. **Value at Risk**, or VaR, at 90% is the loss that is not exceeded in 90% of the futures. With twenty years that is the 18th smallest, so £106m. The second rule takes an average. **Tail Value at Risk**, or TVaR, at 90% is the average loss in the worst 10% of futures. Here that is the worst two years, so (121 + 138) / 2 = £129.5m.

In symbols, let $X$ be the total loss and $p$ the confidence level. Then

$$
\mathrm{VaR}_p(X) = \inf\lbrace x : \Pr(X \le x) \ge p \rbrace,
$$

which is the smallest loss $x$ that has at least probability $p$ of not being exceeded, and

$$
\mathrm{TVaR}_p(X) = \frac{1}{1-p}\int_p^1 \mathrm{VaR}_s(X) \thinspace ds,
$$

which averages VaR over every level $s$ from $p$ upwards. These are standard definitions (McNeil, Frey and Embrechts, *Quantitative Risk Management*, revised edition, Princeton University Press, 2015, ISBN 978-0-691-16627-8; [Major and Mildenhall, §3.2][mm26]).

A loss is not yet a capital requirement, because the insurer has premiums to pay it with. Throughout the example, required capital $K$ is the tail loss less the year's £90m of premium. On TVaR that is 129.5 − 90 = £39.5m. On VaR it is 106 − 90 = £16m. Same insurer, same twenty years, same 90%, and one answer is two and a half times the other.

The whole difference lies in what each measure ignores. VaR marks a threshold and says nothing about what lies beyond it. If year 18 had cost £500m instead of £138m, the 90% VaR would still be £106m, while the TVaR would jump to £310.5m. TVaR looks at how bad the bad years are, and pays for it by depending on the few most extreme results, which are the ones we know least about.

> **Note:** From here on, "teaching level" means a TVaR at 90%, less premium, for one year of new business. UK regulation uses something else, and the two should never be compared as if they were the same.

The next table sets them side by side.

| | Teaching level in this report | UK regulatory requirement (SCR) |
|---|---|---|
| Measure | TVaR: average beyond the threshold | VaR: the threshold itself |
| Confidence level | 90%, the worst 2 years in 20 | 99.5%, the worst 1 in 200 |
| What is measured | Underwriting loss less premium on next year's business | Fall in basic own funds from all quantifiable risks ([SCR General Provisions 3][scr]) |
| Required capital in the example | £39.5m | Cannot be read from twenty years |

They differ for a practical reason, and it does not mean that 90% is safe enough. Twenty equally likely years contain nothing rarer than one in twenty, so at 99.5% both measures would simply return the worst year, £138m. A 90% level leaves two years in the tail, enough to average and to check by hand. TVaR is used because it responds to both of those years, and because it can be shared between lines without anything left over, which Part 4 needs. Neither feature makes £39.5m an estimate of what a regulator would ask for. Any figure in this report at the regulatory level is labelled 99.5% VaR.

The two measures also behave differently when risks are added together. Taken alone, property has a 90% TVaR of £80.0m and liability £67.5m, which makes £147.5m. Together they have £129.5m, so combining the lines saves £18.0m. TVaR never penalises combination in this way: the whole is never riskier than the sum of the parts. That property is called **subadditivity**, and it is one of four conditions that Artzner and his co-authors set for a sensible, or "coherent", risk measure in 1999 ([abstract][artz]).

VaR can fail it. Take two risks that each lose 10 with probability 5% and otherwise lose nothing, and suppose they never strike together. At a level of 92%, each has a VaR of zero, because each is safe more than 92% of the time. But the pair loses 10 with probability 10%, so its VaR is 10. Two risks that each seem to need no capital need some when combined. (This simplifies an example in the CAS monograph.) How much it matters in practice is disputed. The monograph's authors call the failure "more an academic quibble than a practical shortcoming", point out that VaR is easier to explain, estimate and back-test, and admit to being split between the two ([§3.2][mm26]). VaR remains the usual choice of insurance regulators. Switzerland is the best-known exception, and Bermuda, which uses a 99% TVaR, is another ([group instructions][bmahb]).

> **Warning:** Similar names hide different formulas. "The average of losses at or above VaR" sounds like TVaR, but on our table it averages 106, 121 and 138 and gives £121.7m, not £129.5m. The two agree for smooth distributions but can part company for lists of simulations, which is what a model produces. Always ask which definition is in use.

### 2.3 What "1 in 200" Does and Does Not Mean

A confidence level is often restated as a **return period**. A loss with a 0.5% chance of being exceeded in a year is a "1-in-200-year" loss. In general the return period is $1/(1-p)$ years, so 90% is 1 in 10, 99% is 1 in 100 and 99.5% is 1 in 200.

The phrase invites a wrong reading: that such a year comes round every two centuries, and is not due yet. It is a probability that applies afresh each year. If the chance stayed at 0.5%, a firm would have a 63% chance of at least one such year in two centuries, and about a 10% chance in the next twenty. Even that supposes the risk stays constant. An actuarial working party on model risk warned that return periods quietly imply stable frequencies, which may be fair for earthquakes but is doubtful for financial markets or rainfall. They are also ambiguous unless you say what is being counted, since a storm that is 1 in 200 at one town is far more common somewhere in the country ([Model Risk Working Party, 2.2.8 and 2.2.9][blackbox]).

The deeper difficulty is evidence. Our table has nothing to say about a 1-in-200 year, so to reach one we have to fit a curve and read beyond the data. The next table does this three times. Every curve has the same average as the simulated years, £80.5m. The spread is given by the **coefficient of variation**, the standard deviation divided by the mean, which is about 27% in the table.

| Fitted curve | Coefficient of variation | 90% VaR (£m) | 99.5% VaR (£m) |
|---|---:|---:|---:|
| Normal | 25% | 106.3 | 132.3 |
| Lognormal | 25% | 107.1 | 147.3 |
| Lognormal | 30% | 112.3 | 164.2 |

The first two curves almost agree at 90%, where there is evidence, and both sit close to the £106m read from the table. At 99.5% they are £15m apart, for no better reason than the choice of shape. The normal curve even puts its 1-in-200 loss below the £138m that turned up in twenty tries, which is a fair hint that it is the wrong shape. The third curve moves the spread by an amount that twenty observations could not rule out *(our inference)*, and the answer rises by another £17m.

We will use the middle curve when a regulatory-level figure is needed. At 99.5% VaR it gives an underwriting loss of £147.3m, or £57.3m after premium. That is close to the firm's entire £60m of own funds before a single other risk has been counted.

Running more simulations does not cure this. A model with 100,000 simulated years has 500 beyond the 1-in-200 point, and can locate that point precisely. But those years were drawn from curves that somebody chose. More simulations tell you more exactly what your assumptions imply. They add no evidence that the assumptions are right, and Part 8 is about living with that.

### 2.4 One Year or Ultimate

So far each simulated loss has been treated as final. Real claims are not like that. A liability claim may take years to settle, and the firm's estimate of it will move several times on the way. This creates two different questions about the £100m of old reserves. How much worse could they look in twelve months' time? And how much worse could they finally turn out to be?

The first is the **one-year** view. Suppose that during the year the insurer pays £40m of its old claims, and at the end believes another £72m is still to come. The old claims are now expected to cost £112m, against £100m a year earlier, so own funds have fallen by £12m. That change in the estimate over a year is called the **claims development result**, and the one-year view asks how bad it could be ([Merz and Wüthrich][mw08]). The second is the **ultimate** view: the difference between today's £100m and whatever has been paid when the last claim closes.

The ultimate view usually gives the larger figure, because bad news takes time to arrive *(our inference)*. In Mack's reserving model, which section 6.4 describes, the one-year standard deviation is always the lower of the two ([England, Verrall and Wüthrich, section 4][evw]). Suppose the one-year change has a standard deviation of £10m, the ultimate outcome one of £15m, and both follow normal curves. The 99.5% point of a normal curve lies 2.576 standard deviations above its mean, so at 99.5% VaR:

| View of the £100m of reserves | Standard deviation (£m) | 99.5% VaR above best estimate (£m) |
|---|---:|---:|
| One year | 10 | 25.8 |
| Ultimate | 15 | 38.6 |

These are reserve figures at the regulatory level and are separate from the teaching-level £39.5m, which covers next year's business. That £38.6m and £39.5m are close is a coincidence.

Neither view is more correct. The one-year view matches a regulator's question: after a very bad year, could the business still be transferred to someone else and its policyholders paid? The PRA describes its requirement in those terms ([paragraph 73][praapp]). Its weakness is that risk which emerges slowly can be under-stated. If a firm tends to recognise bad news late, its one-year changes will look reassuringly small *(our inference)*. The ultimate view closes that gap, but asks the model to look much further ahead.

UK practice uses both. The SCR is a one-year measure. The PRA also expects general insurers to consider, in their own risk assessment, the uncertainty over the whole run-off of their obligations ([SS26/15, paragraph 1.5][ss26]); [a revised version][ssp] has an effective date of 31 December 2026, and section 3.3 returns to it. Lloyd's requires its syndicates to calculate both, and bases members' capital on the ultimate figure, because that captures the full risk of the year about to be written ([Capital Guidance, §4.4][lcg]). It then adds an uplift, "currently 35%" in its guidance for 2027 ([Member Capital Guidance][mcg27]). Applied to our reserves alone, to show the arithmetic and nothing more, that would turn £38.6m into £52.2m. A change of horizon and an uplift have doubled the £25.8m we began with, and the reserves have not changed at all.

### 2.5 Three Audiences, Three Numbers

The last choice is whose question is being answered. Three parties want a capital figure from the same insurer, for different reasons, and the table compares them.

| | Regulatory | Economic | Rating agency |
|---|---|---|---|
| Question | What must the firm hold to go on trading freely? | What does the firm itself think it needs? | What supports the rating the firm wants? |
| Set by | Law and PRA rules | The firm's board, from its own risk appetite | The agency's published criteria |
| Measure | SCR: 99.5% VaR of basic own funds over one year ([rule 3][scr]) | The firm's choice of measure, level and horizon | Several levels at once |
| Example | A minimum, the MCR, sits beneath the SCR, at 25% to 45% of it ([MCR 3][mcr]) | Needs judged against risk profile, risk tolerance and strategy ([Conditions Governing Business 3.8][cgb]) | S&P: 99.5% to 99.99% ([Lockton Re summary][lock23]). AM Best: VaR from 95% to 99.8% ([US brochure][bcarus]) |

Each column needs a caution. In the first, the MCR is sometimes described as an 85% VaR. That is how EU law calibrates the formula behind it ([Solvency II Directive, Article 129][eudir]). We found no such statement in the PRA's rules, which give only the formula, the 25% to 45% corridor and a floor in pounds, so this report does not describe the UK minimum that way.

In the second, "economic capital" usually means a firm's own view, but at Lloyd's it has a specific meaning. A syndicate's **Economic Capital Assessment** is its ultimate SCR plus the uplift described above, and Lloyd's, not the syndicate, decides the uplift. In the third, the S&P levels come from a reinsurance broker's summary, because S&P's own criteria could not be opened, and AM Best's come from a brochure for the US market.

Any of the three can be the one that binds. A firm with comfortable regulatory coverage may still need more capital to keep the rating its brokers insist on, and which constraint bites can change from year to year *(our inference)*. Lloyd's offers a visible case: it says its uplift exists partly to support its target financial strength ratings ([§4.3][lcg]). For a modeller the consequence is practical. One set of simulated futures has to be read at several points, and a model tuned only to be right at 1 in 200 may be poor at 1 in 10, which is nearer to where plans succeed or fail.

We can now collect the answers. Every row below describes the same insurer on the same day.

| What is measured | Measure and level | Source of the tail | Capital (£m) |
|---|---|---|---:|
| Next year's business | 90% VaR, less premium | Twenty years | 16.0 |
| Next year's business | 90% TVaR, less premium (teaching level) | Twenty years | 39.5 |
| Next year's business | 99.5% VaR, less premium | Fitted lognormal curve | 57.3 |
| Existing reserves | 99.5% VaR, one year | Normal curve | 25.8 |
| Existing reserves | 99.5% VaR, ultimate | Normal curve | 38.6 |

None of these is wrong, and none is "the capital requirement" until the choices behind it are stated. Each also covers only one risk. The £60m of own funds is enough for any row alone, but the insurer faces next year's business and its old reserves at the same time, along with risks we have not yet touched. How they are combined, and which of these choices the law makes on the firm's behalf, is the subject of Part 3.

## Part 3. The Version UK Rules Ask For

*Which of Part 2's choices does UK regulation make for the insurer, and which does it leave open?*

Part 2 ended with five figures for one insurer, all defensible. A regulator cannot work with that, so the rules fix one version of the question and attach consequences to the answer. This part sets out that version, and then two ways of calculating it: a formula that everyone may use, and a model of the firm's own. It goes on to the wider assessment that every insurer in the regime must make for itself, and to Lloyd's, where one market needs several requirements stacked on top of each other. How a firm gets permission to use a model, and keeps it, waits until Part 9, because the tests only make sense once a model has been built. Everything here is as of 22 December 2026.

### 3.1 SCR, MCR and the Ladder of Intervention

The main requirement is the **Solvency Capital Requirement**, or SCR. The rule behind it is short. The SCR is the VaR of the firm's basic own funds, at a confidence level of 99.5% over one year ([SCR General Provisions 3.4][scr]). That sentence settles most of Part 2's choices: measure, level, horizon and balance sheet. It says nothing about how the 1-in-200 loss is to be estimated, which is where all the work lies.

Three further points in the same chapter shape any model built to meet it:

- **All quantifiable risks count.** At the least, that means underwriting, market, credit and operational risk ([3.3][scr]). A model that covers only claims does not produce an SCR.
- **The coming year's business counts too.** The SCR covers existing business and the new business expected over the next 12 months ([3.3][scr]). The business plan is therefore an input to a legal requirement.
- **Protection counts only with its side effects.** Reinsurance may reduce the SCR, provided that the risk of the reinsurer not paying is put in ([3.5][scr]).

Beneath the SCR sits a second, cruder line, the **Minimum Capital Requirement**, or MCR. It is a set of fixed percentages. For general liability, for example, it takes 10.3% of technical provisions and 13.1% of the last year's premiums, both net of reinsurance and with the risk margin left out ([MCR 3B and 6.1][mcr]). The result is then held between 25% and 45% of the SCR, and may not fall below a floor of £2.4m, or £3.5m for insurers covering certain classes, mostly liability ([3.1A to 3.3][mcr]). Because of the 45% cap, a lower SCR can also pull down the MCR. British Gas Insurance is a real case: its MCR of £30.0m at the end of 2024 was simply 45% of its SCR of £66.6m ([solvency report, section E.2][bgil24]).

Two lines are needed because they trigger different responses. The next table sets out what a firm must do on crossing each.

| | SCR | MCR |
|---|---|---|
| Tell the PRA | Immediately, on a breach or the risk of one within three months | The same |
| Submit for approval | A recovery plan, within two months | A short-term finance scheme, within one month |
| Put it right | Within six months, or longer if the PRA permits | Within three months |
| Source | [Undertakings in Difficulty 3.1][uid] | [Undertakings in Difficulty 4.1][uid] |

This graded response is often called a ladder of intervention. A breach of the SCR is a warning with time attached: the firm can raise capital, or shrink its risks until the requirement fits. A breach of the MCR leaves half as long and implies a much thinner cushion.

In practice firms try never to reach the first rung. The PRA expects each insurer to choose a risk appetite, a stated small chance that coverage will drop below 100%, and to hold enough above the SCR to respect it ([approach document, paragraph 76][praapp]). The requirement also moves. It must be calculated at least once a year, watched continuously, and recalculated without delay if the firm's risks depart significantly from what the last figure assumed ([SCR General Provisions 4][scr]).

The 99.5% standard, already used in the UK regime of 2005 (section 1.5), is also Solvency II's, and survived the move to Solvency UK. What changed for someone modelling a general insurer is mostly around it, as the next table shows.

| Change | What it does | In force |
|---|---|---|
| [Risk margin][sirm] | Cost of capital cut from 6% to 4%, which lowers technical provisions and so raises own funds | 31 December 2023 |
| [Permission with safeguards][sop324] | The PRA can permit a model that has limited, known weaknesses, with conditions or extra capital to cover them | 31 December 2024 |
| [Internal Models 13][im] | The test that a model explains past profits and losses is deleted | 31 December 2024 |
| [Internal Models 13A][im] | The firm must explain each year why its SCR changed, and from year ends on or after 31 December 2025 send the explanation to the PRA | 31 December 2024 |
| [Size thresholds][ps224] | The size at which an insurer enters the full regime rises to £25m of gross written premium or £50m of technical provisions | 31 December 2024 |

### 3.2 Standard Formula, Partial Model, Full Model

A firm may calculate its SCR with the standard formula or with an internal model that the PRA has permitted ([SCR General Provisions 3.1][scr]). The formula deserves attention even from someone who intends to build a model. It is what the model will be compared with, and its way of adding risks up reappears in many models.

**How the formula works.** It breaks the insurer into modules (non-life underwriting, market, counterparty default and so on), and prescribes a capital charge for each, calibrated to 99.5% VaR over one year ([Standard Formula 3.1 and 3.3][sf]). Some charges come from a prescribed shock, such as a given fall in share prices. The charge for premium and reserve risk, central for a general insurer, comes from volumes: three times a prescribed standard deviation, multiplied by a measure of premiums and reserves ([3A1][sf]). Unless a firm uses parameters of its own, which the PRA can require ([statement of policy, paragraph 4.1][sop324]), the prescribed figures do not depend on the firm. For general liability the starting point is 14% for premiums and 11% for reserves, whoever writes it ([3A3][sf]).

The charges are then combined. Adding them would assume that every risk goes wrong at once. Instead the formula uses a **square-root rule**:

$$
\mathrm{SCR}_{\mathrm{total}} = \sqrt{\sum_{i}\sum_{j} \rho_{ij} \cdot \mathrm{SCR}_i \cdot \mathrm{SCR}_j}
$$

Here $\mathrm{SCR}_i$ is the charge for risk $i$ on its own, and $\rho _{ij}$ is the **correlation** between risks $i$ and $j$: a number that is 1 when they always move together and 0 when they are uncorrelated. The rules prescribe each one. Market risk is given 0.25 with every other module, and counterparty default 0.5 with non-life underwriting ([3.1][sf]). Charges for operational risk and the effect of tax are added at the end ([2.1][sf]).

Our example shows how much rides on those numbers. Part 2 gave two figures at the same level and horizon: £57.3m for next year's underwriting and £25.8m for one-year movements in the reserves, both 99.5% VaR. The next table combines them.

| Correlation assumed | Combined requirement, 99.5% VaR (£m) | Saving against adding them up, 99.5% VaR (£m) |
|---|---:|---:|
| 0 | 62.8 | 20.2 |
| 0.25 | 68.4 | 14.6 |
| 0.5 | 73.6 | 9.4 |
| 1 | 83.0 | 0.0 |

(These come from unrounded inputs, which is why the last row is 83.0 and not 83.1.) Nothing about either risk changes from row to row, yet the requirement moves by £20m. For premium and reserve risk within one class, the formula's own arithmetic is equivalent to a correlation of 0.5 ([3A4][sf]; *our inference* from the formula). On that basis our insurer needs £73.6m against own funds of £60m, before market, credit and operational risk are counted. If this were its whole SCR it would already be on the ladder. The curves behind these figures are ours, not the rulebook's, so this shows the method and is not a standard formula result.

The square-root rule is quick and transparent, but it is exact only for certain families of distribution (McNeil, Frey and Embrechts, *Quantitative Risk Management*, revised edition, Princeton University Press, 2015, ISBN 978-0-691-16627-8). It also compresses everything about how two risks interact into a single number. Part 7 examines what that loses.

**Where the formula fits badly.** It fits when a firm resembles the market average that the factors describe. Two kinds of misfit recur in published reports. The first is a firm with unusual risks. British Gas Insurance covers home emergencies: claims settle quickly, and the cost of each repair is fixed by contract. It publishes both calculations, for the end of 2024 ([section E.3][bgil24]).

| £m | Standard formula | Partial internal model |
|---|---:|---:|
| Non-life underwriting | 159.4 | 24.7 |
| Market | 1.6 | 1.6 |
| Counterparty default | 2.2 | 5.5 |
| Diversification | −2.3 | −3.5 |
| Operational | 24.0 | 38.3 |
| **SCR** | **185.0** | **66.6** |

The totals differ by almost a factor of three, but the direction is not all one way. The firm's own model asks for *more* capital for operational and counterparty risk. This is a niche insurer and a poor guide to what a typical firm would save.

The second misfit applies to any firm that expects to make a profit. According to Lloyd's, the standard formula "makes no allowance for any expected profits in business plans (which can be significant)" ([solvency report 2025, section E.4][lsfcr25]). Direct Line made the same point, comparing the formula with the model it used until the end of 2025 ([section E.4][dlg24]). A firm that expects to make money starts the year with a cushion that the formula ignores and a model can count. That is reasonable if the profit is real. It also means that an optimistic plan lowers the requirement, which is the subject of section 10.1.

**The three routes.** A partial model replaces some modules and leaves the rest on the formula. The next table compares the options.

| | Standard formula | Partial internal model | Full internal model |
|---|---|---|---|
| Whose view of risk | The rulebook's | The firm's for chosen modules or units | The firm's throughout |
| PRA permission | Not needed to use the formula | Needed, and the limited scope must be justified ([Internal Models 4.2][im]) | Needed |
| How risks are combined | Prescribed correlations | The formula's correlations by default ([16A][im]) | Usually one simulation |
| Suits | Firms near the market average, or too small to justify a model | One or two unusual risks | Large or complex firms, and those that want the model for other uses |
| Main weakness | Blind to what makes the firm different | A join between two methods | Cost, and the burden of proof |

The last three rows are our summary, not rules. The choice is not entirely free in either direction. If a firm's risks deviate significantly from the formula's assumptions, the PRA may require it to use its own parameters or to build a model ([statement of policy, paragraph 4.1][sop324]). And a firm with permission may not simply go back to the formula ([Internal Models 8.1][im]). A model is a long commitment.

### 3.3 The Firm's Own View: ORSA

The SCR asks every insurer in the Solvency UK regime the same question. It cannot ask whether 99.5% over one year is the right question for this insurer. So the rules add another exercise, the **Own Risk and Solvency Assessment**, or ORSA, in which the firm answers in its own terms. At a minimum it must cover three things ([Conditions Governing Business 3.8][cgb]):

- the firm's overall solvency needs, given its own risks, risk tolerance and strategy;
- whether it will meet the SCR, the MCR and the rules on technical provisions continuously, and not only on the reporting date;
- how far its real risks depart from the assumptions behind the SCR.

The horizon is open too. The assessment must look forward, over whatever periods matter for the firm's long-term risks ([3.8A][cgb]). In practice that usually means the planning period of several years *(our inference)*. For general insurers the PRA goes further, and expects them to consider the uncertainty in their obligations until the last claim is paid ([SS26/15, paragraph 1.5][ss26]). This is section 2.4's ultimate view entering through a side door: the SCR does not ask for it, but the firm must be able to show that it has thought about it. (The October 2018 version of that statement was in force on 22 December 2026. [A revised version][ssp], [finalised on 16 December 2026][liaf], has an effective date of 31 December 2026 and leaves this expectation unchanged in substance.)

Freedom to choose a different measure brings a duty to explain it. The ORSA report must compare the firm's own view of its needs with its regulatory requirements and its own funds ([3.12][cgb]). A firm with an internal model must also show the step from its internal risk figures to the SCR's measure and level ([3.8(5)][cgb]). If the board manages to a 1-in-100 loss over three years, somebody has to be able to walk from that number to the SCR and account for each difference. A model that stores its whole distribution, and not just one percentile, makes that walk possible.

The ORSA is not an annual form. It must be repeated after any significant change in risk, and taken into account in strategic decisions ([3.9 and 3.10][cgb]). It is the point where the regulatory calculation meets the uses described in Part 4.

### 3.4 Lloyd's: One Market, Several Requirements

Lloyd's is not an insurer but a market, and its structure explains its rules. **Members** supply the capital. They join together in **syndicates**, which accept the risks, and each syndicate is run by a **managing agent**. Over them stands the Society, which consists of the Corporation and a **Central Fund** that can be used to pay policyholders if a member cannot. A loss therefore travels along a chain. It falls first on the syndicate's premium funds, then on the capital its members have lodged, known as **Funds at Lloyd's**, and only then on the Central Fund ([solvency report 2025, section E.4][lsfcr25]).

One number cannot protect a chain, so there are several. The diagram shows how they fit together: solid arrows are figures passed from one calculation to another, dotted arrows are losses that a layer cannot absorb, and the plain line joins two results of the same model.

```mermaid
flowchart TD
    S["<b>Each syndicate</b><br/>One-year SCR and ultimate SCR<br/>99.5% VaR, from its own model"]
    M["<b>Each member</b><br/>Its shares of ultimate SCRs,<br/>less diversification credit,<br/>plus 35% uplift"]
    C["<b>Central SCR</b><br/>Risks to the Corporation<br/>and Central Fund<br/>99.5% VaR, one year"]
    W["<b>Market-wide SCR</b><br/>Syndicates, members and<br/>Society taken together<br/>99.5% VaR, one year"]
    S -->|"ultimate SCR"| M
    S -.->|"losses beyond premium funds"| M
    M -.->|"losses beyond members' capital"| C
    S -->|"both SCRs calibrate<br/>Lloyd's own model"| W
    W ---|"same Lloyd's model"| C
```

**The syndicate** calculates two figures, both 99.5% VaR. The one-year SCR is the regulatory one. The ultimate SCR takes in the whole life of the liabilities, including all the business planned for the coming year ([Capital Guidance, §4.4][lcg]). A syndicate's opening position differs from a company's. The model must start with net nil own funds, and leave out the capital that members have lodged ([§4.2][lcg]). The syndicate says how much could be lost, and somebody else holds the money.

**The member** is that somebody. Its requirement is the sum of its shares of its syndicates' ultimate SCRs, with a credit if it is spread across several ([solvency report, section C][lsfcr25]). Lloyd's then adds its uplift, "currently 35%" and reviewed every year ([Member Capital Guidance 2027][mcg27]), to reach the Economic Capital Assessment introduced in section 2.5. The uplift is a commercial decision as well as a prudential one. It supports the risk appetite of the Society, its target ratings and its licences to trade abroad ([§4.3][lcg]).

**The Society** has two SCRs, and must cover both. The market-wide SCR treats the whole market as one body: £27,550m at the end of 2025, covered 200%. The central SCR looks only at the risks to the Corporation and the Central Fund, chiefly that members run out of money even after meeting their requirements. It was £1,275m, covered 496% ([solvency report, summary and section E.1][lsfcr25]). Both come from Lloyd's own internal model, which the PRA has permitted and which simulates losses flowing down the chain ten million times ([section E.4][lsfcr25]). Healthy market-wide coverage does not make the central figure redundant, since one member's surplus is not there to pay another member's losses *(our inference)*. The rules agree that it matters: a breach of the central requirement is treated as a breach of the SCR ([Undertakings in Difficulty 6.1][uid]).

**Which method may a syndicate use?** Lloyd's is stricter than the PRA. It requires a full internal model for both figures, and its April 2026 guidance says that a partial model using standard formula modules "is not permitted" ([§4.2][lcg]). New syndicates typically start on a simpler model that Lloyd's supplies, the Lloyd's Standard Model, until they have permission to use their own ([§5.7][lcg]). Some may instead adapt a model that is already approved for another firm or syndicate ([New Syndicate Guidance, section 5][lnsg]).

That rule is being loosened. In April 2026 Lloyd's described a pilot of partial models for 2027 capital. It involved only a handful of syndicates, but the scheme is meant to be open to every managing agent ([capital briefing, slides 25 to 27][lbrief]). As described, the terms are these:

- Only credit, market and operational risk could move to the standard formula. Insurance risk stays in the full model.
- Each of those risks must be under 15% of the syndicate's total risk, and together they must be under 30%.
- The overall capital must be at least maintained, and an uplift would allow for the ultimate horizon.

The stated aims are proportion and flexibility, not less capital. The April 2026 briefing set the end of 2026 as the date for final guidance, and 31 March 2027 as the date for applications for use in setting 2028 capital (slide 25). The timeline on slide 27 seems to keep that date for syndicates moving from Lloyd's Standard Model, and shows a later one, in the second quarter, for those moving from a full model. We had not found the final guidance as of 22 December 2026, so these terms may change.

The practical lesson for a modeller is that a syndicate model carries more than a company model does. It needs two horizons that can be reconciled with each other, enough detail for Lloyd's to calibrate its own model from the results, and a timetable set by somebody else. Appendix C gives the dates and thresholds.

### 3.5 The Same Question Elsewhere

An insurer that operates abroad, or buys reinsurance there, meets other versions of the same requirement. The next table compares them, and Appendix B gives the detail and the sources.

| Regime | What is measured | Horizon | May the insurer use its own model? |
|---|---|---|---|
| UK (Solvency UK) | 99.5% VaR of basic own funds | One year | Yes, full or partial, with permission |
| Lloyd's syndicates | 99.5% VaR | One year and ultimate | Required, once past the start-up stage |
| EU (Solvency II) | 99.5% VaR of basic own funds | One year | Yes, full or partial, with approval |
| US (risk-based capital) | Factors applied to the accounts | None stated for the total | For catastrophe risk only, with permission |
| Bermuda | 99% TVaR | One year | Yes, with approval |
| Switzerland | 99% TVaR of the change in capital | One year | Yes, if the standard models do not fit |
| International groups (ICS) | 99.5% VaR of qualifying capital | One year | Where the group's supervisor allows |

The differences in level and measure look important, but they are not the main divide. That lies between regimes that state a **target**, a loss of a given rarity over a given period, and those that state only a **calculation**. Where there is a target, a formula is one way of estimating it, and a better estimate can take the formula's place. That is why an internal model can exist in the UK, the EU, Bermuda and Switzerland. The US formula names no such target for its total, so there is nothing for a full model to be a better estimate of *(our inference)*. It works as a trigger for intervention.

The UK version is now complete: one measure, one level, one year, a choice of methods, and a second assessment for whatever the first leaves out. If meeting it were the only purpose, most firms would be better off with the formula *(our inference)*. Those that build a model do so partly because the same set of simulated futures answers questions that no regulator asks. Part 4 takes those questions in turn.

## Part 4. What the Model Is Used For

*Once the futures have been simulated, what are they good for besides the regulatory number?*

The figure at 99.5% is one reading from the simulated years, and most of the people who use a model want a different one. A planner cares about the ordinary bad year, a reinsurance buyer about the difference between two versions of the same year, and an underwriter about one line's share of the total. Wide use is also a legal condition. A firm with permission to use an internal model must show that it plays an important part in risk management, decisions and the allocation of capital, and a model whose results prompt no action does not count as used ([Internal Models 10.1 and 10.1A][im]). This part takes the main uses in turn. Each asks something specific of the design, and the last section collects what they ask. Every example figure here is at the teaching level of section 2.2.

### 4.1 Planning and Risk Appetite

An insurer's business plan says what it intends to write, at what price, and with what result. The capital model starts from the same place. Major and Mildenhall describe its core job as mirroring the plan first, and measuring the risk around it second. They add that its results must reconcile to the plan ([§1.1 and §1.3][mm26]). The plan gives one line of figures, and the model shows how far reality might fall from it.

In our example the plan is £90m of premium and an expected profit of £9.5m. The twenty years add two things to that. The result falls anywhere from a profit of £40m to a loss of £48m. And fourteen of the twenty years do better than the £9.5m average, because a few very bad years pull the average down. The middle of the range is a profit of £14m. A manager who plans for a typical year will therefore plan for more profit than the firm should expect.

**Risk appetite** is the amount of risk the board is willing to run, and the model lets a board state it as a probability. The next table tests three invented statements against the twenty years.

| Appetite statement | Years that breach it | Verdict |
|---|---|---|
| Lose money in no more than one year in 5 | 14, 16, 18, 19, 20 (25%) | Breached |
| Lose more than £30m in no more than one year in 10 | 18, 20 (10%) | Just met |
| Lose all £60m of own funds in no more than one year in 200 | None | Cannot be tested with twenty years |

The first statement fails by very little. Year 16 loses only £1m, so another £1m of premium would bring it to break-even and the plan inside the appetite. Results that turn on one simulated year should be read with that in mind. The third statement is the one closest to regulation, and it is the one that our table cannot answer.

Real firms use the same form. AIG's European insurer, in a case study from around 2016, set target, warning and limit levels for each type of risk at both 1 in 7 and 1 in 200, and reported against them to its board ([Internal Model Industry Forum, section A][imif]). Direct Line stated its appetite as a range of coverage, 140% to 180% of its SCR, with an early warning at 155% ([2024 report, section B.3][dlg24]). The first kind needs a model that is right near the middle of the distribution as well as in the tail.

There is a tension here that runs through the rest of the report. A plan is partly an ambition: it is meant to stretch the people who must deliver it. A model input should be a **best estimate**, the average of what might happen. If the plan's hoped-for **loss ratio** (claims as a share of premium) goes straight into the model, ambition is counted as if it were capital.

Lloyd's addresses this directly. It says that only syndicates with a consistent record of performing to plan can justify using plan assumptions to set capital. It also says that the model's gross loss ratios should not be lower than the plan's, class by class or in total, and it requires agents to reconcile the profit in the two ([Capital Guidance, §4.10.1 and §4.10.6][lcg]). Section 10.1 shows how much capital a little optimism can remove.

### 4.2 Buying Reinsurance

Reinsurance is where a model most easily earns its keep, because the question can be put to it exactly: run the same futures with the cover and without it, and compare. Direct Line described this use in its 2024 report, modelling its existing and alternative programmes for their effect on both profit and required capital ([section E.4][dlg24]).

The property losses in our table are already net of a catastrophe cover, which pays up to £40m of the year's catastrophe loss above the first £30m. It costs £5.4m a year. Only two of the twenty years are bad enough to use it: it pays £28m in year 19 and £40m in year 20. The table removes the cover and compares.

| £m | Without the cover | With the cover |
|---|---:|---:|
| Total loss, year 18 | 138 | 138 |
| Total loss, year 19 | 134 | 106 |
| Total loss, year 20 | 161 | 121 |
| 90% TVaR | 149.5 | 129.5 |
| Premium available | 95.4 | 90.0 |
| Required capital (90% TVaR less premium) | 54.1 | 39.5 |
| Expected profit | 11.5 | 9.5 |

The cover gives up £2.0m a year of expected profit: it costs £5.4m, and recovers £3.4m on average. In return it removes £14.6m of required capital, at the teaching level. (Section 3.2's table also contains a £14.6m. That one is a diversification saving at 99.5% VaR, and the match is a coincidence.) Dividing one by the other gives a break-even of 13.7%. If keeping £1 of capital in the business costs the owners more than 13.7p a year, the cover is worth buying. If it costs less, the firm would do better to hold the capital and keep the risk. Seen this way, reinsurance is another source of capital, rented by the year, and the model supplies its price.

The comparison shows something else. With the cover in place, the worst year is year 18, which is a liability year. No amount of extra property catastrophe cover would make it any better. A model that includes both lines tells the buyer when to stop.

This test is useful and crude, and it leaves out at least four things.

- **The measure.** At 90% VaR instead of TVaR, the same cover relieves £22.6m, and the break-even drops to about 9%. A firm whose capital costs 11% would buy on one measure and decline on the other. Lloyd's makes a similar point when it names reinsurance buying as a use that should look beyond the 99.5th percentile ([§4.8.2][lcg]).
- **The price of capital.** Capital that covers only remote losses may cost less than capital exposed to ordinary ones. In a worked example in the CAS monograph, a cover priced at 6.5 looks cheap when all capital costs the same, since it would be worth up to 7.6. It looks dear when the cost varies with the layer of risk, since it is then worth only 6.1 ([§5.2][mm26]). Section 4.4 returns to this argument.
- **The reinsurer.** A recovery is only as good as the company that owes it, and is most needed after an event that has hurt many reinsurers at once. Section 6.6 deals with this.
- **The future.** Next year's cover may cost more, or not be offered. In 2023 the PRA found that most of the firms it reviewed did not appear to check whether renewals matched the terms they had assumed, which could make their expected recoveries optimistic ([thematic review letter][pra23jun]).

There is also a condition hidden in the arithmetic. A £14.6m fall in required capital is worth something only if the firm can use it: return it, write more business, or avoid raising more. If the £60m of own funds simply sits there, the firm has paid £2.0m a year for a better coverage ratio. That may still be a fair purchase, but it is a different one.

The same reasoning applies to old business. **Legacy covers** pass on some of the risk that past claims will cost more than reserved. A reinsurance broker points out that they appeal even to insurers who trust their reserves, because those reserves use up capital that could support new business ([Guy Carpenter][gc23]). As the seller of such deals, it is not a neutral source.

### 4.3 Sharing Capital Between Lines

Section 2.2 found that property and liability need less together than apart. Their separate tail losses, at 90% TVaR, are £80.0m and £67.5m, which makes £147.5m, but the firm's is £129.5m. The £18.0m saved belongs to neither line. **Allocation** decides who gets the credit for it.

A firm may allocate because it wants to judge its lines by the return they earn on the capital they use, and each line then needs a capital figure of its own. Venter opens his survey of the subject with a caution worth keeping in view: allocation is generally not an end in itself, but a step towards a decision ([Venter][venter]). Three methods show the range. In the table, $X$ is the firm's total loss, $X_i$ is the loss of line $i$, and $R(\cdot)$ is the chosen risk measure, here TVaR at 90%.

| Method | Each line's share of the tail loss is based on | Question it answers |
|---|---|---|
| Proportional | Its stand-alone figure, $R(X_i)$ | How risky is this line by itself? |
| Marginal | What the total falls by without it, $R(X) - R(X - X_i)$ | What would we save by not having it? |
| Co-TVaR | Its average loss in the firm's worst years, $\mathrm{E}[X_i \mid X \text{ in the tail}]$ | How much of our bad years does it cause? |

All three can be worked by hand from the twenty years.

- **Proportional.** Property receives 80.0/147.5 of the £129.5m, or £70.2m, and liability £59.3m. Both lines get the same percentage discount, whichever of them does more to spread the risk.
- **Marginal.** Without property the firm's tail loss would be liability's £67.5m, so property adds £62.0m. Without liability it would be £80.0m, so liability adds £49.5m. These come to £111.5m, which is £18.0m short of the total, because each line is treated as the last to arrive and takes the whole diversification credit. Scaling both up to fit gives £72.0m and £57.5m.
- **Co-TVaR.** The firm's two worst years are 18 and 20. Property lost £58m and £90m in them, an average of £74.0m. Liability lost £80m and £31m, an average of £55.5m. These add up to £129.5m without any scaling. Venter lists this as the method's main merit: units can be combined or divided in any way and the shares still add up ([same survey][venter]).

To turn a share of the tail loss into allocated capital $K_i$, we subtract the line's own premium, as we did for the firm as a whole. Dividing each line's expected profit, £4.05m for property and £5.45m for liability, by its allocated capital gives a return. Suppose the board requires 18%, the **hurdle**.

| Method | Capital, property (£m) | Capital, liability (£m) | Return, property | Return, liability | Property against 18% |
|---|---:|---:|---:|---:|---|
| Proportional | 20.2 | 19.3 | 20.0% | 28.3% | Passes |
| Marginal, rescaled | 22.0 | 17.5 | 18.4% | 31.2% | Just passes |
| Co-TVaR | 24.0 | 15.5 | 16.9% | 35.2% | Fails |

Nothing about the property business differs between these rows. It writes the same policies and suffers the same losses. The choice of method alone decides whether its manager has met the target. That makes it a management decision with consequences for people and strategy, and it should be made openly, before anyone sees the results.

It is tempting to look for the correct method. A better question is which decision is being taken, because different decisions need different figures. Take the row in which property fails, and suppose that the board reacts in one of two ways.

**It adjusts the mix.** Co-TVaR is the right guide to small changes. Tasche shows that, for measures that behave smoothly, only one kind of allocation reliably has the property that growing a line with an above-average return raises the return of the whole ([§2.2][tas]). For TVaR that allocation is co-TVaR. Our firm earns 24.1% overall (9.5 / 39.5). Property is below that and liability above it. Growing property by 5%, premiums and losses alike, lowers the firm's return to 23.8%, and growing liability by 5% raises it to 24.3%, as predicted.

**It closes the line.** For this, co-TVaR misleads. A firm with liability alone needs £67.5m less £40m, or £27.5m, and earns £5.45m, a return of 19.8%. The "failing" line's departure has cut the firm's return from 24.1% to 19.8%. It has freed only £12.0m of capital, not the £24.0m allocated to it, and given up £4.05m of profit, or 34% a year on what was freed. Property was providing diversification that the co-TVaR row does not show. (This assumes that all of property's expenses would disappear with it. Usually some would not, which strengthens the point.)

So a line can fall below a hurdle and still be worth keeping. For a decision of that size there is no need to allocate at all: run the model with and without the line and compare. Venter makes the general case: some decisions need only the cost of the extra capital, not a division of all of it ([Venter][venter]).

Several other methods are in use or in the literature. The next table lists them for reference.

| Method | Idea | Watch for |
|---|---|---|
| Covariance | Share in proportion to how each line varies with the total ([Tasche, §3.1][tas]) | Treats good and bad surprises alike |
| Co-VaR | Average loss of the line when the total is exactly at VaR ([Tasche, §3.2][tas]) | Rests on a few simulations, so it is unstable; average over a band ([Major and Mildenhall, §3.3][mm26]) |
| Shapley | Average the marginal figure over every order in which lines could join ([Venter][venter]) | Removes the "last to arrive" problem, but the work grows quickly with the number of lines |
| Myers-Read | Marginal amounts based on the value of the firm's option to default ([Venter][venter]) | Adds up exactly, but Venter doubts that it suits ranking lines by return |
| Percentile layer | Share each slice of capital among all the losses that reach it ([Bodoff][bodoff]) | Counts moderate losses too, so it can differ greatly from co-TVaR |

The last row deserves an example, because the gap can be enormous. In one of Bodoff's thought experiments, wind receives 80.5% of the capital by percentile layer and 16.5% by co-TVaR, with earthquake taking the rest. The losses are identical ([§3.2.1][bodoff]).

One warning applies to every tail-based method. Our co-TVaR shares rest on two simulated years. A real model has more, but the shares still move from run to run, and section 7.4 explains how to steady them.

### 4.4 Pricing and Return on Capital

Allocated capital becomes useful to an underwriter when it turns into a price. The usual route runs from the top down: find the premium that the whole portfolio needs in order to give investors their return, then divide it among the lines ([Major and Mildenhall, §4.1][mm26]).

The ratio of expected profit to allocated capital, used throughout the last section, is known as **return on risk-adjusted capital**, or RORAC. (RAROC is a close relative, and usage varies.) Fix it at the hurdle and the calculation runs backwards:

$$
\text{target premium} = \frac{\text{expected loss} + \text{hurdle} \times \text{share of tail loss}}{1 + \text{hurdle}}
$$

This is the monograph's return-based pricing formula ([Equation 4.12][mm26]), with our teaching-level tail loss as the assets required. At an 18% hurdle our lines need the following, against planned premiums of £50m and £40m. Expenses and reinsurance costs come on top.

| Method | Property (£m) | Liability (£m) | Firm (£m) |
|---|---:|---:|---:|
| Proportional | 49.7 | 38.3 | 88.0 |
| Marginal, rescaled | 49.9 | 38.0 | 88.0 |
| Co-TVaR | 50.2 | 37.7 | 88.0 |

The firm's total does not depend on the method; only the split does. (Lines may not add exactly, because of rounding.) The whole dispute over property comes to about £0.6m, or 1% of its premium. Returns on capital exaggerate small differences in price, and it helps to look at both.

Using one hurdle for every line is common, simple and contested. The monograph's authors call the assumption behind it empirically false. Capital that supports catastrophe business is rarely touched, so to an investor it resembles a highly rated bond and should earn a modest return. Capital that supports everyday business is exposed to loss about half the time, and should earn more. They contrast returns in the "teens to 20s" with "single digit" ones ([§1.4.2 and §4.7][mm26]). On that view, a single hurdle makes catastrophe-exposed lines look worse than they are.

Venter raises a different doubt. Sharing capital by a risk measure may suit the costs of merely holding capital, such as tax on its investment income. The reward for putting that capital at risk is another matter, and need not be proportional to the amount held ([Venter][venter]). Our example uses one hurdle because it can be checked by hand, not because the question is settled.

In practice the traffic between the two disciplines has often run the other way. A survey of UK practitioners by an actuarial working party in the late 2000s found that pricing assumptions influenced capital models more than capital models influenced prices. One respondent called the main obstacle "a political one" ([§4.2.2 and §4.2.3][crozet]). The survey is old, and we found no recent equivalent. The link back is still a regulatory matter: Lloyd's says pricing methods and assumptions should be consistent with those used for underwriting risk in the capital model ([§4.10.6][lcg]).

### 4.5 Investment, Acquisitions and Rating Agencies

**Investment.** PRA rules let an insurer invest only in assets whose risks it can properly identify, measure and manage, and can take into account when assessing its own solvency needs ([Investments 2.1][inv]). A capital model helps because it holds assets and claims in the same simulated year. An investment team working alone can describe the trade-off between return and volatility. It cannot easily see that a fall in the markets may arrive in the same year as a large catastrophe, when assets have to be sold to pay claims.

The AIG case study describes this division of labour. The investment team proposed efficient portfolios, and the capital team then tested them in the internal model, measuring risk by its effect on capital. The model added explicit catastrophes, reinsurance recoveries and uncertainty in the liabilities. In one exercise, which assumed rising interest rates, most of the portfolios that looked efficient to the investment team were not efficient once measured this way ([section C][imif]). One limit applies at Lloyd's. Investment income and market risk on members' funds, and on a syndicate's surplus assets, are kept out of the syndicate's own requirement and handled centrally ([§4.10.2.1][lcg]).

**Acquisitions.** Buying another insurer is section 4.3's closure question in reverse. A small new policy can be treated as a marginal addition. A large target changes the shape of the whole distribution, so the buyer needs to know how the target's losses move with its own, not just how large they are ([Major and Mildenhall, §5.4][mm26]).

Aviva's purchase of Direct Line in 2025 shows how much can depend on the model itself. Direct Line had its own partial internal model. Aviva reported that, while that model was in use, none of the diversification between the two firms could be recognised in the group's SCR. In January 2026 it announced that the PRA had agreed to revoke the model with effect from 31 December 2025, putting Direct Line on the standard formula. That allowed partial recognition, worth an estimated £0.1bn, later reported as about £150m. Aviva plans to move the business onto its own internal model in due course, if the PRA permits, and was aiming for more than £0.5bn of capital savings in total by around the end of 2026 ([January announcement][avdl]; [May update][avq1]). As of December 2026 we had found no report of that permission. The same policies sat behind every one of these figures. What changed was which model was allowed to describe them *(our inference)*.

This is the most thinly sourced use in this report. Firms say that they use models for acquisitions and disposals, as RSA does ([section B.3][rsa25]), but we found no detailed public account of how a model shaped a decision to buy.

**Rating agencies.** Agencies apply their own capital models, often based on factors, so an insurer that cares about its rating has a second calculation to manage beside its own. AM Best, for instance, sells insurers a version of its model with which to test changes such as a new reinsurance programme or asset mix ([US brochure][bcarus]). The two calculations can value the same action differently. When S&P revised its model in November 2023 it began to give explicit credit for diversification, including for catastrophe risk. A reinsurance broker concluded that, for highly diversified insurers, reinsurance might then bring less capital relief than before ([Lockton Re summary][lock23]). A cover that passes the test in section 4.2 on the firm's own model may therefore fail it on the agency's.

The firm's model still matters to the agency. According to the same summary, S&P typically bases its credit for catastrophe cover on modelling output that the insurer supplies. AM Best, in its report on Lloyd's, says that the market's modelling work has strongly improved its ability to assess its own capital adequacy ([AM Best][amb]).

### 4.6 What the Uses Demand of the Design

None of these uses could be served by a model that produced one number. UK rules point the same way: output must be detailed enough to play an important part in decisions, and must at least distinguish lines of business, categories of risk and major business units ([Internal Models 10.4][im]). The next table turns the uses into requirements *(our inference, apart from that rule)*, and says where each is taken up.

| Use | What the model must provide | Taken up in |
|---|---|---|
| Planning | Plan and model loss ratios held as separate inputs that can be reconciled | 5.4, 10.1 |
| Risk appetite | Credible results at 1 in 5 and 1 in 10, as well as 1 in 200 | 6.1, 9.4 |
| Buying reinsurance | Losses modelled gross, with each contract applied to them, so that a cover can be removed or changed | 5.2, 6.3 |
| Allocation | Every simulated year stored, by line, so that the worst years can be found and opened up | 5.2, 7.4 |
| Pricing | Classes that match how the business is priced, with shared assumptions | 5.3 |
| Investment | Assets and claims simulated together, in the same year | 6.5 |
| Acquisitions | New portfolios added with an explicit view of how they move with the old | 7.2, 7.3 |
| Regulators and rating agencies | Several confidence levels, and both one-year and ultimate horizons, from one set of futures | 2.4, 6.4 |

Two of these rows carry most of the weight. Storing every simulated year, instead of a summary, is what let us open years 18 and 20 and see which line caused them. Modelling losses before reinsurance is what let us take the cover away. Both are cheap to decide at the start and expensive to add later *(our inference)*.

The list also explains a cost. Each use pulls towards more detail, and detail needs data, time and judgement that may not be there. Lloyd's warns that a long list of trivial uses does not help a firm pass the use test ([§4.8.2][lcg]), and the same is sensible advice for design. It is better to serve a few decisions well than to claim them all.

We now know what the simulated years are for, and so what each one has to contain. Until now they have been two numbers in a table. Part 5 opens one of them, year 20, and follows it from the first storm to the closing balance sheet.

## Part 5. One Simulated Year, Start to Finish

*What does a capital model actually do to produce one of its futures?*

So far each simulated year has been a finished row in a table. This part makes one. It shows the whole machine once, in working order, before Part 6 takes the pieces apart. It starts with a map, follows year 20 along it from the storm to the closing balance sheet, and then asks two practical questions: how finely the business should be divided, and what has to be fed in before anything can run.

### 5.1 The Map

A model is a chain of calculations, repeated once for every simulated year. The diagram shows a typical arrangement. It is our synthesis; firms divide the work differently, and Part 6 cites examples.

```mermaid
flowchart TD
    A["Inputs: opening balance sheet, plan, data, bought-in models"] --> B["Step 1. The economy: interest rates, inflation, share prices"]
    A --> C["Step 2. Shared drivers: market conditions, legal change"]
    B --> D["Step 3. Gross losses: attritional, large, catastrophe, old reserves"]
    C --> D
    D --> E["Step 4. Reinsurance contracts applied"]
    E --> F["Step 5. Reinsurers default or dispute"]
    D --> G["Step 6. Operational losses"]
    B --> H["Step 7. Closing balance sheet"]
    E --> H
    F --> H
    G --> H
    H --> I["Stored result: change in own funds, by risk and class"]
    I -->|"next simulated year"| B
```

The order is not arbitrary. Each step needs something that an earlier step has settled.

- **The economy and the shared drivers come first,** because they reach into everything else. If this simulated year has high inflation, claims should cost more and bonds should be worth less in the same year.
- **Losses are simulated gross,** before reinsurance, because contracts respond to individual claims and events. A model that starts from net losses cannot say what a different contract would have done.
- **Reinsurance follows losses, and reinsurer failure follows reinsurance.** Nobody can fail to pay a recovery until there is one to pay.
- **Operational losses come late** because some depend on how bad the year has been. A claims team swamped by a storm makes more mistakes.
- **The balance sheet comes last.** It gathers the cash flows, revalues what is owed and owned at the end of the year, and reports the change in own funds.

That change is the output that matters. Lloyd's requires every syndicate's model to produce a distribution of the change in own funds, with probabilities attached, and leaves the method open ([Capital Guidance, §8.1][lcg]). Direct Line's former model fitted the same description. It was a series of dependent components, claims for example depending on a claims inflation component, which together simulated many possible closing balance sheets ([2024 report, section E.4][dlg24]).

Two qualifications. First, the chain is not always one run. RSA simulates operational risk separately and adds the result to the output of its main model ([section E.3.4][rsa25]). Second, everything in the diagram is the kernel of section 1.3. The internal model that a regulator permits also includes the data, governance, documentation and use around it, which is why Part 9 is as long as it is.

### 5.2 Following Year 20

Year 20 is the example's worst year for property. The table in Part 1 records only the outcome: property £90m, liability £31m. Here is how it came about. All figures are invented, and those in this section are for one simulated year, not a measure of risk.

**Gross losses.** Property losses arrive in three kinds. The first is **attritional**: the mass of small claims that turn up every year, £40m of them. The second is **large** individual losses, here a warehouse fire costing £8m. The third is **catastrophe**, a single event that hits many policies at once. This year a windstorm costs £82m. Together they make £130m, against an average gross property loss of £49.35m. Liability claims come to £31m, slightly below their average.

**Reinsurance.** The catastrophe cover of section 4.2 pays up to £40m of the year's catastrophe loss above the first £30m. A loss of £82m runs straight through it. The insurer keeps the first £30m, the reinsurer pays the next £40m, and the last £12m comes back to the insurer because the cover has run out. Property is left with 130 − 40 = £90m, the figure in the table.

**Everything the table left out.** Three more things happen, which Part 1 set aside. Estimates of old claims worsen, adding £4m to the reserves. The investments earn £3m. And one reinsurer disputes its share of the storm, so that £2m of the recovery is never paid.

The next table adds these up, starting from the opening own funds.

| Step | Effect (£m) | Own funds after it (£m) |
|---|---:|---:|
| Opening own funds | | 60 |
| Premium, after expenses and reinsurance cost | +90 | 150 |
| Property losses, gross | −130 | 20 |
| Catastrophe recovery due | +40 | 60 |
| Liability losses | −31 | 29 |
| Old reserves worsen | −4 | 25 |
| Investment return | +3 | 28 |
| Recovery lost in dispute | −2 | **26** |

Own funds have fallen by £34m. The insurer is still solvent, but less than half of its capital is left. The balance sheet agrees. Before any claims are paid, it holds 160 + 90 + 3 − 2 = £251m, and owes 100 + 4 + 121 = £225m net of the reinsurers' share, which leaves £26m. Paying claims early would reduce both sides equally.

Compare the £34m with the loss of £31m recorded for this year in Part 1. The difference is small here only because the reserve, asset and dispute items were mild. This fuller figure, the fall in own funds from all causes, is what a real model stores for each simulated year. It is also what the SCR reads at 99.5%.

**Why every step must belong to the same year.** Each stage used what the previous one had produced for year 20 and for no other year. The recovery was £40m because this storm cost £82m, and the dispute mattered because this recovery was large. Models keep that connection by giving every result a **simulation index**: the number of the simulated year it belongs to. The index is dull, and the whole model depends on it.

Suppose that it were lost, and the reinsurance team reported only that the cover recovers £3.4m on average. That is true. But deducting £3.4m from every year would leave year 20 with a net property loss of £126.6m instead of £90m, and would credit year 1 with a recovery when no catastrophe had happened. The averages would still be right and the tail would be wrong.

The same care is needed when results come from different systems. Homer and Li warn that if two catastrophe tables covering the same perils are sampled independently and then added, the links between their events can be destroyed. The tables have to be joined year by year and event by event ([§3.1][homer]). One storm must hit every exposed class, and every reinsurance contract, in the same simulated year.

This is also what allows the model to be opened up afterwards. Because year 20 kept its label, we can ask what caused it, what it would have cost without the cover, and how much of it belongs to property. Part 4 did all three.

### 5.3 How Finely to Divide the Business

Our insurer has two lines and one currency. A real one has to decide how many classes to model, and whether to split each by currency, by year and by type of loss.

The case for detail comes from use. An underwriter who prices employers' liability separately from public liability will not recognise a result for "liability". Lloyd's asks that classes be alike enough to be sensibly modelled as one, and match the level at which assumptions are set ([Capital Guidance, §9.3.2][lcg]). It wants the overall structure to fit the firm's decisions, from strategy to day-to-day ([§4.5.1][lcg]). The splits need not be uniform. Direct Line's model divided motor claims into six types, including property damage, injury, large claims and periodic payments (court awards paid for life), because each behaved differently ([section E.4][dlg24]).

Two things push the other way.

- **Thin data.** Ten years of history for one class is little enough. Split it into five sub-classes and each has too few large claims to fit anything.
- **Diluted dependency.** Suppose a class has a standard deviation of £10m. Divide it into ten equal parts, give each the same relative volatility as the whole, and forget to link them. Their total then has a standard deviation of only £3.2m, and two-thirds of the risk has vanished through a change in the filing system. Lloyd's warns of this effect, and expects stronger links to offset it ([§9.3.9][lcg]).

A sensible rule is to use the coarsest structure that still supports the decisions the model is for, and to add detail only where there is data to fill it *(our inference)*.

### 5.4 What Goes In: Data, Plan and Bought-In Models

Three kinds of input feed the machine, and each can mislead in its own way.

**Data.** The next table shows what each module usually needs. The layout is ours. RSA's published list of its model's main data sources covers most of the internal column ([section E.3.7][rsa25]).

| Module | From inside the firm | From outside |
|---|---|---|
| Attritional losses | Loss ratios, price changes, claims history by year | Market loss ratios |
| Large losses | Individual large claims, policy limits | Market claim-size curves |
| Catastrophe | Locations insured, policy terms | Catastrophe models |
| Reserves | Payment and claims triangles, best estimates | Market triangles |
| Reinsurance | Contract terms, share placed with each reinsurer | Brokers' analyses |
| Investments | Asset holdings, planned mix | Economic scenarios |
| Default and dispute | Amounts owed by each counterparty | Credit ratings, default studies |
| Operational | Risk register, past losses and near misses | Pooled industry loss data |

UK rules require the data to be accurate, complete and appropriate, and updated at least once a year ([Internal Models 11.4][im]). "Appropriate" is the hard word. Ten years of accurate claims are not a fair guide to next year if prices, policy wording or the mix of customers has changed since, so history is nearly always adjusted before use. Lloyd's expects the original data to be kept when that happens, and the adjustment explained ([Capital Guidance, §7.5.7][lcg]). It also expects the same data to feed both the reserves and the capital model ([§7.5.6][lcg]). Otherwise the two can disagree about the same claims.

**The plan.** The business plan supplies the volumes, prices, reinsurance and expected claims for the year ahead. It is an odd sort of input, because its authors have an interest in it. Section 4.1 drew the line: a plan may be an ambition, but a model needs a best estimate. The practical safeguard is to hold the plan's loss ratio and the model's as two separate inputs, with a recorded reason for any difference.

**Bought-in models.** Few insurers build their own catastrophe model or economic scenario generator. In a 2024 survey of UK general insurers and Lloyd's firms, 85% used an outside catastrophe model and 80% an outside economic one ([Grant Thornton][gt24]). Buying a model does not transfer responsibility for it. The rules on internal models apply in full to parts obtained from a third party ([Internal Models 16.1][im]), and the firm must understand them well enough to challenge them ([11.13][im]). Lloyd's puts it more bluntly: it is not enough to justify an assumption on the grounds that it is the default ([Capital Guidance, §10.3.7][lcg]).

We have now seen the whole machine produce one year, and most of what it needs to run. What we have not seen is where the numbers inside it came from: why the storm cost £82m, or why old reserves worsened by £4m and not by £14m. Each of those was a draw from a distribution that somebody chose. Part 6 takes the risks one at a time and asks how.

## Part 6. The Risks, One at a Time

*What can go wrong, how is each danger turned into numbers, and which judgement matters most?*

It helps to begin with real proportions. Lloyd's publishes the make-up of its market-wide SCR, the 99.5% VaR over one year for the whole market taken together. The table shows it at the end of 2025 ([solvency report 2025, section E.2][lsfcr25]). The shares are our arithmetic.

| Component | £m | Share of the total before diversification |
|---|---:|---:|
| Market risk | 15,315 | 27% |
| Reserving risk | 14,157 | 25% |
| All other underwriting risk | 13,420 | 24% |
| Catastrophe risk | 10,376 | 18% |
| Operational risk | 1,254 | 2% |
| Reinsurance credit risk | 1,181 | 2% |
| Other risks of the Society | 1,065 | 2% |
| **Total before diversification** | **56,768** | **100%** |
| Diversification | −29,387 | −52% |
| Foreign exchange adjustment | 169 | |
| **Market-wide SCR** | **27,550** | |

Three things stand out. New business (with its catastrophes), old claims and investments each make up a quarter or more of the total, so a model that treats any of them casually has a large hole in it. Market risk is the largest single item even at an insurance market. Lloyd's holds assets behind its members' capital as well as behind its reserves, which helps to explain that *(our inference)*. And diversification removes about half. That last figure should not be compared between firms, because it depends on how finely the risks are divided, as RSA points out about its own ([section E.2.9][rsa25]).

Each section below has the same shape: what can go wrong, how it is usually modelled, the judgement that matters most, and what supervisors expect. Much of the public detail comes from Lloyd's guidance, which binds its managing agents and not other insurers.

### 6.1 Ordinary and Large Claims

**What can go wrong.** Claims on next year's business may be more numerous than expected, or bigger, or the price may have been too low from the start. These differ. A run of bad luck hurts one year, but an inadequate price hurts every policy sold until somebody notices.

**Why losses are split.** Section 5.2 met the three kinds: attritional, large and catastrophe. They are modelled separately because they behave differently. Thousands of small claims average out, so their total is fairly predictable. A few large claims do not average out at all. Catastrophes strike many policies together. One curve fitted to all three would describe none of them. Lloyd's describes a common approach: a single distribution for the attritional total, a count-and-size model for large claims, and a catastrophe model for the rest ([Capital Guidance, §9.3.3][lcg]).

The threshold between attritional and large is a choice. It must be low enough to leave a usable number of large claims, and high enough for what remains to be smooth ([§10.3.6][lcg]).

**How large claims are modelled.** The standard tool is the **frequency-severity model**. For each simulated year, draw the number of claims $N$, then a size $C_j$ for each, and add them up:

$$
S = C_1 + C_2 + \dots + C_N
$$

If the sizes are independent of each other and of the number, the average and variance of the total $S$ follow from those of its parts:

$$
\mathrm{E}[S] = \mathrm{E}[N] \cdot \mathrm{E}[C], \qquad \mathrm{Var}(S) = \mathrm{E}[N] \cdot \mathrm{Var}(C) + \mathrm{Var}(N) \cdot \mathrm{E}[C]^2
$$

Here $C$ is the size of a typical claim. These are textbook results (Klugman, Panjer and Willmot, *Loss Models: From Data to Decisions*, 5th edition, Wiley, 2019, ISBN 978-1-119-52378-9). The variance has two parts, one from not knowing how big claims will be and one from not knowing how many there will be.

An invented case shows the second at work. Suppose that a class expects four large claims a year, averaging £2m each with a standard deviation of £3m. The expected total is £8m. The simplest model of the count is the **Poisson** distribution, whose variance equals its mean, written $\lambda$. With $\lambda = 4$, the total has a standard deviation of £7.2m. The **negative binomial** distribution allows more variation. If the variance of the count is 8, the total's standard deviation rises to £8.2m, although neither the average count nor any claim size has changed. Lloyd's gives this very substitution as an example of making a tail heavy enough ([§9.3.3][lcg]).

**How big can one claim be?** The shape of the size distribution matters even more, and data say least about it. Claims above a high threshold $u$ are often described by the **generalised Pareto** distribution, in which the chance of exceeding the threshold by more than $y$, given that it has been exceeded, is

$$
\Pr(C - u > y \mid C > u) = \left(1 + \frac{\xi y}{\beta}\right)^{-1/\xi}
$$

for a positive shape $\xi$ and scale $\beta$ (Embrechts, Klüppelberg and Mikosch, *Modelling Extremal Events*, Springer, 1997, ISBN 978-3-642-33483-2). The larger $\xi$ is, the more slowly the chance of a huge claim dies away.

Take claims above £5m that exceed it by £5m on average. With $\xi = 0.5$ and $\beta = 2.5$, the chance that such a claim tops £50m is 1 in 100. An exponential curve, the limit as $\xi$ falls to zero, puts it at about 1 in 8,100 for the same average excess. A firm with thirty claims in its records could not easily tell the two apart *(our inference)*. The choice between them is a judgement about claims that have not happened.

**The judgement that matters most** is nevertheless a duller one: the average. The **loss ratio** is claims divided by premium, and its assumed mean moves every simulated year at once. In our example, raise both lines' losses by 5% of premium, or £4.5m in total, in every year. Expected profit falls from £9.5m to £5.0m, and required capital (at the teaching level) rises from £39.5m to £44.0m. No tail parameter has been touched. The temptation is to borrow a mean from the business plan, and section 10.1 follows the consequences.

A subtler error concerns volatility. A class that has returned 110% for five years in a row looks very stable. But if each of those years was planned at 95%, it has been wrong by 15 points every time. What the model needs is the uncertainty between the opening expectation and the final result, not the scatter from year to year. The 110% case is Lloyd's own ([§10.3.4][lcg]); the 95% is ours.

**What supervisors expect.** Lloyd's asks for best-estimate loss ratios, with no credit for planned improvements until they have been shown to work ([§10.3.3][lcg]). It rejects any class that appears almost unable to lose money. If a class's net loss ratio is below 100% even at the 99.5% point, Lloyd's adds capital to make up the difference ([§10.3.4][lcg]). It also expects attritional and large claims within a class to be linked ([§9.3.3][lcg]).

### 6.2 Catastrophe

**What can go wrong.** One event damages thousands of properties in an afternoon. A firm's own history is almost useless here. Few insurers have suffered a 1-in-200 windstorm, and those that have were insuring different buildings at the time. So the industry models the physical event instead of the claims record.

**How it is modelled.** Most firms rent a catastrophe model from a specialist vendor ([Grant Thornton][gt24]). These models have four parts ([Moody's][mdy]):

1. **Event.** A catalogue of thousands of hypothetical storms or earthquakes, each with a strength, a location and an annual probability.
2. **Hazard.** The wind speed or ground movement that each event produces at each address.
3. **Vulnerability.** The damage that such a hazard does to a building of that type and age.
4. **Financial.** The part of the damage that the insurer pays, after deductibles, limits and sometimes reinsurance.

The output takes one of two forms. An **event loss table** lists each event with its annual rate, average loss and spread. A **year loss table** has already done the simulation: it lists simulated years, with the events and losses in each, and slots straight into a capital model ([Homer and Li, §1.1 and §3][homer]). From an event loss table, the average annual loss is found by adding up over the events $e$:

$$
\text{average annual loss} = \sum_e \lambda_e \cdot m_e
$$

where $\lambda_e$ is the annual rate of event $e$ and $m_e$ its average loss. It is a useful check and says nothing about the tail.

Two curves describe the tail, and they are often confused. The **occurrence** curve gives the chance that the largest single event of the year exceeds a given amount. The **aggregate** curve does the same for the year's total. Homer and Li show the difference with four simulated years, one of which has two events, of 500 and 300. That year's largest event is 500 and its total 800 ([§1.2][homer]). Reinsurance that pays per event is usually chosen with the first curve. The firm's capital depends on the second, and quoting the largest event as if it were the year's total understates the loss.

**What the capital modeller adds.** A vendor's output is a starting point. At least four things have to be considered.

- **What the vendor left out.** Some perils, regions and types of policy are not modelled at all, and secondary effects, such as flooding after a hurricane, may be modelled thinly.
- **Secondary uncertainty.** Even if we know that an event has happened, its cost is uncertain. If each event's loss is fixed at its average, the tail is too thin. A common remedy is to draw the loss from a beta distribution, bounded by the total amount insured ([Homer and Li, §3.2][homer]).
- **Clustering.** Some kinds of storm arrive in groups, so a model that treats events as independent may understate the years with several.
- **Inflation of claims after an event,** when builders and materials are scarce.

Lloyd's does this in its own model of the market. It combines syndicates' loss curves and then applies uplifts, giving as examples the clustering of European windstorms, secondary uncertainty and risks not modelled ([solvency report 2025, section E.4][lsfcr25]).

**The judgement that matters most** is therefore the firm's own **view of risk**: how far, and why, it departs from the vendor. Vendors differ in assumptions and methods, and a broker's training guide says plainly that no one model is "right" ([Sigona, slide 7][sigona]). A firm that takes one of them unadjusted has still made a judgement, and has merely not said so. In year 20 of the example the storm cost £82m. Whether such a storm is a 1-in-20 or a 1-in-60 event is the kind of question on which they can differ *(our inference)*, and the answer decides how many simulated years look like year 20.

**What supervisors expect.** Lloyd's calls the use of vendor models good practice, but warns that recent losses show that models "alone and unadjusted may not always be sufficient". It wants an allowance for model error, missing events and perils that models omit ([Capital Guidance, §10.3.8][lcg]). The PRA's 2022 stress test found that insurers' catastrophe modelling had improved since 2015, but that gaps remained, naming secondary uncertainty and claims inflation among them ([feedback, page 14][gist22]).

### 6.3 Reinsurance

**What can go wrong.** A reinsurer may fail to pay, which is section 6.6. The danger here is different: the contract may work exactly as written, and still pay less than the model assumed.

**How it is modelled.** Each contract is applied to each simulated gross loss, term by term. The commonest form of catastrophe cover is a **layer**, which pays the part of a loss that lies between two amounts. For a loss $Y$, a starting point $D$ (the retention) and a limit $L$:

$$
\text{recovery} = \min\left(\max(Y - D, 0), L\right)
$$

Our insurer's cover has $D = 30$ and $L = 40$, in £m, and responds to the year's total catastrophe loss. The table applies it to the only two years that use it.

| £m | Year 19 | Year 20 |
|---|---:|---:|
| Attritional and large property losses | 40 | 48 |
| Catastrophe loss | 58 | 82 |
| Recovery | 28 | 40 |
| Catastrophe loss kept | 30 | 42 |
| Net property loss | 70 | 90 |

In year 19 the cover does all that was hoped of it. The insurer keeps its £30m and passes on the rest. In year 20 the layer runs out at £70m, and the last £12m comes back. This is **vertical exhaustion**. Beyond £70m the insurer again pays every extra pound itself, which is exactly the region that a 1-in-200 calculation looks at.

**Details that change the answer.** The formula is simple, and the contract around it is not.

- **Per event or per year.** Suppose that year 20's £82m came from two storms of £41m, and that the cover applied to each event separately. Each storm would recover £11m, or £22m in all, instead of £40m. A model that stores only annual totals cannot see this.
- **How many times it pays.** Per-event covers can usually be used only a fixed number of times. Running out of uses is **sideways**, or horizontal, exhaustion. Often each reuse costs an extra **reinstatement premium**. If ours charged the full £5.4m to restore the full limit, and a proportionate amount for part of it, year 20 would cost £5.4m more and year 19 £3.8m more. The example leaves this out.
- **The order in which contracts apply.** Add a second contract, a **quota share**, under which a reinsurer takes half of every loss. If it applies to the £82m first, the layer sees £41m, pays £11m, and the insurer keeps £30m. If the layer applies first, it pays £40m, the quota share halves the remaining £42m, and the insurer keeps £21m. Same contracts, same storm, and a £9m difference. (The two arrangements would not cost the same.)
- **Mismatch.** The cover may define an event differently from the policies beneath it, exclude something they include, use another currency, or expire part-way through their term. Lloyd's sets out a long list ([Capital Guidance, §10.3.11.1][lcg]).

**The judgement that matters most** concerns contracts that do not exist yet. Reinsurance contracts often start at different dates through the year, so part of next year's cover may still have to be bought after a loss has happened ([§4.10.7][lcg]). Assuming that it will be available on today's terms, even after a large loss, is a forecast, and usually a convenient one.

**What supervisors expect.** Lloyd's says reinsurance should be expected to reduce volatility and capital, but in general not to be profitable for the buyer ([§9.3.4][lcg]). A model in which reinsurance makes money on average is therefore a warning sign. Where it matters, the model must allow for future cover being dearer or unavailable ([§10.3.11.1][lcg]). A single contract that moves the ultimate SCR by more than 10% needs a second calculation without it ([§10.3.11.4][lcg]). Exhaustion is a real concern: in the PRA's 2022 test it was common for several events to use up the lower layers and require reinstatement, and some were exhausted in full ([feedback, page 29][gist22]).

### 6.4 Reserves

**What can go wrong.** The storm that struck last year is over, but its cost is not known. Claims are still being reported, repaired and argued over, and some injury claims will take a decade. The £100m of reserves in our example is an estimate of all that, and estimates move. A court ruling, a rise in care costs or a newly recognised disease can move many years' claims at once.

**The starting point: the chain ladder.** Most methods grow out of one simple idea, that past claims show how unfinished claims will develop. The next table is a small invented **triangle**, unconnected with the £100m. It shows cumulative payments on claims from three years, in £m.

| Year of claim | After 1 year | After 2 years | After 3 years |
|---|---:|---:|---:|
| First | 50 | 75 | 90 |
| Second | 60 | 90 | ? |
| Third | 56 | ? | ? |

Between the first and second columns, payments grew from 110 to 165, a factor of 1.5. Between the second and third they grew from 75 to 90, a factor of 1.2. Applying these, the second year should finish at 90 × 1.2 = £108.0m and the third at 56 × 1.5 × 1.2 = £100.8m. Taking off what has been paid leaves reserves of 18.0 + 44.8 = £62.8m.

That is a best estimate. Reserve risk is the question of how wrong it may be, and here the horizon of section 2.4 returns.

**To ultimate.** Two tools appear most often in the papers cited here.

- **Mack's formula** keeps the chain ladder and asks how much the factors have varied in the past. From that it derives a standard deviation for the final outcome. It covers both random variation in future payments and the error in estimating the factors ([Mack, 1993][mack]). It gives a standard deviation only, so a curve must be chosen to reach 99.5%.
- **The bootstrap** produces a whole distribution. It measures how far each past payment differed from the fitted pattern, shuffles those differences to make thousands of alternative triangles, and re-estimates the reserves from each. A final step adds random variation to future payments ([Leong, Wang and Chen, section 4][lwc]). It has been a popular choice for capital models ([England, Verrall and Wüthrich, section 1][evw]).

Appendix A gives the formulas. What both methods miss matters more here. They learn from one triangle, and they assume that the future resembles it. Mack closes his paper by saying that his standard errors cannot reflect the possibility that the model itself is wrong, or that future development departs from past experience ([page 224][mack]).

The evidence suggests that this matters. Leong, Wang and Chen tested the bootstrap on US insurers' real triangles. For household business, the final cost exceeded the predicted 90% point about 20% of the time, twice as often as it should have ([section 5.3][lwc]). In most of the other lines tested, too, the method understated the risk.

**Over one year.** The regulatory question is how far the *estimate* may move in twelve months. Go back to the triangle and simulate one next year. Suppose that the second year finishes at £108m, as expected, but the third reaches £96m after two years and not the £84m expected. An actuary re-estimating at that point would again find a second factor of (90 + 108) / (75 + 90) = 1.2, and would now expect the third year to finish at 96 × 1.2 = £115.2m. The estimate has risen by £14.4m. That is the one-year loss in this simulated year. Repeat it thousands of times and the result is a distribution.

This procedure is called **re-reserving**, or the "actuary in the box", because an automatic rule stands in for the actuary. The next table sets it beside the alternatives.

| One-year method | How it works | Main weakness |
|---|---|---|
| Re-reserving | Simulate next year's payments, refit the reserving method, record the change | The rule reacts mechanically, unlike a real actuary in a bad year |
| Merz-Wüthrich | A formula: the one-year counterpart of Mack | Standard deviation only, and tied to a pure chain ladder |
| Emergence factor | Take the simulated ultimate surprise and recognise a fixed share of it | Crude, and the share has to be chosen |
| Perfect foresight | Recognise all of it in the first year | Overstates one-year risk |

The weaknesses are mostly those listed by a UK actuarial working party, whose own tests found no method significantly more accurate than the rest ([draft paper, 2012, section 6.3][giroim]). If re-reserving is built on Mack's assumptions, its standard deviation matches the Merz-Wüthrich formula ([England, Verrall and Wüthrich, section 3.2][evw]). So these are different routes to the same answer, when the assumptions are the same.

The **emergence factor**, $\alpha$, is the easiest to explain:

$$
\text{one-year outcome} = \text{mean} + \alpha \cdot (\text{simulated ultimate} - \text{mean}), \qquad 0 \le \alpha \le 1
$$

Our example has standard deviations of £10m over one year and £15m to ultimate, so its implied $\alpha$ is two-thirds, and £38.6m to ultimate becomes £25.8m over one year (both 99.5% VaR). For comparison, on the triangles used in two of the papers cited here, the one-year standard deviation is 75% and 73% of the ultimate one ([Merz and Wüthrich, Table 4][mw08]; [England, Verrall and Wüthrich, Table 2][evw]). The share may well be higher for property than for liability, where trouble typically takes longer to show ([working party, §6.3.13][giroim]).

**The judgement that matters most** is what to add for things the triangle has never seen. A steady history may mean a steady class. It may equally mean that nothing bad has happened yet.

**What supervisors expect.** Lloyd's says stochastic methods "may break down in extreme percentiles", and must be only one part of the assessment. It is unlikely to accept data from which awkward years have been removed, unless there is substantial evidence that the exposure behind them has gone ([Capital Guidance, §11.3.2][lcg]). Bootstrapping also treats the years of claim as independent, which does not meet Lloyd's requirement that they be positively linked, so it has to be adjusted ([§11.3.5][lcg]). Nor should emergence factors simply copy a payment pattern ([§9.3.1][lcg]). In 2023 the PRA saw a related problem. Some firms' reserve risk charges had fallen as a share of reserves during 2022, a year in which inflation had made reserves less certain ([thematic review letter, page 6][pra23jun]).

### 6.5 Investments and the Economy

**What can go wrong.** Share prices fall, bond yields rise, a borrower defaults, or a currency moves. Even cautious investments matter, because the sums are large beside the capital: £160m of assets against £60m in our example. The economy also reaches the other side of the balance sheet, because inflation raises the cost of claims and interest rates change the value of money owed in the future.

**How it is modelled.** An **economic scenario generator**, or ESG, simulates many possible paths for interest rates, inflation, share prices, credit spreads and exchange rates, all moving together. The links between them may come from a cascade, in which one variable feeds the next, from correlated shocks, or from direct relationships ([Conning, section 1.3][conning]). The asset holdings are then revalued along each path.

One distinction prevents a serious error. **Real-world** scenarios try to give outcomes their true probabilities, and are the right kind for asking how likely a loss is. **Risk-neutral** scenarios are adjusted so that they reproduce today's market prices, and are for valuing things ([chapter 1][conning]). Reading a 1-in-200 loss from risk-neutral scenarios answers a question nobody asked.

**Why claims and assets must share the scenario.** Suppose, in our example, that prices rise 4% more than expected, and bond yields go up by two percentage points with them. Old claims cost £4.0m more, and next year's claims £3.2m more. If the £160m of assets are bonds that lose 3% of their value for each point on yields, they fall by £9.6m. The total is £16.8m, more than a quarter of own funds. (The figures are invented and rounded.) A model that drew claims inflation and bond yields separately would treat this as three small coincidences. It is one event.

There is a partial offset that our example leaves out. On a regulatory balance sheet the reserves are discounted, so higher yields reduce them too. At the end of 2022 the PRA found that this benefit exceeded the allowances that insurers in general had added for claims inflation ([thematic review letter, page 6][pra23jun]). A model needs both effects, and has to keep them apart to show which one is doing the work.

**The judgement that matters most** is often **mean reversion**: whether interest rates or currencies are assumed to drift back towards some normal level. A strong pull back makes the long run look safe. Lloyd's notes that the assumption can significantly affect market risk, and wants it stated, justified and tested ([Capital Guidance, §12.3.8][lcg]).

**What supervisors expect.** Lloyd's accepts a one-year view of market risk in place of the ultimate one, if justified ([§12.3.1][lcg]). It expects large claim payments to reduce the assets available to invest. Economic variables such as inflation should be used consistently for assets and claims, though it adds that such links alone should not be assumed to create enough dependency between the two ([§12.3.11][lcg]).

### 6.6 Reinsurers and Other Debtors

**What can go wrong.** Reinsurance turns the risk of a large claim into the risk that somebody else will not pay it. Brokers, agents and policyholders owe money too, but for syndicates with substantial reinsurance the reinsurers are likely to matter most ([Capital Guidance, §13.4][lcg]).

**How it is modelled.** Three quantities are needed for each debtor: the **exposure**, meaning what it owes when it fails; the **probability of default**; and the **loss given default**, the share that is never recovered. In a simulated year in which the debtor fails,

$$
\text{loss} = \text{exposure at default} \times \text{loss given default}
$$

and in any other year the loss is zero. The exposure is not fixed. It comes from the reinsurance step, so it is largest in the worst years.

Take the £40m recovery of year 20, all owed by one reinsurer. If it fails and half is lost, the insurer loses £20m. Leaving the dispute aside, own funds would have ended that year at £8m instead of £28m. Had the cover been shared equally among four reinsurers, one failure would have cost £5m. Averages hide this. With a 1% chance of default, the expected loss on that £40m is only £0.2m.

**The judgement that matters most** is how far default probabilities should rise in bad years. A windstorm large enough to exhaust our cover will have hit the reinsurer's other clients as well. Using the same 1% in every simulated year assumes that the reinsurer's health has nothing to do with the event that made us need it. If the probability in such years were 5%, the expected loss would be five times as large. More to the point, defaults would now fall in the simulated years that set the capital.

**Disputes** are a different cause with the same effect, and are modelled in the same place. In year 20 a disagreement cost £2m. Lloyd's wants dispute risk to be modelled explicitly, in a way that can be switched off to measure its effect ([§13.4.9][lcg]).

**What supervisors expect.** Lloyd's expects failure rates to rise in stressed years, and the possibility of several failures at once to be considered ([§13.4.2][lcg]). It expects a loss given default of at least 50% ([§13.4][lcg]), no favours for reinsurers in the same group ([§13.4.7][lcg]), and a specific provision where recoveries are concentrated on one reinsurer ([§13.4.3][lcg]). It also warns that one-year results are easily unstable, because default either happens or does not ([§13.3][lcg]).

### 6.7 Operational Risk, Liquidity and Risks That Cut Across

**What can go wrong.** Systems fail, staff make mistakes or commit fraud, a supplier collapses, a regulator imposes a fine. **Operational risk** is the loss from inadequate or failed processes, people and systems, or from outside events ([Capital Guidance, §14.1][lcg]). Its weight varies greatly. It is 2% of the undiversified total in the Lloyd's table. It was 17% for Direct Line's main insurer at the end of 2024 ([solvency report][dlg24], our arithmetic).

**How it is modelled.** Few firms have enough past losses to fit a curve, so most rely on structured judgement. RSA uses scenarios designed by its own experts from its experience and outside data ([section E.3.5][rsa25]). A typical exercise asks how often an event might occur, what it would usually cost, and what it would cost if it went badly. Two cost estimates are enough to fix a curve. An actuarial working party, for example, used a lognormal curve set by a typical and a severe loss ([Operational Risk Working Party, section 5][opd]).

The arithmetic can be checked by hand. Suppose that experts expect a serious systems failure once in ten years, and say that one failure in twenty would cost £15m or more. Then the chance of losing at least £15m in a year is 1/10 × 1/20 = 1/200. The 99.5% loss from that one risk is therefore about £15m, and it rests entirely on two opinions.

**The judgement that matters most** is where to draw the boundary with insurance risk. An underwriter who breaks the rules is an operational loss. Prices that are too low across several classes are premium risk, even if a flawed process caused them. Lloyd's principle is that anything affecting many losses across classes and years belongs with the risk it affects, because treating it as an isolated incident would understate it ([§14.3.1][lcg]).

**What supervisors expect.** Lloyd's rejects an arbitrary loading "no matter how 'prudent'" ([§14.3.1][lcg]). It also expects a link to insurance losses, since controls are more likely to fail in an organisation under strain ([§14.3.4][lcg]).

**Liquidity** is a question of timing. A solvent firm can still run short of cash if it must pay a storm's gross claims before its reinsurers pay their share. In year 20 that gap could have been as much as £40m. At Lloyd's the risk is valued as the cost of borrowing to cover it ([§12.3.7][lcg]). Direct Line considered it and set it at zero, given its holdings of liquid assets ([section E.4][dlg24]). A zero that has been examined is a legitimate answer.

**Risks that cut across** do not fit into any one box. The next table takes three.

| Driver | Where it appears in the model |
|---|---|
| Climate | Weather losses; liability claims against polluters; asset values; the strength of reinsurers |
| Cyber attack | Cyber policies; other policies that never mentioned it; the insurer's own systems |
| Legal and social change | Old reserves and new claims together, in many classes at once |

Giving each its own module would miss the point, which is that one cause hurts several parts of the firm in the same year. The PRA expects firms with internal models to consider climate in their underwriting, reserving, market, credit and operational risks, where material ([SS5/25, paragraph 4.129][ss525]). Cyber has shown how hidden such exposure can be. In a PRA survey published in 2019, firms' estimates of their exposure under some ordinary classes, property and marine among them, ranged from nothing to the full policy limits ([survey letter][pra19cy]). As for legal change, Lloyd's cites the Ogden rate, the official discount rate used to set lump sums for injury victims in the UK ([Capital Guidance, §9.3.8.2][lcg]). A cut in it raises the cost of every such claim still open.

No list is complete. Lloyd's recommends going through the risk register item by item, and explaining any risk that the model leaves out ([§4.6][lcg]).

Each risk now has a distribution of its own. Along the way, almost every section has ended up talking about another one: reinsurers fail after storms, inflation hits claims and bonds together, controls break down under pressure. The Lloyd's table took off £29bn on the strength of such relationships, or their absence. Part 7 asks how they are modelled, and how anyone knows that they are right.

## Part 7. Putting the Risks Together

*If every risk has been measured correctly on its own, what can still be wrong with the total?*

Quite a lot. Part 6 gave each risk a distribution. A capital requirement needs one more thing, which is a view of which bad outcomes arrive together. This part first shows, with the twenty years, how much depends on that view when nothing else changes. It then describes three ways of expressing it in a model, where in the model it belongs, and which checks can catch a poor one. It ends by reading the capital figure off the combined result and dividing it between the risks that caused it.

### 7.1 Same Risks, Different Capital

Take the two columns of losses in section 1.2 and cut the page down the middle. Property keeps its twenty figures and liability keeps its twenty. All we change is which liability figure sits beside which property figure. Neither line has become any riskier. Its average, its spread and its worst year are what they always were.

The table shows what happens to the total. Every figure is at the teaching level (90% TVaR, less the £90m of premium), and the average total loss is £80.5m in every row.

| How the two columns are paired | Total TVaR (£m) | Required capital (£m) | Worst year's total loss (£m) |
|---|---:|---:|---:|
| Worst property year with best liability year, and so on | 110.0 | 20.0 | 110 |
| Shuffled at random (average of many shuffles) | 124.0 | 34.0 | |
| As in section 1.2 | 129.5 | 39.5 | 138 |
| The two worst figures swapped into the same year, the rest unchanged | 138.0 | 48.0 | 170 |
| Worst with worst, second worst with second worst, and so on | 147.5 | 57.5 | 170 |

Required capital nearly trebles from top to bottom. The last row is a limit: £147.5m is what the lines need separately (section 2.2), so all £18.0m of diversification has gone. (The £57.5m has no connection with the similar £57.3m of section 2.3, which is at a different level.)

The fourth row answers a question left open in Part 1. Exchange the liability figures of years 18 and 20, so that the £80m liability year falls in the same year as the £90m property year. That one swap adds £8.5m to required capital. It also creates a year in which the insurer loses £80m after premium, against own funds of £60m. In the original table it survived every future. Now there is one that ruins it, and no figure in either column has changed.

VaR hardly notices. At 90% it is £106m in the original table and £108m when worst is paired with worst. For the single swap it *falls*, to £102m, because two bad years have been merged into one and the 18th smallest total is now a milder one. A reader watching only that number would conclude that the insurer had become safer.

So the way risks are combined can matter as much as the size of any of them, and a result cannot be judged until the pairing behind it is known. That would be easier if the pairing could be observed. But a firm with twenty years of real data would probably have no year that was among the worst two for both lines, whether or not such a year was possible.

### 7.2 Three Ways to Link Risks

There are three main tools. They are listed here in order of how much they explain.

**1. A correlation matrix.** Section 3.2 met the simplest approach. Measure each risk alone, give every pair a correlation $\rho$, and combine the results with the square-root rule. Nothing needs to be simulated, and anyone can check the arithmetic. The cost is that each pair of risks is reduced to one number, and that number describes the whole range of outcomes, not the bad end.

The twenty years show how misleading that can be. In the original table the correlation between property and liability is 0.19. Now put the £80m liability year beside the £90m property year, and pair all the others the opposite way, worst with best. The correlation *falls*, to 0.15, because nineteen of the years now offset each other. TVaR is almost unchanged at £130.0m. Yet the worst year now costs £170m and ruins the insurer. Judged by correlation, this is the safer arrangement.

Embrechts, McNeil and Straumann made the general point in a paper of 1998. Knowing each risk's distribution and the correlations between them does not settle how the risks behave together, except within a special family that includes the normal distribution. They plot two sets of 1,000 simulated losses with identical distributions for each risk and the same correlation, 0.7. In one set, 9 losses on the first risk went beyond the 1-in-100 level, and 3 of them came with a loss just as extreme on the second. In the other set it was 12 out of 16 ([section 5][ems]).

There is a practical burden as well. Twenty classes make 190 pairs, far too many to estimate one by one, so pairs are often sorted into bands such as low, medium and high ([Lloyd's validation guidance, §4.2][lval]). Judgements made pair by pair can also be impossible as a whole. (If A moves closely with B, and B with C, then A and C cannot be opposites.) Software may repair such a matrix by adjusting it, and the correlations that come out can be weaker than those that went in ([same section][lval]).

**2. A copula.** A **copula** separates two questions that a single formula mixes up: how bad each risk can be, and how the *ranks* of their outcomes go together. It is a recipe for pairing up simulations, which is exactly what we did by hand in section 7.1. Any set of distributions can be used with any copula.

The simplest kind is the **Gaussian** copula. For each simulated year, draw a pair of standard normal values $Z_1$ and $Z_2$ with correlation $\rho$. Turn each into a percentile, using the standard normal distribution function $\Phi$, and read off each risk's loss at that percentile:

$$
X_1 = \mathrm{VaR}_{\Phi(Z_1)}(X_1), \qquad X_2 = \mathrm{VaR}_{\Phi(Z_2)}(X_2)
$$

If $\Phi(Z_1)$ is 0.98, risk 1 suffers its 1-in-50 loss in that simulated year. The **t copula** works in the same way, but adds a second random draw, shared by both risks, that occasionally magnifies everything. A setting called the degrees of freedom controls how often. The lower it is, the more often extremes coincide. (Both are standard constructions: McNeil, Frey and Embrechts, *Quantitative Risk Management*, revised edition, Princeton University Press, 2015, ISBN 978-0-691-16627-8.)

The difference shows mainly in the tail. Suppose that two risks have a correlation parameter of 0.5, and ask how often both exceed their own 1-in-100 loss in the same year.

| How the two risks are linked | Chance that both exceed 1 in 100 | If one does, chance that the other does too |
|---|---:|---:|
| Independent | 1 in 10,000 | 1% |
| Gaussian copula, 0.5 | About 1 in 770 | 13% |
| t copula, 0.5, with 5 degrees of freedom | About 1 in 385 | 26% |
| Always move together | 1 in 100 | 100% |

(The middle rows are in [Katrakis and others, section 3.7][kzm], a working party report from the life sector. We recomputed them.) The two copulas have the same correlation parameter, and one produces joint disasters twice as often.

**Tail dependence** measures what is left of the last column as the losses become ever more extreme:

$$
\lambda_U = \lim_{p \to 1} \Pr\left(X_2 > \mathrm{VaR}_p(X_2) \mid X_1 > \mathrm{VaR}_p(X_1)\right)
$$

For the t copula in the table it is 0.21. For a Gaussian copula it is zero whatever the correlation, provided that this is below 1. In the words of the same 1998 paper, "if we go far enough into the tail, extreme events appear to occur independently" ([section 4.4][ems]). A model built this way assumes that its diversification gets better as conditions get worse.

This has consequences for anyone testing one. Lloyd's reports that many of its agents once relied on Gaussian copulas and tested them by changing the correlations, which barely moved the 99.5% result. It suggests trying a different structure instead ([validation guidance, §4.2][lval]). If a copula without tail dependence is kept, Lloyd's expects drivers to be added or the correlations raised to compensate ([Capital Guidance, §15.4.1][lcg]). The t copula is not a complete answer either, because one setting for the degrees of freedom has to serve every pair of risks, and fitted values for different pairs can vary widely ([section 3.5.5][kzm]).

**3. Shared drivers.** The third approach asks *why* two risks would go wrong together, and puts the reason in the model. A driver is a variable, such as inflation or the state of the insurance market, that is simulated once for each year and affects every risk exposed to it. The dependence is then a result and not an input.

The arithmetic for a simple case is short. Suppose that two classes each have a standard deviation of 20% of expected claims from their own causes, and that unexpected inflation adds a shared shock with a standard deviation of 10%. The variances add, so the correlation between the classes is $0.1^2 / (0.2^2 + 0.1^2) = 0.2$. Nobody chose 0.2. It follows from two statements about the world that an underwriter or an economist can argue with. Double the inflation shock and the correlation becomes 0.5.

Lloyd's warns against a tempting shortcut, which is to allow for inflation by making each class a little more volatile. Volatility that belongs to separate classes averages out between them. A shared shock does not ([Capital Guidance, §8.6.1][lcg]).

Three kinds of driver are typical: catastrophe events that strike several classes, inflation from the economic scenario generator, and trends such as legal change ([§15.4.1][lcg]). A further device is the **trigger**, a step change set off by something else in the same simulated year, such as higher reinsurer default rates after a catastrophe. Section 6.6 needed one.

Drivers have their own weakness, which is that only named causes are included. A model built from drivers alone may show too little dependence, unless the drivers are themselves linked ([same section][lcg]). Something has to stand in for the causes that nobody thought of.

**In practice** most Lloyd's managing agents combine the two, with drivers for the large known causes and copulas or correlations for the rest ([§15.4.1][lcg]). A group of UK actuaries reported in November 2025 that statistical correlation is still the commonest method in the market, but that hybrids have been increasing over the past five years. It found drivers easier to explain, particularly to boards, and expensive to introduce ([presentation, slides 15 to 21][a7]). The consultancy LCP describes good practice in similar terms, and adds a useful aim: include enough drivers that the choice of copula matters less ([2025 survey, page 20][lcp25]).

### 7.3 Where Links Belong, and How to Check Them

Links are needed at several levels, for different reasons. The next table lists them. The arrangement is ours.

| Level | Example of a common cause | What goes wrong without it |
|---|---|---|
| Within a class | A weak price raises both small and large claims | The class looks steadier than it is |
| Between classes | One underwriting cycle, one storm, one court ruling | Capital falls with every class that is added |
| Between years of claims | Inflation, or a reserving method that errs the same way every year | Old errors appear to cancel out |
| New business and old reserves | The claims trend that spoils the reserves also spoils next year's prices | The two largest insurance risks diversify too well |
| Between types of risk | A catastrophe that also weakens reinsurers | Recoveries are most reliable when most needed |

UK rules let a model take credit for diversification only if the firm's system for measuring it is adequate. It must identify the key variables that drive dependencies, and allow for "any lack of diversification under extreme scenarios" ([Internal Models 11.8 and 11.9][im]). Lloyd's goes further for its syndicates. Every pair of classes, and all years, must be positively linked. It sets no minimum, but says that very low values will be challenged ([Capital Guidance, §9.3.9][lcg]). It will not expect to see negative correlations chosen by judgement ([§15.4.2][lcg]).

How would anyone know that the links are strong enough? Lloyd's applies two simple checks to its syndicates' models.

**Joint exceedance** counts how often two risks both pass the same percentile. The count is compared with two limits. If the risks were independent, both would pass their 90% points in 1% of years; if they always moved together, in 10%. Lloyd's expects a model's output to lie between the two at every level ([Appendix E][lcg]).

**The sum-of-squares test** compares the total with what zero correlation would give, using the square-root rule. For a total $X = X_1 + X_2$, the model passes at level $p$ if

$$
\mathrm{VaR}_p(X) \ge \mathrm{E}[X] + \sqrt{\left(\mathrm{VaR}_p(X_1) - \mathrm{E}[X_1]\right)^2 + \left(\mathrm{VaR}_p(X_2) - \mathrm{E}[X_2]\right)^2}
$$

([Appendix D][lcg]). Try both on the twenty years at 90%.

- **Sum of squares.** Property's VaR is £58m, which is £12.05m above its average. Liability's is £50m, or £15.45m above. The floor is therefore 80.5 + 19.6 = £100.1m. The table's VaR is £106m, so it passes.
- **Joint exceedance.** The two years beyond property's 90% point are 19 and 20. For liability they are 14 and 18. No year is in both pairs, so the joint frequency is zero, which is below even the limit for independence.

One test says pass and the other says fail, and neither tells us much. With twenty years, independence implies 0.2 joint years on average, and two independent risks would show none about 80% of the time. A real model has far more simulations and does not suffer from this. Its difficulty is different. The tests measure what the model assumes, not whether the assumption is true.

Each test also has a specific blind spot. Joint exceedance ignores how large the two risks are, so a high score between a large risk and a trivial one means little. The sum-of-squares test is exact only for normal distributions. In Lloyd's own illustration it is badly wrong at some percentiles when both risks resemble catastrophe losses. Lloyd's calls it a "low minimum test", and says that passing does not show the diversification to be appropriate ([Appendix D][lcg]).

A third check avoids the normal assumption: shuffle the model's own simulations and compare. Section 7.1 did that. Random pairing gives an average TVaR of £124.0m against the table's £129.5m, so the table contains some dependence. But about one shuffle in five does as well by luck. For a real model, the better questions are about causes. Which events make both risks bad? Are they in the model? Does the total move sensibly when each driver is switched off? Section 9.4 returns to these.

### 7.4 Back to a Number, and to Its Parts

Once every simulated year holds all its risks together, the capital figure is easy to read. For each year, find the change in own funds. Rank the years from best to worst. With 100,000 simulations, the 99.5% VaR is the loss at rank 99,500, and 500 years are worse.

Dividing that figure between the risks is harder. The obvious method is to open the simulated year that sits exactly at the VaR and see what caused it. Section 4.3 listed this as co-VaR, and warned that it is unstable. Our table shows why. At 90% the VaR is year 19, in which property caused 66% of the loss. One place down the ranking is year 14, where property caused 46%. One place up is year 20, where it caused 74%. The firm is the same in all three. The answer depends on which year happened to land on the line.

The remedy is to average over a band of simulations on either side. Over years 14, 19 and 20, property averages £69.0m and liability £40.7m, or 63% and 37%. Scaled to the VaR of £106m, the shares are £66.7m and £39.3m. Lloyd's calls this **spread VaR**, and requires it when syndicates report how their capital divides between risks. With 100,000 simulations the default band is the 88 ranked from 99,457 to 99,544 ([Capital Guidance, Appendix C][lcg]). Section 8.4 explains where those two numbers come from.

Contributions found in this way can look very different from the stand-alone figures. In Lloyd's own worked illustration (invented, and on an ultimate basis), market risk needs £26.9m by itself and contributes £2.3m to the total. Insurance risk needs £147.7m and contributes £145.1m ([same appendix][lcg]). In the simulated years that set this firm's capital, insurance has gone wrong and the markets have had a fairly ordinary year.

That is a real finding if the link between insurance and markets is right. If the link is too weak, it is the error itself, neatly presented. A contribution report is therefore one of the best places to look for a dependency problem. A risk that contributes almost nothing is either well diversified or badly connected *(our inference)*.

Every tool in this part needed a number that somebody had to supply: a correlation, a setting for the degrees of freedom, the size of an inflation shock. So did every model in Part 6. Part 8 asks where such numbers come from, and how wrong they might be.

## Part 8. Choosing the Inputs, and Knowing How Wrong They Might Be

*Where do the numbers inside a model come from, and how far should we trust the figure that comes out?*

A capital figure is usually quoted as a single number, which hides three different kinds of uncertainty. The values fed into the curves may be wrong (**parameter uncertainty**). The curves, or the structure around them, may be the wrong ones (**model uncertainty**). And a finite number of simulations gives a slightly different answer each time (**simulation error**). This part first follows one input from raw data to a chosen value, then looks at the judgement involved, and then takes the three kinds in turn. In our example, the one that is easiest to measure turns out to matter least.

### 8.1 From Data to a Chosen Parameter

Section 2.4 said "suppose the one-year change has a standard deviation of £10m", and went on to a 99.5% VaR of £25.8m. Real models cannot suppose. Here is an invented account of how our insurer might have arrived at that £10m for its £100m of reserves. Each figure in the last column is the standard deviation times 2.576, at 99.5% VaR over one year.

| Step | What happened | Standard deviation (£m) | 99.5% VaR (£m) |
|---|---|---:|---:|
| Clean | Claims data checked. One bad year left out, because a systems change had distorted it | | |
| Fit | A one-year method is applied to what remains | 7.5 | 19.3 |
| Restore | Nobody can show that such a year could not recur, so it goes back in | 9.0 | 23.2 |
| Benchmark | Similar portfolios suggest between 8 and 12. No change | 9.0 | 23.2 |
| Challenge | The claims team points out that the history contains no adverse court ruling on injury claims. They judge that one would cost £20m, with a 1-in-20 chance in any year | 10.0 | 25.8 |
| Select and record | The value, the reasons and the names are written down | 10.0 | 25.8 |
| Test | The model is run with other plausible values (section 8.2) | | |

The challenge step can be checked by hand. A cost of £20m with a probability of 0.05 has a variance of 20² × 0.05 × 0.95 = 19. Added to 9.0² = 81, that makes 100, and the square root is 10. (We assume that the £100m best estimate already includes the ruling's average cost of £1m.)

A quarter of the final requirement, £6.5m out of £25.8m, was added after the statistics had finished. That is not a sign of poor practice. The fitted figure answered a narrower question, namely how much these claims have moved in the years that we chose to look at.

Two of the steps correspond to things that Lloyd's asks for. If awkward data are removed, the firm must either allow for what was lost or show that it could not happen again. And events that are possible but absent from the record need an explicit allowance. They are known as **ENIDs**, for events not in data. A flat percentage added without justification is not accepted ([Capital Guidance, §8.6][lcg]). In our example the £20m and the 1 in 20 can at least be argued with, which "plus ten per cent" cannot.

### 8.2 Expert Judgement

The 1-in-20 ruling came from a conversation, not a calculation. Most models contain many such inputs, and they gather where data are thinnest: in the tail, in new classes and in the links between risks. In those places the judgement does not adjust the answer. It is the answer.

Lloyd's defines expert judgement broadly, as any decision that affects the choice of data, parameters or method ([Capital Guidance, §8.5][lcg]). On that definition, leaving out the bad year was a judgement too, and so was using a normal curve. Many are never noticed as such. A 2016 paper by a group of UK actuaries observed that there had often been a lack of transparency about judgements that could have a very significant effect on results ([abstract][expert]).

What makes a judgement usable? Three things recur in the guidance.

- **A named owner.** Somebody identifiable made it, with a stated reason and a stated qualification for doing so.
- **Alternatives.** UK actuarial standards require practitioners exercising material judgement to consider credible alternatives ([TAS 100, P2.2][tas100]). Lloyd's says it is useful to show, for the key judgements, what a range of them would do to capital ([validation guidance, §2.11.1][lval]).
- **Evidence that would prove it wrong.** Lloyd's says that a judgement which fills a material gap in the data must be **falsifiable**: it must be possible to say in advance what would show it to be false ([§8.5][lcg]).

The next table is a record of our invented judgement that would meet all three.

| Item | Entry |
|---|---|
| Judgement | 1-in-20 chance each year of a court ruling that adds £20m to the reserves |
| Owner and date | Head of claims, 14 October 2026; challenged by the reserving actuary |
| Why it is needed | No such ruling in the claims history, but two have been narrowly avoided |
| Effect of alternatives, 99.5% VaR | 1 in 40: £24.5m. 1 in 20: £25.8m. 1 in 10: £27.9m |
| What would show it to be wrong | Two such rulings within ten years, for which the chance would be only about 1 in 12 if the judgement were right |
| Next review | In twelve months, or after any relevant appeal judgment |

The fourth row is the most useful one. It tells the board that halving or doubling the probability moves the requirement by about £1m or £2m, so this is not the assumption to lose sleep over. The same exercise on the correlation between underwriting and reserves, in section 3.2, moved the combined requirement by £20m between its two extremes.

Judgement is also where a model is easiest to bend. Lloyd's warns of "conscious or subconscious biases" ([§8.5][lcg]). TAS 100 asks actuaries to consider whether assumptions "contain adjustments to reflect a desired outcome" ([A4.1][tas100]). Nor may a firm defend one weak assumption by pointing to caution somewhere else, because Lloyd's assesses each component by itself ([§8.7][lcg]). The most tempting assumption of all is next year's profit, and section 10.1 is about that one.

### 8.3 Parameter and Model Uncertainty

Even if a curve has the right shape, its parameters are estimates. Let $\theta$ stand for the parameters. The variance of a loss $X$ then has two parts:

$$
\mathrm{Var}(X) = \mathrm{E}\left[\mathrm{Var}(X \mid \theta)\right] + \mathrm{Var}\left(\mathrm{E}[X \mid \theta]\right)
$$

The first is **process** variance, the luck that would remain if we knew the parameters exactly. The second is **parameter** variance, from not knowing them. They behave differently. Writing more policies averages out the first. It does nothing for the second, because if the assumed average is too low, it is too low for every policy.

Take the fitted curve of section 2.3, a lognormal with a mean of £80.5m and a coefficient of variation of 25%. Its standard deviation is £20.1m, and its 99.5% VaR is £147.3m. Now admit that the mean itself is uncertain, with a standard deviation of 10%, or £8.05m. The total standard deviation becomes √(20.1² + 8.05²) = £21.7m, which looks like a small change. But if the curve stays lognormal, the 99.5% VaR rises to £153.7m, and the requirement after premium goes from £57.3m to £63.7m. That is more than own funds of £60m. In a simulation the same effect comes from drawing twice: first a set of parameters, then a loss from the curve they define.

**What happens if this is ignored?** Gerrard and Tsanakas worked out the answer exactly for several common curves. Suppose that a firm fits a normal or lognormal curve to its past years, reads off the 99.5% point, and holds that much. It intends to fail once in 200 years. The next table gives the failure rate to expect, on average over many such firms, even though the shape of the curve is correct ([Table I][gt11]).

| Years of data | Actual chance of failure | Roughly |
|---:|---:|---|
| 10 | 2.24% | 1 in 45 |
| 20 | 1.21% | 1 in 83 |
| 100 | 0.61% | 1 in 164 |
| Unlimited | 0.50% | 1 in 200 |

With twenty years of data, a firm that believes it is protected against a 1-in-200 loss is protected against something nearer 1 in 80. The reason is that estimates that come out too low do more harm than equal errors on the high side do good. The authors give two remedies: aim at a stricter level when data are short, or use a wider curve that allows for the uncertainty ([same paper][gt11]). Lloyd's accepts either an explicit allowance or a value chosen towards the higher end of the plausible range ([§8.6][lcg]).

Real histories are worse than this suggests, because years are not independent. If inflation or a soft market affects several years together, they resemble each other more than they should, and the spread looks too small. Lloyd's offers a rule of thumb: a correlation of 10% between data points hides about 5% of the true standard deviation, and one of 50% hides about 30% ([§8.6.1][lcg]).

**Model uncertainty** is harder, since there is no list of all the curves we might have used. Section 2.3 gave one example: a normal curve and a lognormal curve with the same mean and spread are £15m apart at 99.5%. Section 8.1 contains another. It allowed for the court ruling by widening a normal curve. Suppose instead that the model keeps the ruling as a separate event, which costs £20m in one simulated year out of twenty and nothing in the rest. The standard deviation is £10m either way. The 99.5% VaR is £30.7m, not £25.8m. That gap of about £5m comes from a modelling choice that nobody in our invented account noticed making.

There is no formula for this. What can be done is to try the alternatives that a reasonable critic would propose, and to report the spread of answers as well as the chosen one *(our inference)*.

### 8.4 Simulation Error

The last kind of uncertainty is created by the computer, and is the only one that more computing can reduce.

Our table shows it at its worst. Reduce the liability loss in year 18 by £20m, from £80m to £60m, and leave everything else alone. The 90% TVaR falls from £129.5m to £119.5m, and required capital (at the teaching level) from £39.5m to £29.5m. One draw in twenty has moved the answer by a quarter. The 90% VaR stays at £106m, since year 18 is still beyond it. TVaR sees the change and VaR does not, which is the same difference as in section 2.2, here working against TVaR.

With more simulations the problem shrinks, but slowly. As a rule the error falls with the square root of the number of simulations, so ten times the accuracy needs a hundred times the work (Glasserman, *Monte Carlo Methods in Financial Engineering*, Springer, 2003, ISBN 978-0-387-21617-1). In a 2024 survey of UK general insurers and Lloyd's firms, 73% used between 50,000 and 200,000 simulations for their final capital figure, and 25% used 200,000 or more ([Grant Thornton][gt24]).

The size of the error can be stated without knowing anything about the curve. Imagine that the model could be run for ever, so that its true 99.5% point were known. In a run of $n$ simulations, the number falling below that point varies around $np$ by chance, like the number of heads in $n$ tosses of an unfair coin. So the true value lies, with 95% confidence, between two ranked results, close to

$$
np \pm 1.96\sqrt{np(1-p)}
$$

For 100,000 simulations and $p = 0.995$ these are ranks 99,457 and 99,544. This is the band that Lloyd's uses for spread VaR ([Capital Guidance, Appendix C][lcg]), and section 7.4 averaged over it. On our lognormal curve it corresponds to losses between £146.2m and £148.4m. With 10,000 simulations the ranks are 9,937 and 9,964, and the losses run from £144.3m to £151.4m.

We can now put the three kinds side by side. Every figure in the table is a 99.5% VaR for the example's underwriting loss, where our chosen value is £147.3m.

| Kind of uncertainty | How it was measured | Range (£m) |
|---|---|---:|
| Simulation error | 95% confidence range with 100,000 simulations | 146.2 to 148.4 |
| Model | Normal or lognormal, with the same mean and spread | 132.3 to 147.3 |
| Parameter | Right curve, fitted to only twenty observed years: 95% of such fits | 116 to 181 |

(The last range is our own simulation, with each curve fitted by maximum likelihood. The three are measured in different ways, so compare their order of size and not their exact widths.) Simulation error is about £2m wide. The other two are many times wider, and the headline figure usually says nothing about either.

Simulation error still deserves care, for two reasons. It makes results jump between runs, so that a real change in the business cannot be told from noise. And the split of capital between risks is less stable than the total, as section 7.4 showed. The usual remedies are more simulations, averaging over a band, and running the model from several random **seeds**, the starting values that make a run repeatable. Lloyd's sets no minimum number of simulations. It expects firms that run several seeds to choose from the middle of the results or to pool them, and to show how the choice was made ([§8.8][lcg]). Otherwise the seed becomes one more judgement that can be bent. It also suggests an occasional deeper test, for example with ten seeds, and with 250,000 simulations in place of 100,000 ([validation guidance, §3.4][lval]).

A figure of £147.3m, then, is precise to about £1m as a piece of arithmetic, and uncertain by tens of millions as a statement about the world. Neither more computing power nor a better formula closes that gap. What is left is to decide who is responsible for the choices, who is allowed to challenge them, and what tests they must survive. That is the work of Part 9.

## Part 9. Keeping a Model Credible

*Who keeps a model honest, what tests must it survive, and what happens when it changes?*

Part 8 ended with a figure that was exact as arithmetic and uncertain by tens of millions as a statement about the world. Nobody can remove that uncertainty. What a firm can do is show that the choices behind the figure were made by people entitled to make them, challenged by people free to disagree, and tested in ways that could have gone badly. That is most of the work of running a model, and most of the ways to go wrong lie there too *(our inference)*. This part follows the yearly cycle, the people and the tests, then the permission that depends on them and the board that has to act on the result. It ends with the software that all of them rely on.

### 9.1 A Year in the Life

A capital model is never finished. It is fed, run, challenged and changed on a cycle that repeats every year. The diagram shows a typical one for a Lloyd's syndicate. The Lloyd's dates are fixed points for 2027 capital; the rest is our outline, and firms differ.

```mermaid
flowchart LR
    A["<b>January to March</b><br/>Year-end balance sheet<br/>Notice of major model changes<br/>March re-assessment"]
    B["<b>April to June</b><br/>Review of parameters<br/>Changes to method, tested early"]
    C["<b>July to October</b><br/>Business plan fed in, final runs<br/>Board sign-off<br/>Submissions in September and October"]
    D["<b>October to December</b><br/>Questions from Lloyd's<br/>Findings turned into<br/>next year's work"]
    A --> B --> C --> D
    D --> A
```

The busiest point is the autumn. A syndicate sends in its business plan and, a few days later, its capital figures. The figures do not travel alone. Lloyd's wants a description of the method, an explanation of what has moved since last time, a list of model changes, and answers on whatever it has chosen as that year's focus. A validation report and a signed attestation follow one week later ([2027 instructions, §3.1][lcr27]). Appendix C gives the dates.

What happens next depends on the syndicate. Lloyd's sorts submissions into a light review, called Fast Track, and a more detailed one, called Targeted. Capital that has fallen relative to exposure can move a syndicate into the second group, and so can a poor record of meeting its planned loss ratios ([§4.1][lcr27]). If Lloyd's is not satisfied it can add a **loading**, extra capital that stays until the doubt is resolved ([Capital Guidance, §6.1][lcg]).

A company outside Lloyd's has more freedom over its timetable. Its fixed points are the year end and the regulatory reports that follow, which include the yearly explanation of why the SCR changed (section 3.1). Few firms run the model only then. In a 2024 survey, 48% of those using an internal model for regulatory capital ran it twice a year and 30% every quarter ([Grant Thornton, page 15][gt24]).

The order of the cycle creates its own risk. Validation comes last, so every delay upstream is taken out of its time. In a 2025 survey, 59% of firms named tight timescales among their biggest validation challenges, and the same share named a lack of resources ([LCP, page 11][lcp25]). Lloyd's points to the remedy: test most parts during the year on earlier versions, then show that the conclusions still hold for the final one ([validation guidance, §2.10][lval]).

### 9.2 People, Effort and Software

How big a team does this take? Public evidence is thin. The best source we found is the 2024 Grant Thornton survey, whose respondents chose to take part. More than half were insurance companies, about two-fifths were Lloyd's firms, and nearly half had net premium above £1bn. Read the figures as a picture of larger firms with models already running. They say nothing about what it takes to build one.

| Size of capital modelling team | Share of respondents |
|---|---:|
| 1 to 2 people | 10% |
| 3 to 5 | 43% |
| 6 to 10 | 26% |
| 11 to 15 | 10% |
| More than 15 | 12% |

The same survey asked how the time was spent. The next table gives the average for each activity, in employee-years. We take the period to be one year, although the report does not say so.

| Activity | Average employee-years, 2024 | Average, 2022 |
|---|---:|---:|
| Choosing parameters | 1.76 | 1.14 |
| Reporting and communication | 1.67 | 1.08 |
| Development and model change | 1.59 | 1.13 |
| Preparing data | 1.25 | 0.75 |
| Documentation | 0.99 | 0.60 |
| **Total (our sum)** | **7.26** | **4.70** |

*Source for both tables: [Grant Thornton, pages 13 and 14][gt24].*

Reporting and documentation together take 2.66 employee-years, half as much again as choosing the parameters. Explaining the model costs more than calibrating it. Do not read too much into the rise since 2022, because the 2024 respondents were larger firms on average. Validation comes on top: 41% said that their capital teams spent more than one employee-year on it annually ([page 6][gt24]).

A second survey, by LCP in July 2025, covers validation and is also self-selected. It found that 63% of firms used the wider capital team for some of this work, 55% the risk function, 43% outside firms and 33% a dedicated team. Reporting was again the heaviest task, named by 63%. Only 18% used automation or other advanced tools ([pages 6, 10 and 12][lcp25]).

On software, 33% of the 2024 respondents used Igloo, 26% Tyche and 24% ReMetrica, all of them commercial simulation platforms. Spreadsheets with add-ins accounted for 9%, and R for 2% ([Grant Thornton, page 11][gt24]). Section 9.7 describes these products. The platform matters less than it seems, because the parts that take the time are mostly outside it *(our inference)*. It is still hard to leave. Lloyd's treats a change of software platform as a major model change, and says that firms may have to keep two versions running while a major change is under review ([Model Change Guidance, §2.3, §4.4 and §4.7][lmcg]).

We found no reliable public figure for the cost of a new build, and only an old one for how long it takes. A UK actuarial working party reported in 2012 that a 2007 briefing from the Financial Services Authority, the regulator of the day, spoke of five years to design, build and embed a model for the ICAS regime of section 1.5. That period covers far more than the build. In the working party's year-by-year table the capital team builds a first model in year 1, and the later years go on a dedicated platform, calibration and wider use ([draft paper, §3.4.3][giroim]). We have not seen the briefing itself. Two more recent facts give a sense of scale. A legal guide says that the approval process alone is likely to take up to a year, with submissions typically running to thousands of pages ([Skadden, chapter 9, section 4][skad9]). And Lloyd's, which says that an internal model "needs longer timeframes and significant resource to build", usually gives a new syndicate three years of account to have one approved ([New Syndicate Guidance, June 2026, section 2][lnsg]).

### 9.3 Who Answers for It

The danger that all this is meant to control has a name. **Model risk** is the risk that a model is wrongly built, or rests on assumptions that cannot be rigorously justified or do not hold in the case at hand ([TAS 100, glossary][tas100]). A group of actuaries who studied the subject put it more simply: a model may contain errors, or it may be used for something it does not suit ([Model Risk Working Party, 1.1.4][blackbox]). The second kind can happen to a perfect model.

Responsibility is spread across several people, on purpose. The next table sets out who answers for what.

| Who | What they answer for | Source |
|---|---|---|
| The board | Approves the application for permission and for major changes; must understand the structure, scope, limits, diversification and main judgements | [Internal Models 7.1 and 10.8][im] |
| A named senior manager, usually the Chief Risk Officer | Attests in writing each year that the model meets the requirements, or that there is a credible plan where it does not | [SS1/24, 2.10][ss124] |
| Those who build and run it | The method, the parameters and the working record | Our summary |
| The validators | Independent testing, free from influence by those who build and run it | [Internal Models 14.2][im] |
| Actuaries, individually | The quality and honesty of their own work | [TAS 100][tas100], [TAS 200][tas200] |

The attestation changes behaviour because it carries a name. An internal model stops being something "the actuaries" have, and becomes something one executive has personally vouched for. At Lloyd's there are two signatures in the chain. The validator makes a set of statements, among them that the testing was independent and that every material risk was covered, and the board signs them off. The senior manager's attestation draws on those statements ([validation guidance, §1.4 and §2.2][lval]).

Independence is the part most easily lost. Lloyd's says that the risk management function must be responsible for validation ([§2.3][lval]). It does not demand that validators have no connection with the modellers. The modelling team may run tests, provided that somebody independent reviews them and has a proper say in what counts as a pass. It also warns that independence wears away: a reviewer who proposed a change last year may be a less neutral judge of it this year ([§2.4][lval]).

Where the modellers sit in the firm matters for the same reason. In the 2024 survey, 52% of capital teams reported to the actuarial function, 24% to finance and 14% to risk management ([Grant Thornton, page 13][gt24]). A team that reports to finance is close to the plan and its data, and also close to the people who would like the requirement to be lower *(our inference)*. No structure is free of such pulls. What matters is that somebody outside the chain can stop the figure, or at least make the objection reach the board.

Actuaries carry a further, personal duty. The UK's actuarial standards bind members of the Institute and Faculty of Actuaries who do this work, whoever employs them, and others are encouraged to follow them ([TAS 100, 1.6][tas100]). Members must understand the models they use, including the limits. Their reports should point out any material inconsistency between the assumptions used here and those used elsewhere in the same firm ([TAS 100, P5.1][tas100]; [TAS 200, P1.4][tas200]). If the capital model expects better claims experience than the reserving team does, that has to be said.

Banks have a [formal PRA statement][ss123] on managing model risk. Insurers do not, but in 2023 a PRA director told them to consider how far the banks' principles applied to them ([Khan, 2023][khan23]).

### 9.4 Validation: Trying to Prove It Wrong

**Validation** is the regular, independent attempt to find out whether the model deserves to be believed. It differs from justification, which shows that the chosen methods and assumptions are adequate. Validation reviews the model's specification, its results against experience, and its performance over time ([SS17/16, 7.1 to 7.5][ss1716]). Put simply, one explains why an assumption is reasonable, and the other asks what would show that it is not *(our inference)*. UK rules require a regular cycle of it, with tests against experience, of stability and sensitivity, and of the data, and stress tests that include a reverse one ([Internal Models 14.1][im]). Lloyd's wants a full cycle every year, and every component examined in detail at least once in three ([validation guidance, §2.8][lval]).

The tests are easier to follow by the question each answers. The last column matters as much as the others.

| Question | Main tests | What they cannot show |
|---|---|---|
| Does it match experience? | Back-testing | Whether the far tail is right |
| Does it respond sensibly? | Sensitivity tests; switching parts off | Whether the starting value is right |
| Is it stable? | New seeds, more simulations | Anything about the assumptions |
| Does it contain the disasters we can imagine? | Scenarios, reverse stress tests | The ones we cannot |
| Why did the number move? | Analysis of change, drift measures | Whether last year's number was right |

**Does it match experience?** **Back-testing** compares what the model said with what happened. Suppose that our insurer has twenty years of real results. The model's 1-in-10 loss should have been passed about twice. Say that we fail the model if it was passed five times or more. A correct model would fail by bad luck only 4% of the time. But if such losses really came once in five years, the test would catch the error only 37% of the time. That is a weak test, yet still useful, and it covers the part of the distribution that risk appetite depends on (section 4.1).

At 1 in 200 the method has nothing to say. A correct model would show no breach in twenty years 90% of the time. A model whose "1 in 200" was really 1 in 100 would show none 82% of the time. An empty record is what both predict. (These figures are ours, and treat years as independent.) Lloyd's therefore wants more than a count. It asks validators to look for patterns in the return periods of past years even when the formal test passes, and it refuses to let firms drop bad years as irrelevant without allowing for the tail they represent ([§3.7][lval]).

**Does it respond sensibly?** Change an input, and see whether the output moves in the right direction by a believable amount. Lloyd's expects two versions. One moves every input by a standard step, which ranks them and finds coding errors. The other uses plausible alternatives, which shows management how uncertain the answer is. Neither proves that the original value was right ([§3.3][lval]).

Surprises are the point. In an example from Lloyd's, making reserves 5% more volatile *lowers* capital by 2%. The cause is that the firm's worst simulated years are underwriting years, in which reserves happen to do moderately well, and a more skewed curve makes "moderately well" better. The arithmetic is sound. The question it raises is whether reserves should be doing well in those years at all ([§3.3.1][lval]).

This is also where the links of Part 7 are tested. Section 7.3 asked which events make two risks bad together, and whether the total moves sensibly when each driver is switched off. Lloyd's suggests exactly that: turn off a shared driver, such as inflation, and check that it had the intended effect. If nothing much changes, the driver was decoration. Moving the correlations up and down is not enough. With a Gaussian copula it may barely change the 99.5th percentile, for the reason given in section 7.2, so a different kind of link should be tried as well ([§4.2][lval]). A scenario that strikes two classes at once tests the link between them more directly than any statistic.

**Is it stable?** Section 8.4 covered this. One caution belongs here. A confidence range around the 99.5% point, worked out from a single run, does not count as testing the model on other seeds ([§3.4][lval]).

**Does it contain the disasters we can imagine?** Since the tail cannot be checked against data, it has to be checked against thought. A **scenario test** has three steps: describe an event and its cost, estimate its probability *without looking at the model*, and compare. If an expert puts a reserve deterioration of 20% at 1 in 40 and the model says 1 in 100, somebody has to explain the gap ([§3.5][lval]). The probability is the hard part, and an estimate made after seeing the model's answer is worth nothing.

A **reverse stress test** starts from the other end: what would finish us? Our insurer has £60m of own funds and £90m of premium, so a total loss of £150m would do it. The fitted curve of section 2.3 puts a loss that large at about 1 in 250, which sounds reassuring. Now ask how it would happen. The board might name a property year as bad as year 20 (£90m) together with liability claims as bad as in year 18 (£80m). That makes £170m, and own funds are gone. No year in our table looks like that. The first question of a reverse stress test is whether the simulated years contain such an event at all, and in the twenty-year table the answer is no. Only after that is it worth comparing probabilities ([§3.6][lval]).

Lloyd's warns against a common shortcut, which is to find a simulated year with the right total and quote its return period. The year must have the right *story*: the named classes hit, by the named amounts, and the others behaving as usual ([§3.6][lval]). A total can be right for the wrong reasons.

**Why did the number move?** An **analysis of change** splits the movement in capital since last time into steps, each with a cause: more business, new parameters, a changed method. Done well, it forces somebody to say whether risk really changed. Lloyd's complained that some syndicates had used the same explanation for several movements, or had explained them purely by formula ([capital briefing][lbrief]). It replaced an older test, in which firms explained each year's actual profit or loss by the model's categories. One respondent objected that the old test could reveal losses the model had never heard of, which the new one cannot. The PRA accepted that this had been one of the aims, but said that the exercise had not given it enough insight ([PS2/24, 3.108 and 3.109][ps224]).

A sequence of reasonable steps can still lead somewhere unreasonable. **Model drift** is the gradual weakening of modelled capital until it no longer reflects the risks. The PRA watches for it by comparing modelled capital with the standard formula and with the size of the reserves. One cause is **selectivity**: correcting the places where risk was overstated, and leaving those where it was understated ([Rule, 2019][rule19]). No single change need be wrong. That is why the PRA wants to question the accumulated result as well as the parts ([Gerken, 2020][gerken20]).

One rule applies to all five questions: the test must be able to fail. Lloyd's says that a process in which everything passes at the first attempt "does not demonstrate a thorough level of objective challenge" ([§2.8.4][lval]). A validation in which nothing failed, even at the first attempt, says more about the validator than about the model. The final report may well be all passes, but it should show what failed on the way and how it was put right.

### 9.5 Permission, Standards and Change

A firm may use a model for its SCR only with the PRA's permission, and only as far as that permission extends ([Internal Models 2.1][im]). The table lists what it must satisfy. Most of it will look familiar, because each standard answers a problem met earlier.

| Standard | In plain terms | Rule | Seen in |
|---|---|---|---|
| Use | The model matters to how the firm is run | [10][im] | Part 4, section 9.6 |
| Statistical quality | Sound methods, realistic assumptions, good data, all material risks, justified diversification | [11][im] | Parts 5 to 8 |
| Calibration | Gives the 99.5% one-year figure, or equivalent protection | [12][im] | Part 2, section 3.1 |
| Analysis of change | Explains each year why the SCR moved | [13A][im] | Section 9.4 |
| Validation | Independent, regular, able to find fault | [14][im] | Section 9.4 |
| Documentation | Says how it works, and when it does not | [15][im] | Section 9.2 |
| External models and data | Bought-in parts meet the same standards | [16][im] | Section 5.4 |

The PRA adds a practical test of the documents: an informed outsider should be able to understand the model from them, and the firm should be able to reproduce its results ([SS1/24, 2.13 and 2.14][ss124]). It aims to decide a complete application within six months ([statement of policy, 2.23][sop324]).

**From pass or fail to permission with safeguards.** Under the older regime a model was accepted or rejected as a whole. A PRA director complained in 2020 that this treated capital as "essentially a technical exercise", and had consumed huge effort ([Gerken][gerken20]). Since 31 December 2024 the PRA can permit a model with a known, limited weakness, provided that the failure to comply is not significant ([statement of policy, 3.4 and 3.9][sop324]). The next table separates two tools that are easily confused.

| | Safeguard | Model limitation adjustment |
|---|---|---|
| Who makes it | The PRA | The firm |
| Where it sits | Outside the model | Inside the model |
| What it is | A condition on how the model is used, or added capital | A change to a parameter, a component or the total |
| Direction | Restricts, or adds capital | Normally adds capital; a reduction must be discussed first |
| How long | Expected to be temporary, though some may last | Generally temporary |

*Source: [statement of policy, 3.12 to 3.29][sop324].*

An adjustment is meant to repair the calibration. It cannot make up for poor statistics or missing validation, according to Lloyd's ([Capital Guidance, §4.11][lcg]). The PRA plans to publish a report in 2027 on how safeguards have been used ([5.14][sop324]).

Permission can also be lost. A firm that stops meeting the standards must promptly either present a plan to put things right or show that the effect is immaterial ([Internal Models 9.1][im]). If it does neither, the PRA can add capital, cut the faulty parts out of the model's scope, or in exceptional cases revoke the permission ([3.35 to 3.39][sop324]). A firm therefore needs to know how it would calculate its SCR without its model. The same goes for one that has applied for a change and may be refused.

**Changing the model.** A model has to change, because the business does. But a firm that could change it freely could undo the permission a little at a time. So changes follow a written policy, which is itself covered by the permission and sorts them into minor and major. Minor ones may go ahead, and are reported. Major ones, and any real change to the policy, need the PRA's prior agreement ([Internal Models 6.1 to 6.4][im]). Until it is given, the old version stays in use for the SCR. The PRA intends to consider no more than one application a year from each firm, though it allows for exceptions ([2.36 and 2.42][sop324]).

How is a firm stopped from cutting one major change into many minor ones? The answer is to add them up twice. Suppose that four changes move capital by +9%, −8%, +7% and −6%. The net effect is +2%, which looks trivial. Ignoring the signs, the total is 30%, and the model is plainly not the one that was agreed. Lloyd's requires both sums to be tracked, for the one-year and the ultimate SCR. It expects the net trigger to lie between 10% and 15%, and the other to be no more than twice that ([Model Change Guidance, §2.3][lmcg]). Some changes are major whatever the figure. A significant new method is one, even if it hardly moves the SCR. Lloyd's adds that a change with no effect today may have one later, as when a firm that owns no shares adopts a new way of modelling them, and that this must be weighed too. The test it suggests is whether the board ought to know.

Syndicates apply to Lloyd's for their major changes, after giving notice, which is due in January. It aims to finish a review in eight weeks, or ten if the case is complex ([§4.1 and §4.2][lmcg]).

As of 22 December 2026 one deadline was nine days away. Firms that use limitation adjustments could add the procedures for them to their change policy without prior agreement only until 31 December 2026, and had to apply before that date to have their permission reflect the addition ([Internal Models 6.7][im]).

### 9.6 Use, and Talking to the Board

The **use test** says that a model must be widely used and play an important role in running the firm. Part 4 described the uses. Lloyd's version sets a minimum: economic capital, allocation at least by type of risk, and the ORSA. Besides the warning about trivial uses given in section 4.6, it says that uses must draw on parts of the distribution other than the 99.5th percentile ([Capital Guidance, §4.8.2][lcg]). The firm need not obey the model. It must be able to show that it considered the result, and a simple log of decisions, noting when the model was overruled and why, is good evidence ([§4.8.3 and §4.8.5][lcg]).

This looks like bureaucracy and works as a check. An underwriter who is given a capital charge for a class will complain if it is absurd. A reinsurance buyer will notice a recovery that the contract could not pay. A model used only for the regulator has no such critics *(our inference)*. There is a cost as well. A model that sets the capital requirement is under pressure to produce a low one. As a PRA director observed, lowering required capital can look an easier way to raise the return on equity than earning more profit ([Rule, 2019][rule19]).

The board sits at the end of the chain, and is not expected to consist of modellers. The PRA expects directors to be able to explain the model's main strengths, limits and judgements, and where their comfort comes from ([SS17/16, 6.2][ss1716]). Andrew Bailey, then head of the PRA, reduced this in 2015 to five questions, as quoted in the [Rule speech][rule19]:

1. Where is the model expected to work well?
2. In what circumstances is it likely to break down?
3. Is the overall output credible?
4. What "moves the dial" among the key assumptions and judgements?
5. Are those assumptions and judgements reasonable?

A single capital figure answers none of them. Compare two ways of reporting our example's underwriting requirement, at 99.5% VaR. The first is "£57.3m". The second is a short table, using the curves of section 2.3.

| If we assume | Requirement (£m) | Against own funds of £60m |
|---|---:|---|
| A thinner tail (normal curve) | 42.3 | Comfortable |
| Our choice (lognormal, 25% variation) | 57.3 | Just covered |
| The same shape, 30% variation | 74.2 | Not covered |

The second version is less tidy and more honest. It tells the board that the answer turns on a judgement, and which one. It invites the right question, which is why 25% and not 30%.

Return periods need the same care. "We are covered for a 1-in-200 year" will be heard as "this will not happen to us". Section 2.3 explained what the phrase leaves out: that the frequency may change, and that the estimate rests on a curve. It is worth saying both aloud, every time.

Whether boards push back is another matter. In its 2023 review of claims inflation, the PRA found that every firm had shared information with its board, but only a few could show that the board had challenged it ([letter, page 13][pra23jun]). In LCP's survey, 71% of firms called their boards "moderately" involved in reviewing or challenging the model ([page 14][lcp25]). Presenting is not the same as being questioned.

### 9.7 The Software Itself

Section 9.2 gave the main names and their shares in one survey. This section says what the products are, how a model is put together in them, and what the same thing looks like in open code. We have not used any of the commercial products. Descriptions of them come from their vendors unless another source is named, and are claims, not findings.

**What a platform provides.** A capital modelling platform is a simulation engine with insurance parts attached: distributions, reinsurance contracts, ways to link risks, and a store of simulated years. Lloyd's guidance treats it as a named component. Lloyd's says that a new syndicate's compliance plan should cover which capital platform, catastrophe model and economic scenario generator it intends to use, and why ([New Syndicate Guidance, June 2026, section 4][lnsg]). The next table lists the products we found.

| Product | Owner | How a model is built, according to the vendor |
|---|---|---|
| Igloo | WTW | In 2017 it came with libraries that included a full economic capital model and the standard formula, usable "without requiring any coding experience" ([Insurance Journal][igloo17]). A version on Microsoft's cloud followed in 2021 ([Insurance Business][iglooc]) |
| ReMetrica | Aon | A drag-and-drop interface and a library of ready-made components, without coding. An Excel-compatible interface takes the inputs ([2020 guide][remint]). Version 8 can also generate a full model from a template and a data source ([2020 product sheet][remv8]) |
| Tyche | Aon, which bought it from RPC Tyche in March 2022 ([Aon][tychepr]) | Aon describes its products together: templates needing "no detailed coding", custom builds, and visual modelling with "bespoke code snippets" ([Aon][aoncap]) |
| MetaRisk | Marsh Re, called Guy Carpenter until September 2026 ([Insurance Journal][marshre]) | A ready-parameterised model that needs no programming and simulates events along a timeline ([2015 brochure][metabro]). It is still on the firm's [product page][metapage] |
| Risk Explorer | Ultimate Risk Solutions | Covers capital, reinsurance and asset portfolios ([Reinsurance News, 2022][urs]). Neither survey below names it |

Trade press reports more than 150 client companies for Igloo ([Insurance Business, February 2026][igloo26]), and Aon says that more than 150 use its capital modelling solutions ([Aon][aoncap]). We found no audit of either figure, neither is specific to the UK, and we found no published prices.

**Who uses what.** Two recent surveys asked. Both rely on firms that chose to answer, so the figures describe the respondents and not the market.

| Share of respondents | Grant Thornton, 2020 | Grant Thornton, 2024 | LCP, 2025 (read from a chart) |
|---|---:|---:|---:|
| Igloo | 44% | 33% | about 43% |
| Tyche | 14% | 26% | about 20% |
| ReMetrica | 25% | 24% | about 27% |
| MetaRisk | Not shown | Not shown | about 2% |
| Excel and VBA, or a simulation add-in such as @Risk | 11% | 9% | Not shown |
| R | 3% | 2% | Not shown |
| Other bespoke | Not shown | Not shown | about 8% |

*Sources: [Grant Thornton, page 11][gt24]; [LCP, page 23][lcp25].*

Three products from two owners account for over 80% of answers in both recent surveys. The order below Igloo differs between them, which is a reason not to lean on any single percentage. LCP's chart also splits Igloo and Tyche users between "bespoke" models and ones labelled ICM and TCM. We take these to be the vendors' ready-made capital models *(our inference)*. If so, about two in three of those users start from a finished model and adapt it, instead of building on an empty platform.

**The tools that feed it.** Three other kinds of software supply inputs. The shares are again from the 2024 survey ([Grant Thornton, page 18][gt24]).

| Kind | Products | Points to know |
|---|---|---|
| Catastrophe models (section 6.2) | Moody's RMS (41%), Verisk (30%), EQECAT (8%) | Moody's runs its models in [Risk Modeler][riskmod]. Verisk launched [Synergy Studio][synnews] in June 2026, combining its older products Touchstone, Touchstone Re and AnalyzeRe ([Artemis][synart]). EQECAT was bought by CoreLogic in 2013 ([Wikipedia][cotw]), now called [Cotality][cot], whose platform is [Navigate][navigate] |
| Economic scenario generators (section 6.5) | WTW (39%), Moody's (25%) | WTW's real-world generator is [STAR RW][starrw]. Moody's [Scenario Generator][mdesg] gained a cloud version in November 2026 ([Moody's][mdchange]). The survey does not name Conning's [GEMS][conesg], which is also sold for capital modelling |
| Reserving tools (section 6.4) | WTW's ResQ, MetaRisk Reserve, Arius | We found no UK shares. ResQ added automated estimates in 2024 ([Insurance Journal][resq24]). Arius passed from Milliman to Akur8 in the same year, and is reported to be strong in the US ([Reinsurance News][arius]) |

Some of these changes reach the capital model. Lloyd's says that moving the same catastrophe model from a vendor's older software to its cloud platform would typically be a minor model change, provided the agent shows that the impact is minimal ([Model Change Guidance, §4.5.1][lmcg]).

**How a model is assembled.** The descriptions above suggest a common pattern *(our inference)*. A modeller picks components, fills in their settings from a table, joins outputs to inputs, and copies the pattern for each class. The engine runs every component for every simulated year and keeps the results. Aon says that a ReMetrica user can drill into any part of the model and view the results there ([ReMetrica guide][remint]). The schematic shows the pattern for the insurer of our example. **It is our own illustration, not any vendor's screen.**

```mermaid
flowchart LR
    subgraph IN["Inputs, held as tables"]
        P["<b>Parameters</b><br/>one row per class"]
        E["<b>Scenario file</b><br/>inflation, by simulated year"]
        T["<b>Contract terms</b><br/>retention 30, limit 40"]
    end
    subgraph PR["Property"]
        A["<b>Attritional</b><br/>lognormal<br/>mean 38"]
        L["<b>Large</b><br/>Poisson 2 a year<br/>mean size 2"]
        C["<b>Catastrophe</b><br/>Poisson 0.2 a year<br/>mean size 36.75"]
    end
    subgraph LI["Liability: same pattern, copied"]
        B["<b>All claims</b><br/>lognormal<br/>mean 34.55"]
    end
    R["<b>Reinsurance layer</b><br/>applied to the year's<br/>catastrophe loss"]
    S["<b>Aggregate</b><br/>gross and net,<br/>every year stored"]
    O["<b>Reports</b><br/>VaR, TVaR,<br/>allocation"]
    P --> PR
    P --> LI
    E --> A
    E --> L
    E --> B
    T --> R
    C --> R
    A --> S
    L --> S
    C --> S
    B --> S
    R --> S
    S --> O
```

Section 5.1 drew the order of calculation. This is the same machine seen by the person building it. Each box is something to configure, document and test, and each arrow is an assumption about what depends on what. An arrow that is missing is an assumption too: here nothing links inflation to catastrophe losses.

**The same model in open code.** The R program below has a line for each risk, for the cover and for the total. Its inputs are invented. The averages were set to give the £49.35m gross property loss of section 5.2 and the £34.55m liability loss of section 1.2, and the spreads are arbitrary. It is not a fit to the twenty years.

```r
library(tidyverse)
library(furrr)
plan(multisession, workers = 4)

# Building blocks: a lognormal set by mean and coefficient of variation,
# a frequency-severity total, and a reinsurance layer
rln <- function(n, mean, cv) {
  s2 <- log(1 + cv^2)
  rlnorm(n, log(mean) - s2 / 2, sqrt(s2))
}
compound <- function(n, rate, mean, cv) {
  map_dbl(rpois(n, rate), \(k) sum(rln(k, mean, cv)))
}
layer <- function(loss, retention, limit) pmin(pmax(loss - retention, 0), limit)

stopifnot(layer(c(58, 82), 30, 40) == c(28, 40))  # years 19 and 20, section 6.3

# One block of simulated years; every number is invented, in £m
simulate_block <- function(block, years) {
  tibble(
    year        = (block - 1) * years + seq_len(years),
    inflation   = rln(years, 1, 0.04),                       # shared driver
    attritional = rln(years, 38, 0.08) * inflation,
    large       = compound(years, 2, 2, 1.5) * inflation,
    catastrophe = compound(years, 0.2, 36.75, 0.6),
    liability   = rln(years, 34.55, 0.4) * inflation,
    recovery    = layer(catastrophe, 30, 40)
  )
}

sims <- future_map(1:20, simulate_block, years = 5000,
                   .options = furrr_options(seed = 2026)) |>
  list_rbind()

sims |>
  mutate(gross = attritional + large + catastrophe + liability,
         net   = gross - recovery) |>
  pivot_longer(c(gross, net), names_to = "basis", values_to = "loss") |>
  summarise(mean_loss = mean(loss),
            var_995   = quantile(loss, 0.995, type = 1), .by = basis) |>
  mutate(premium = c(95.4, 90), capital = var_995 - premium) |>
  mutate(across(where(is.numeric), \(x) round(x, 1))) |>
  as.data.frame()
```

We ran it with R 4.6.1, tidyverse 2.0.0 and furrr 0.4.0, and it printed:

```text
  basis mean_loss var_995 premium capital
1 gross      83.9   189.1    95.4    93.7
2   net      81.8   156.9    90.0    66.9
```

All amounts are in £m. "Capital" here is the 99.5% VaR of the year's losses less premium, for these inputs only. Do not compare it with the £57.3m of section 2.3, which comes from a different assumption about the curve.

Three things can be read from the run. The cover lowers the VaR by £32.2m, less than its £40m limit, because the bad years for the whole firm are not all bad years for storms. It recovers £2.1m a year on average and costs £5.4m, so it reduces expected profit while reducing capital, as reinsurance usually should (section 6.3). And simulation error is visible: by the method of section 8.4, the 95% range for the net VaR is £155.1m to £158.8m.

The program also shows what a platform sells. The `seed` option makes the random numbers independent of how the work is divided, but only when it is switched on, and by default it is off ([documentation][furrr]). We got identical results with one, four and seven workers. The `stopifnot` line checks the layer against the two recoveries worked out in section 6.3. Everything else is missing: per-event contracts, reinstatements, currencies, reserves, assets, default, access control, a record of who changed what, and a report that a board could read. Those are the bulk of a real model *(our inference)*.

**What the products look like.** We looked for official pictures of the commercial capital platforms at work and found almost none in public.

- **ReMetrica.** The second page of the [version 8 product sheet][remv8] has a small diagram of a template becoming a full model. It is the closest official view that we found. Aon's [50-second video][remvid] seems to be promotional: the three stills we saw are captions over stock pictures.
- **Tyche, Igloo and MetaRisk.** Aon's page and the MetaRisk brochure show no working screens. WTW's product pages refused our requests, so we cannot say what they contain. A demonstration from the vendor is the realistic way to see any of these.
- **Moody's Risk Modeler.** The [product page][riskmod] carries a two-minute video. We have not watched it.
- **Oasis, which is open.** The [guide to its interface][oasisguide], from 2020, is the best public view of modelling software that we found. It shows, screen by screen, how to load a portfolio, choose a catastrophe model, set the outputs and read the results. There is a [12-minute walkthrough][oasisvid] as well. The interface is written in R, with Shiny ([repository][oasisui]).
- **Code.** PAL's [catastrophe notebook][palnb] applies inflation and a reinsurance layer to a year loss table in under twenty lines of Python.

**Open-source and in-house routes.** A firm can also write its own model, wholly or in part. The licence is that of the tool, and the resulting model is the firm's to maintain.

| Route | Licence | What it gives |
|---|---|---|
| R | [GNU General Public License][rabout] | The language. The [tidyverse][tvdesc] and [furrr][furrrdesc] are under the MIT licence |
| R packages: [actuar][actdesc], [copula][copdesc], [ChainLadder][cldesc], [NetSimR][netsimr] | GPL, version 2 or 3 depending on the package | Loss distributions, dependency, reserving, reinsurance |
| Python: [PAL][pal], [aggregate][agg], [chainladder][chpy] | MIT, BSD 3-clause and MPL 2.0 in turn | A simulation library in beta; compound distributions; reserving |
| [Oasis][oasis] | BSD 3-clause | A framework for running catastrophe models from different suppliers |
| Spreadsheets | Commercial, in the case of Excel | Familiar and easy to inspect. Lloyd's own Standard Model for new syndicates is one ([New Syndicate Guidance, section 6][lnsg]) |

Section 11.2 considers whether to write or reuse, and says what our own model does. The surveys suggest that few firms run a whole capital model this way. They do not show how many use R or Python around a commercial platform, for fitting parameters or checking results, because they asked what the capital model itself runs on.

**How to choose.** No product is best for every firm, and we have tested none of them. These questions separate the options better than a list of features does. They are *our inference* from the rest of this report.

1. **Who has to believe the result?** A regulator or auditor will want version history, access control and evidence of testing. A platform supplies some of that. In code, the firm must arrange it.
2. **Can the team explain every number?** Buying a model does not transfer responsibility for it (section 5.4). A ready-made model is quicker to start and still has to be understood, including its defaults.
3. **What must connect to it?** Try loading a real year loss table, a real scenario file and the most awkward reinsurance contract before signing anything.
4. **Who can maintain it?** Drag-and-drop models need people who know the product. Code needs people who can program and test. Either is fragile when only one person understands it.
5. **How would you leave?** Lloyd's expects a new platform to replicate the old model as far as possible, and wants the two compared by risk, by class, at several points of the distribution and in their dependencies ([Model Change Guidance, §4.4][lmcg]). That is easier if inputs and simulated years can be exported in an open format. The question is a live one: of the 2024 respondents who expected a significant change to their model, 39% named the platform ([Grant Thornton, page 20][gt24]).

For a research exercise like the one in Part 11, the balance is clear enough *(our inference)*. Nobody needs the audit trail of a commercial product, transparency is the point, and the example above runs in seconds. A platform would add cost and hide the working.

Everything in this part can be done properly, with every signature in place and good software underneath, and the model can still be wrong. The PRA has been pointing to one such error for eight years. Part 10 begins with it.

## Part 10. Where Models Fall Short

*What goes wrong even in a model that has passed every test, and can anything be done about it?*

A model can fail in several ways, and they call for different responses. One failure is live, repeated and curable: profit assumptions that are too hopeful. Some limits cannot be cured by better work, only allowed for. Past surprises show a third kind, in which the thing that went wrong was not in the model at all. This part takes them in that order, and ends with the questions that nobody has settled as of December 2026.

### 10.1 The Live Problem: Optimistic Profit

Section 3.2 noted that an internal model can count expected profit as a first line of defence, while the standard formula cannot. That is fair if the profit is real. Suppose that it is not. In our example, let the plan assume that every loss, in every simulated year, will be 5% lower than we have been assuming. Nobody has changed the volatility, the links between lines or the measure of risk. The next table shows the result, at the teaching level (90% TVaR less premium).

| £m | Original | Every loss 5% lower | Change |
|---|---:|---:|---:|
| Expected loss | 80.5 | 76.5 | −4.0 |
| Expected profit | 9.5 | 13.5 | +4.0 |
| Average of the two worst years | 129.5 | 123.0 | −6.5 |
| Required capital | 39.5 | 33.0 | −6.5 |
| Return on that capital | 24% | 41% | |

One assumption has improved both halves of the ratio by which the firm judges itself. Profit is up and the capital behind it is down, so the return jumps from 24% to 41%. If the original figures were right, the firm is short of £6.5m and looks better than ever.

Notice that capital falls by *more* than profit rises. This is a different test from the one in section 6.1. There, both lines' losses rose by 5% *of premium*, a flat £4.5m added to every year, so profit and capital each moved by exactly £4.5m. Here losses are scaled by 5% *of themselves*, so the worst years move most: 5% of £129.5m is more than 5% of £80.5m. Which is more realistic depends on the business. If prices are lower than hoped, each claim takes a bigger share of the premium, and scaling is the better picture *(our inference)*. The PRA found the same thing in real models. The cut in the SCR is often larger than the increase in assumed profit, because the tail moves as well as the mean, and the effect can be greater for firms with little reinsurance or whose cover runs out ([letter, December 2023][pra23dec]).

The PRA has said this repeatedly, as the next table shows.

| Date | What the PRA said |
|---|---|
| May 2018 | First raised with specialist insurers, according to the [2023 letter][pra23dec] |
| December 2023 | Assumed profits rising year after year. Only a few firms had tested the effect well enough, some used plan figures unadjusted, and there was little sign that doubts held by some risk functions had reached validation ([letter][pra23dec]) |
| January 2024 | Possible optimism about profit named among the causes of model drift ([priorities][pra24]) |
| January 2025 | Some firms had improved, but the effect was still "material across the market" ([priorities][pra25]) |
| January 2026 | The danger grows as the market weakens; further supervisory action possible ([priorities][pra26]) |
| June 2026 | Evidence of "systemic model drift", driven by optimistic profit; requirements "may be understated" ([annual report][praar26]) |

Why does a known error survive eight years of warnings? One reason is incentive, since everybody inside the firm likes the answer. Another is that a single firm's own results can hardly expose it. Suppose that actual losses really do average 5% more than assumed, and vary from year to year by 25%, as in our fitted curve. After ten years the average still has a standard error of about 8%. For a 5% bias to stand out at two standard errors would take about a hundred years. (The arithmetic is ours, and treats years as independent.) The regulator can see the pattern sooner because it sees many firms.

So the burden of proof has to be turned round. Instead of asking whether the record disproves the assumption, ask what supports it. Lloyd's does this with a set of required tests ([validation guidance, §4.10][lval]):

- **Compare past plans with past outcomes,** over enough years to include soft markets, when prices fall, as well as hard ones.
- **Check the gap between the plan's loss ratio and the model's.** If results have run 5 points worse than plan on average, the model should be about 5 points above the plan.
- **Set next year's figure beside the historical average,** restated at current prices.
- **Test the price change that the plan assumes** against what was achieved before. Lloyd's found that syndicates tend to understate both the falls in soft markets and the rises in hard ones ([capital briefing][lbrief]).

Behind these stands the simple floor of section 4.1: the model's gross loss ratio should not be below the plan's. Lloyd's explains its concern: the market as a whole understated its modelled loss ratios in the last soft market ([same briefing][lbrief]).

For a modeller, the practical lesson is to make the assumption visible. Keep the plan's loss ratio and the model's apart, as section 5.4 advised, and show the board what capital would be if the profit did not arrive.

### 10.2 Limits That Better Work Cannot Remove

The profit problem can be fixed by honesty. Four others cannot be fixed at all, only managed.

**The tail cannot be observed.** Sections 2.3 and 8.3 showed how far a 99.5% figure depends on the curve that was chosen, and section 9.4 showed that experience cannot settle the choice. Even a hundred years of records would, more often than not, contain no 1-in-200 year. A working party of UK actuaries that studied extreme events questioned whether a purely mechanical calculation of a capital buffer is possible or justified at all ([abstract][difficult]).

**Dependence is least known where it matters most.** The links that decide capital are the ones that operate in the worst years, and there are very few worst years to learn from. Section 7.2 noted how many syndicates had relied on Gaussian copulas. Lloyd's adds that support for the correlations was often limited, and that causes left out of a model are missed by correlations too ([validation guidance, §4.2][lval]). Part 7 offered better tools, but none of them supplies the missing evidence.

**History can stop being a guide.** Every method in Part 6 learns from the past. A PRA director listed inflation, longevity and climate as places where conditions had shifted in sudden steps, and warned that models become less reliable as conditions approach the edge of what they were built for. He added that having just seen a 1-in-100 movement in a market does not mean that you will not see another next week ([Khan, 2023][khan23]). A model that treats each year as a fresh draw from a fixed distribution cannot say that.

**The requirement may fall just when danger rises.** In a soft market prices drop, but plans tend to be slow to admit it. If the model takes its profit from the plan, required capital does not rise as it should, and may even fall. The PRA drew the same connection in June 2026, saying that softening conditions did not appear to be adequately reflected in firms' models ([annual report][praar26]). There may be a wider version. A Bank of England working group found that insurers had sold shares after the dotcom crash, and listed regulation among the influences on such behaviour ([2014 paper][procyc]). It was about investments and not about capital models, but the mechanism is similar: rules that make every firm react to the same signal at the same time *(our inference)*.

None of this argues for giving up. The alternatives, a formula or an instinct, have the same limits and hide them better *(our inference)*. It argues for using more than one kind of evidence. As a PRA director put it in 2020, "some risks are simply not conducive to modelling", and even where they are, "there will always be a chance that the model is wrong". She suggested stress tests as a top-down check on detailed models ([Gerken][gerken20]). The PRA also recommends setting a complex result beside simpler ones, such as the standard formula or a plain ratio of capital to liabilities ([Rule, 2019][rule19]). If the two part company, somebody should be able to say why.

### 10.3 What Past Surprises Had in Common

The next table collects some well-known shocks. Most were not failures of a capital model as such. Several happened before firms had one, and others struck the loss estimates or the policy wordings that feed one. That is why they are useful here: a capital model inherits whatever its inputs have missed.

| Event | What had been missed | Kind of gap |
|---|---|---|
| London reinsurance spiral, late 1980s | Reinsurers had covered each other's covers, so claims from one disaster kept returning to the same small group. Claims from the Piper Alpha oil platform are said to have reached about ten times the insured loss ([Bain][lmx]) | A mechanism few understood |
| HIH, Australia, 2001 | Reserves had been too low for years. The group's deficiency was put at between 3.6 and 5.3 billion Australian dollars ([Australian Treasury][hih]) | A wrong starting balance sheet |
| Hurricane Katrina, 2005 | Models overestimated the levees, did not fully allow for the storm surge, and were fed poor data on commercial buildings ([trade press][katrina]) | Missing mechanism, poor data |
| Christchurch and Japan earthquakes, 2010 and 2011 | Every model far underestimated the damage from soil turning to liquid in Christchurch. Tsunami was mostly not modelled, and neither were losses from suppliers' closures ([Swiss Re][swissre]) | Missing mechanism |
| Thailand floods, 2011 | Insurers had not classed the country as prone to catastrophe, and had overlooked how much Japanese industry had moved there ([MAS speech][thai]) | Missing exposure |
| COVID-19, 2020 and 2021 | Many business interruption wordings were found to respond to a pandemic. The test case involved 21 sample wordings, and up to 370,000 policyholders and 60 insurers might be affected ([FCA][fcabi]) | A legal reading nobody had modelled |
| Claims inflation, 2021 to 2023 | Costs rose faster than recent history suggested. Some firms' allowances were thinly justified ([PRA letter, June 2023][pra23jun]) | A stable past that ended |

Read down the last column. Hardly any entry says that the right curve had been fitted with the wrong parameter. In most cases the curve did not contain the event. More data of the same kind, or a more careful fit, would not have helped. Four patterns recur *(our inference)*.

1. **The cause was absent, not misjudged.** Losses from suppliers' closures and the wording of a disease clause were not given too low a probability. They were given none.
2. **Things assumed separate turned out to be joined.** Reinsurers were linked to each other, factories to their suppliers, and thousands of unrelated small businesses to one virus.
3. **The exposure was not what the records said.** A model of a building works only if the building is on the list, at the right value.
4. **Slow errors hid for longest.** The storm announces itself within hours. Reserves that are too low can look healthy for years. At HIH, the first public sign was a table of how past claims had developed, in a document prepared for a share sale.

Inflation adds a warning about scale, because one wrong assumption can enter a firm by several doors. The PRA described the effect as **gearing**. If expected inflation is too low, reserves are too low, so own funds are too high. In some models the charge for reserve risk falls along with the reserves. Next year's prices are too low and its planned profit too high, which can cut the SCR again ([letter, page 6][pra23jun]). Every figure on the page improves, and all for the same bad reason. When the truth arrives, they can all reverse together.

What could a firm have done? Not predict these events. But the question "what would have to be true for us to lose everything, and is it in the model?" needs no data and no forecast. That is the reverse stress test of section 9.4. With scenario tests and the allowance for events not in data (section 8.1), it is one of the few tools in this report that are aimed at the first pattern *(our inference)*.

### 10.4 Unsettled Questions

This last section lists matters that were open as of 22 December 2026. Each is a place where a new model would have to take a view.

**How will the PRA treat profit?** In June 2026 it said that it would "explore a more evidence-based approach" to underwriting profit in internal models ([annual report][praar26]). We found no published proposal. It might mean stricter proof, a limit tied to past results, or something else. Anyone building a model now should make the profit assumption easy to replace *(our inference)*.

**Climate.** The PRA expects insurers to allow for weather losses beyond what history suggests, to treat climate explicitly in validation, and to consider liability claims that build up across many contracts and years ([SS5/25, 4.131 and 4.132][ss525]). The physical side is the most developed. In a 2025 review, Lloyd's found that about a third of syndicates with material exposure to climate litigation or to the shift away from carbon could not put a figure on it ([thematic report][lclim]). The hard part is fitting a change that takes decades into a measure that covers one year.

**Cyber.** One attack can hit thousands of insured firms on the same day. In the PRA's 2022 stress test, the middle half of firms put one cloud outage scenario anywhere between 1 in 50 and 1 in 500 ([feedback, page 20][gist22]). In a new exercise in May 2026, cyber losses were still the most uncertain of all the events tested. Most insurers placed the attack within a 1-in-200 range, and a minority thought it extremely remote ([DyGIST results][dygist]). Part of the response has been to change the policies instead of the models. Since 31 March 2023 Lloyd's has required standalone cyber policies to exclude losses from certain state-backed attacks, unless it agrees otherwise ([Market Bulletin Y5381][y5381]). An exclusion that has not been tested in court is itself an assumption.

**Geopolitics.** Lloyd's reported in April 2026 that most syndicate models contained severe scenarios of this kind. Where it had comments, it mostly asked for a wider range of them, and for enough allowance for disputes with reinsurers. For 2027, syndicates with material exposure were to compare the current conflict in the Middle East with what their models had predicted ([capital briefing][lbrief]). One conflict can reach marine, aviation, energy, cyber, inflation and markets together, so this is really a test of dependency.

**Machine learning.** It may help with preparing data, detecting trends or approximating a slow model. It cannot create tail data that do not exist *(our inference)*. Where such methods are used in actuarial work, the UK standard on models applies to them as to any other ([FRC guidance, 2.14][tagm]). Use in capital modelling looked limited when last surveyed: in 2024, 93% of respondents had no plans to bring tools such as ChatGPT into their modelling process ([Grant Thornton, page 6][gt24]). That figure comes from a self-selected sample and may have dated quickly. By 2026, 93% of insurers answering a Bank of England and FCA survey used artificial intelligence somewhere, but it did not ask about capital models ([2026 survey][ai26]).

**What one firm's model cannot see.** The May 2026 exercise, known as DyGIST, covered 25 insurers and more than 80% of the UK market. No firm breached its SCR on any single event, and most stayed above it throughout. Taken together, and before any response, the events would have pushed most firms outside their own risk appetite. Reinsurance absorbed about 72% of the gross insurance losses, and many recovery plans leaned on support from a parent group. The PRA's main conclusion was that resilience depends on whether such help is still there when many firms call on it at once, which the exercise did not fully test ([DyGIST results][dygist]). An internal model usually takes it for granted. It simulates one firm, in a world where everybody else carries on as normal *(our inference)*.

A pattern runs through this part. The errors that matter are seldom in the mathematics. They lie in what was left out, in what was hoped for, and in what everyone assumed would still be available. A firm that builds a model of its own cannot escape them, but it can decide at the start how visible they will be. Part 11 turns to that decision.

## Part 11. What This Means for a Model of Our Own

*For a capital model of our own, what has to be decided first, and what could it reasonably be?*

A first model now exists. It is a research exercise: a model written in Julia and run in a container. Its purpose is to show how required capital, and its split between the classes, change when only the link between the classes changes. That makes it the first of the four shapes in section 11.2, a transparent teaching model: two classes of business, which share a claims inflation driver by default, and one reinsurance layer, with reserve, market, default and operational risk beside the risk on next year's business, and every step open to view. No regulator will rely on it, so the permission and attestation of Part 9 do not arise. The harder question of that part does arise: why should anyone believe the result? This part sets out the decisions that come first, then four shapes such a model could take, then some habits that would suit any of them. It was written before the model, and keeps its comparison of the shapes, because the other three remain possible next steps. Where no source is given, what follows is *our inference* from the earlier parts.

### 11.1 Questions to Settle First

The order matters, because each answer narrows the next.

**What is it for?** A model can explain an idea, answer a question about an insurer, or test a method. Section 4.6 showed that every use makes its own demands, and that it is better to serve a few well. A useful check is to write down one decision or question that the finished model must be able to settle.

**Whose balance sheet?** Own funds are what the model measures (section 2.1), so it needs an insurer to measure. Without a real firm's data, that insurer has to be invented. It could be a company with capital of its own, or a syndicate, which starts with none (section 3.4).

**Which horizon, and which measure?** One year matches the SCR. Ultimate matches Lloyd's member capital. Doing both means modelling how bad news emerges (sections 2.4 and 6.4). The measure and level are easier to leave open, provided that every simulated year is stored.

**Which risks?** A figure called an SCR must cover all quantifiable risks (section 3.1). A model with fewer is still useful, but needs a different name. Each added risk brings its own data and judgements (Part 6), and has to be linked to all the others (Part 7).

**What data, and what will stand in for the rest?** This may be the tightest limit. The next table lists what we found that is public, and what each source cannot do.

| Source | What it offers | What it cannot do |
|---|---|---|
| [PRA market data][pradata] | UK net claims paid by accident or underwriting year, 2015 to 2025, for motor liability, other motor, property and general liability, under the [Open Government Licence][boelegal] | Show one firm's volatility, or gross against net |
| [CAS Schedule P data][schedp] | Triangles for individual US insurers, 1998 to 2007, with what happened next | Represent the UK, or property. The [site's terms][casterms] restrict copying, so the files should not go into a repository without permission |
| [SynthETIC][synthetic] | An R package that simulates individual claims | Supply evidence: its claims are invented |
| [OasisPiWind][piwind] | A toy UK windstorm model, run from Python | Stand in for a real catastrophe model |
| [PRA technical information][ti] | Risk-free interest rates, published monthly | Say how rates might move |

We found no openly licensed year loss table made for teaching, and no open economic scenario generator calibrated for insurers. Nor is there public evidence for the strength of the links between classes that we could simply adopt. Those inputs would be judgements, and section 8.2 applies to them.

### 11.2 Four Possible Shapes

The four below are not a ranking or a sequence, and they are not the only possibilities.

**A transparent teaching model.** This is the twenty-year example grown up: two or three classes, one reinsurance contract, thousands of simulated years, and every step open to view. Its purpose is to show how the parts of this report work, so its inputs can be invented without embarrassment. It would let a reader change a correlation or a retention and watch the answer move. It would say nothing about any insurer.

**A one-year model of a synthetic UK insurer.** This is the whole map of section 5.1, applied to an invented company, and it aims at the measure behind the SCR. The PRA triangles could anchor payment patterns and the relative size of classes. The standard formula, whose factors are published, gives an outside figure to compare with (section 3.2). The firm's own volatility, its catastrophe losses and most of its dependencies would still be assumptions.

**A syndicate-style model with both horizons.** This follows the most detailed public guidance we found, and tackles the relation between one-year and ultimate directly. Lloyd's describes a simplified version for new syndicates: a spreadsheet that works out the ultimate SCR and derives the one-year figure with an emergence factor ([New Syndicate Guidance, June 2026, section 6][lnsg]). Its class volatilities and correlations are set by Lloyd's, unless a syndicate can justify its own. We have not opened the spreadsheet, or checked whether those values may be reused.

**A narrow, deep study of one component.** Instead of a whole insurer, this takes one question from the earlier parts and pursues it. How well do one-year reserve methods predict real outcomes? How much does the choice of copula matter once shared drivers are in place? The first could use the CAS data, whose later outcomes are known. That makes it the clearest chance among the four to test a method against what really happened. It would not produce a capital figure.

The next table compares them.

| | Teaching model | Synthetic UK insurer | Syndicate-style, both horizons | One component in depth |
|---|---|---|---|---|
| **What it teaches** | How simulation, reinsurance, dependency and allocation fit together | How a full balance sheet responds, and how risks compare in size | How losses emerge, and why two horizons differ | How far one method can be trusted |
| **Data needed** | None; invented inputs | Public market data, plus many assumptions | The same, plus emergence patterns by class | Depends on the topic; best for reserves |
| **What has to be built** | A few modules | All the modules of section 5.1, linked | Insurance, reinsurance and other risks, each run to ultimate and cut at one year | One module, with a testing framework around it |
| **What could check it** | The hand-worked example in this report | The standard formula; published company reports, loosely | Lloyd's published tests; no real syndicate to compare with | Real outcomes, if the topic has them |
| **Main risk** | Clear and trivial, or taken for a real result | Invented inputs that look like evidence once they are inside a large model | Effort goes into following rules, not understanding risk | A sound answer to a question that few people asked |

We have given no figures for effort, because we have no basis for them. The survey in section 9.2 describes teams that run established models, mostly at larger firms. The one published figure we found for designing, building and embedding a new model, five years, dates from 2007 and covers a whole firm. The third row shows relative size only. In the second and third shapes, the number of assumptions to be chosen, defended and linked may prove a larger task than the code.

The shapes overlap. The same reinsurance function would serve the first three, and a component studied in depth could later be fitted into a wider model. That does not make the choice unimportant, because each implies a different starting point and a different test of success.

**Write or reuse?** This question cuts across all four. R already has packages for reserving, including the one-year view ([ChainLadder][clrman]), for compound loss distributions ([actuar][actuar]) and for copulas ([copula][copula]). A newer one, [NetSimR][netsimr], covers claims simulation, reinsurance, portfolios joined by a copula, and capital allocation. Its December 2026 version is recent and we have not tested it. The closest thing we found to an open capital modelling engine, [PAL][pal], is written in Python and describes itself as a beta. Reuse saves work and brings in methods that others have examined. Writing the pieces teaches more, and leaves nothing hidden. A middle course is to write the simple version and use a package to check it. Licences differ and should be read before any code is copied. None of these packages is part of our model, which is written in Julia. It writes its own pieces, among them the chain ladder, the bootstrap, the links between classes and the allocation of capital. Its tests check them against published results, among them those for the triangle of section A.3, and against the twenty versions of next year in section 1.2.

### 11.3 Habits Worth Building In From the Start

These cost little at the beginning and a good deal later. They apply to any of the four shapes.

- **Make every run reproducible.** Record the code version, inputs, container image and seed with each result. The PRA expects firms to be able to reproduce a model's output from its documentation and inputs ([SS1/24, 2.14][ss124]). Parallel work needs particular care, because the random numbers must not depend on how the work is shared out. Our model keys every random number generator from the seed. Losses and the other risks have a generator for each simulated year; the link between the classes has one for the whole run, and the link to reserves one for each class. None depends on how the threads share the work, so the results are the same on one thread or many. Section 9.7 shows an R program whose results likewise do not depend on the number of workers.
- **Hold assumptions as data, not code.** Keep them in a table that the model reads, with a value, an owner, a reason, the alternatives considered and what would prove it wrong (section 8.2). Mark which are invented.
- **Store every simulated year.** Keep it by class, gross and net, with its index (section 5.2). A hundred thousand years for twenty classes and three loss types comes to about 100 MB, so space is no reason to keep only a summary.
- **Make sensitivities routine.** Changing an input, a seed or a copula, or switching off a driver, should be a setting and not a rewrite (section 9.4).
- **Keep the plan's loss ratio and the model's apart,** with the reason for any gap written down (section 10.1). An invented insurer has a plan too, and its author has every chance to be hopeful.
- **Test against known answers.** The twenty years in section 1.2 are ready-made: a correct engine given that table must return a 90% TVaR of £129.5m and required capital of £39.5m.

One habit cannot be coded. Validation needs somebody other than the builder (section 9.3), and a small research project may not have one. If so, that belongs in the model's list of limitations. Ours has had no independent validation, and the list of limitations in its README says so.

This report began with a question in two halves: how much capital is enough, and why should anyone believe the answer? Any of the four shapes would produce numbers for the first half. The second is decided by what the model leaves out, who chose its inputs, and how easily a stranger could find out. Those can be settled before the first line of code is written.

## Further Reading

These are the sources to open next, grouped by what you might want from them. Appendix E lists everything cited.

**One book on the whole subject**

- [Major and Mildenhall, *Introduction to Capital Modeling and Portfolio Management*][mm26] (Casualty Actuarial Society, 2026). It covers risk measures, allocation, pricing and reinsurance, with worked examples, and its authors argue for their views. The background is American, so it is not a guide to UK rules.

**The rules, and the most detailed public guidance**

- [PRA Rulebook, Solvency Capital Requirement: Internal Models][im]. This is the text that a permitted UK model has to satisfy, and it is shorter than most commentaries on it.
- [Lloyd's Capital Guidance, April 2026][lcg]. It goes through a model risk by risk and says what Lloyd's will and will not accept. It binds only Lloyd's managing agents.

**Building the parts**

- [Homer and Li, *Notes on Using Property Catastrophe Model Results*][homer]. A short account of event and year loss tables, with small examples to work through.
- [Conning, *A User's Guide to Economic Scenario Generation in Property/Casualty Insurance*][conning]. It explains what such a generator does and how to judge one.
- [England, Verrall and Wüthrich on lifetime and one-year views of reserve risk][evw]. The best next step after Appendix A, though it is technical.
- [Venter, *Capital Allocation: An Opinionated Survey*][venter]. It covers more methods than section 4.3 does, and says which its author trusts.

**How risks move together**

- [Embrechts, McNeil and Straumann, *Correlation: Pitfalls and Alternatives*][ems]. This is the paper behind much of section 7.2.
- McNeil, Frey and Embrechts, *Quantitative Risk Management*, revised edition, Princeton University Press, 2015, ISBN 978-0-691-16627-8. The standard textbook for the mathematics of Parts 2 and 7.

**Reasons for doubt**

- [David Rule, *Model Use and Misuse*][rule19] (2019). A PRA director explains, without formulas, how models drift and what boards should ask.
- [Lloyd's Internal Model Validation Guidance, April 2026][lval]. It contains practical tests, and examples of tests that prove nothing.

## Appendix A. Reserve Risk Formulas

This appendix gives the formulas behind section 6.4: Mack's standard error to ultimate, its one-year counterpart by Merz and Wüthrich, and the steps of the bootstrap. It is for reference, and nothing in the main text depends on it. The symbols below are used only here.

### A.1 The Triangle and the Chain Ladder

Claims are arranged by **origin year** $i$ (the year in which they arose) and **development year** $k$ (how long they have had to develop), both running from 1 to $I$. The cumulative amount for origin year $i$ after $k$ years is $C_{i,k}$. Today we know every cell with $i + k \le I + 1$. The latest known amount for year $i$ is in column $a_i = I + 1 - i$, so the oldest year is complete and the youngest has one entry.

The chain ladder estimates a development factor for each step from $k$ to $k+1$, using every origin year for which both columns are known:

$$
\hat f_k = \frac{\sum_{i=1}^{I-k} C_{i,k+1}}{S_k}, \qquad S_k = \sum_{i=1}^{I-k} C_{i,k}
$$

A hat marks an estimate. Unknown cells are filled by multiplying the latest amount by the remaining factors, so that $\hat C_{i,I} = C_{i,a_i} \hat f_{a_i} \cdots \hat f_{I-1}$. The reserve for year $i$ is $\hat R_i = \hat C_{i,I} - C_{i,a_i}$ if the amounts are payments.

### A.2 Mack: The Standard Error to Ultimate

Mack showed what must be assumed for the chain ladder to be reasonable, without choosing any particular distribution ([Mack, 1993][mack]):

- the expected next amount is proportional to the current one: $\mathrm{E}[C_{i,k+1} \mid C_{i,1}, \dots, C_{i,k}] = f_k C_{i,k}$;
- so is its variance: $\mathrm{Var}(C_{i,k+1} \mid C_{i,1}, \dots, C_{i,k}) = \sigma_k^2 C_{i,k}$;
- different origin years are independent.

The variance parameter is estimated from how much the individual factors scatter around their average, for $k \le I - 2$:

$$
\hat\sigma_k^2 = \frac{1}{I-k-1} \sum_{i=1}^{I-k} C_{i,k} \left( \frac{C_{i,k+1}}{C_{i,k}} - \hat f_k \right)^2
$$

The last step has only one observation, so Mack extrapolates, taking $\hat\sigma_{I-1}^2$ as the smallest of $\hat\sigma_{I-2}^4 / \hat\sigma_{I-3}^2$, $\hat\sigma_{I-3}^2$ and $\hat\sigma_{I-2}^2$. To shorten what follows, write

$$
q_k = \frac{\hat\sigma_k^2}{\hat f_k^2}
$$

which measures how unreliable step $k$ is. The estimated mean squared error of the reserve for origin year $i$ is then

$$
\mathrm{mse}(\hat R_i) = \hat C_{i,I}^2 \sum_{k=a_i}^{I-1} q_k \left( \frac{1}{\hat C_{i,k}} + \frac{1}{S_k} \right)
$$

where $\hat C_{i,k}$ is the known amount when $k = a_i$. Its square root is the standard error.

The two terms in brackets have different meanings. The first is **process** error: even with perfect factors, future claims would vary, and by relatively more when the amount is small. The second is **estimation** error: the factors came from limited data, and $S_k$ is how much data there was. The sum runs over every remaining step, because this is the view to ultimate.

The origin years share the same estimated factors, so their errors are linked, and the total needs an extra term:

$$
\mathrm{mse}(\hat R) = \sum_{i=2}^{I} \mathrm{mse}(\hat R_i) + 2 \sum_{i=2}^{I-1} \hat C_{i,I} \left( \sum_{j=i+1}^{I} \hat C_{j,I} \right) \sum_{k=a_i}^{I-1} \frac{q_k}{S_k}
$$

Only the estimation error appears in the extra term. Mack notes that calendar-year effects, such as a change in claims handling, can break the independence assumption. They hit every origin year at once, and the formula does not see them.

### A.3 Merz and Wüthrich: The Standard Error Over One Year

Merz and Wüthrich keep Mack's assumptions and ask a different question: how far might the *estimate* move once next year's payments are known? That movement is the claims development result, whose expected value today is zero. We give their result in the linear approximation they use, rewritten from their equations 3.17 and 3.18 into the notation above ([Merz and Wüthrich, 2008][mw08]).

Next year adds one more observation to each factor. The data behind factor $k$ then become

$$
S_k^{+} = S_k + C_{I+1-k,k}
$$

where $C_{I+1-k,k}$ is the amount now at the end of column $k$. For one origin year, define

$$
E_i = \frac{q_{a_i}}{S_{a_i}} + \sum_{k=a_i+1}^{I-1} \frac{C_{I+1-k,k}}{S_k^{+}} \cdot \frac{q_k}{S_k}
$$

Then the mean squared error of the one-year result, measured around zero, is

$$
\mathrm{mse}_i = \hat C_{i,I}^2 \left( \frac{q_{a_i}}{C_{i,a_i}} + E_i \right)
$$

and for all origin years together it is

$$
\mathrm{mse} = \sum_{i=2}^{I} \mathrm{mse}_i + 2 \sum_{i=2}^{I-1} \hat C_{i,I} \left( \sum_{j=i+1}^{I} \hat C_{j,I} \right) E_i
$$

Set beside Mack's formula, this shows what changes with the horizon. Process error is counted for the next step only, because only next year's payments will be seen. Estimation error is counted in full for the next step. For later steps it is multiplied by a fraction below 1, the share of the enlarged data that next year's new observation represents. The rest of the uncertainty has not gone away. It will emerge in later years, and in a later paper Merz and Wüthrich showed that the one-year mean squared errors, added up over the whole run-off, return Mack's total ([England, Verrall and Wüthrich, section 3.3][evw]).

The table shows both results for the triangle in the 2008 paper, in the units of its Table 4.

| Origin year in the paper | Reserve | One-year standard error | Ultimate standard error |
|---|---:|---:|---:|
| 6 | 187,084 | 20,954 | 35,967 |
| 7 | 411,864 | 28,119 | 45,090 |
| 8 (youngest) | 1,433,505 | 53,320 | 69,552 |
| All years, including those not shown | 2,237,826 | 81,080 | 108,401 |

We recomputed these from the published triangle with the formulas above, and they agree to within one unit. Over one year the standard error is 3.6% of the reserve, and to ultimate 4.8%.

Both formulas give a standard error, not a distribution. To reach a 99.5% VaR, a curve such as a lognormal has to be fitted, and that choice is the modeller's.

### A.4 The Bootstrap

The version most often described is built on the **over-dispersed Poisson** model, in which the variance of each payment is a constant multiple of its mean. The steps below follow Leong, Wang and Chen, who took them from England and Verrall ([section 4][lwc]). Here $x$ is an actual *incremental* payment, the amount paid in one development year, and $m$ is the corresponding fitted value.

1. **Fit.** Calculate the chain ladder factors. Starting from the latest amounts, work backwards to find what the past would have looked like had it followed the factors exactly. The differences between columns are the fitted values $m$.
2. **Measure the misfit.** For each past cell, calculate the residual $r = (x - m) / \sqrt{m}$.
3. **Estimate the spread.** With $n$ cells and $p$ fitted parameters ($2I - 1$ for a full triangle), the scale parameter is $\phi = \sum r^2 / (n - p)$. Multiply each residual by $\sqrt{n / (n - p)}$ to allow for the parameters used.
4. **Resample.** Draw residuals $r^{\ast}$ at random, with replacement, and build an alternative past: $x^{\ast} = m + r^{\ast} \sqrt{m}$.
5. **Refit.** Apply the chain ladder to the alternative past and project its future payments. The variation at this stage is estimation error.
6. **Add process error.** Replace each projected payment $\mu$ by a random draw with mean $\mu$ and variance $\phi\mu$. A gamma distribution is commonly used.
7. **Add up** the future payments and store the total. Repeat steps 4 to 7 thousands of times.

The stored totals form a full distribution of the ultimate cost, from which any percentile can be read. That convenience should not be mistaken for evidence about the tail. Every alternative past is made from the residuals of one triangle, so nothing beyond the rescaled residuals already seen can enter at step 4.

A bootstrap can also be built on Mack's model, and its standard deviation then matches Mack's formula. Adding one simulated year of payments and refitting the chain ladder gives the re-reserving method of section 6.4, which matches Merz and Wüthrich in the same way ([England, Verrall and Wüthrich, sections 2.2 and 3.2][evw]).

### A.5 What None of Them Includes

All three methods share the same blind spots. They describe variation around the chain ladder, and assume that the chain ladder is right. They allow for no positive link between origin years beyond shared factors. They have no knowledge of claims that develop after the last column, or of events absent from the triangle. In a capital model each is a starting point, to be adjusted in the light of section 6.4 and Part 8.

## Appendix B. Other Regimes

This appendix expands the table in section 3.5. Each entry says what is measured, how, and what room there is for an insurer's own model. The position is as of 22 December 2026.

### B.1 European Union: Solvency II

EU law is the parent of the UK rules, and the core is still the same. The SCR is the 99.5% VaR of basic own funds over one year, covering existing business and the next 12 months' new business ([Article 101][eudir]). It may be calculated by formula or by a full or partial internal model ([Article 112][eudir]), and every insurer carries out an ORSA ([Article 45][eudir]).

The differences lie around that core:

- **Model tests.** An EU model must still show, at least once a year, that its risk categories explain the firm's actual profits and losses ([Article 123][eudir]). The UK has deleted that test.
- **The minimum.** The Directive says that the formula behind the MCR is calibrated to an 85% VaR over one year ([Article 129][eudir]). The UK rules make no such statement.
- **The risk margin.** From 30 January 2027 the EU cost of capital is 4.75% ([Directive 2025/2][dir2025]), against 4% in the UK.

The same date brings in a wider set of amendments. They include new standard formula parameters for natural catastrophes, a revised treatment of interest rate risk and lighter rules for small and simple insurers ([Commission summary][ecqa]; [Delegated Regulation 2026/269][dr2026]). We have not analysed the new parameters.

### B.2 United States: Risk-Based Capital

US insurers are supervised by the states, using a common formula maintained by the National Association of Insurance Commissioners. For property and casualty business it is ([2026 instructions, PR030 to PR032][rbc]):

$$
R_0 + \sqrt{R_1^2 + R_2^2 + R_3^2 + R_4^2 + R_5^2 + R_{\mathrm{cat}}^2}
$$

The terms are charges for affiliated insurers and some other items, such as those held off the balance sheet ($R_0$), fixed income ($R_1$), equity ($R_2$), credit ($R_3$), reserves ($R_4$), net written premium ($R_5$) and catastrophe ($R_{\mathrm{cat}}$). A charge for operational risk, 3% before offsets, is added to the total. The square root treats every term inside it as uncorrelated with the others.

The result feeds a series of triggers. Half of it is the Authorised Control Level, and the regulator's powers grow as capital falls through multiples of that level ([Model Act 312][naic312]):

| Capital falls below | Multiple of Authorised Control Level | What follows |
|---|---:|---|
| Company Action Level | 200% | The insurer submits a plan |
| Regulatory Action Level | 150% | The regulator must also examine the insurer and then order the corrective action it judges necessary |
| Authorised Control Level | 100% | The regulator may take control |
| Mandatory Control Level | 70% | The regulator must act, normally by taking control |

The first line equals the full result of the formula, since 200% of half is the whole. A property and casualty insurer between 200% and 300% must also submit a plan if it fails a trend test. The purpose is to identify weakly capitalised companies ([instructions, preamble][rbc]), not to say how much capital is ideal. No confidence level is stated for the total. Models enter through the catastrophe charge, which uses the modelled 1-in-100 loss for earthquake, hurricane and wildfire. An insurer may use its own catastrophe model there, with the regulator's written permission ([instructions, PR027][rbc]).

### B.3 Bermuda: BSCR

Bermuda's regime has three layers ([Skadden guide][skadb]). A minimum solvency margin is the floor. Above it is the **Enhanced Capital Requirement**, calculated either with the regulator's own model, the Bermuda Solvency Capital Requirement (BSCR), or with an approved internal model. Above that is a target of 120% of the requirement. The target is not itself a legal requirement, but falling below it brings closer monitoring and a plan to recover ([group handbook, A1.2][bmahb]).

The regulator describes the standard as a 99% TVaR over one year ([solvency rules][bmar]). The BSCR reaches it by a route a UK reader will recognise: charges by risk, joined by a prescribed correlation matrix. For the largest commercial insurers the correlation of property and casualty risk is 0.5 with credit risk and 0.125 with market risk ([paragraph 14, Table A][bmar]). The operational charge for groups runs from 1% to 10% of the total, depending on how well the group scores on governance and risk management ([handbook, C27.7][bmahb]).

### B.4 Switzerland: Swiss Solvency Test

The Swiss Solvency Test has been in force since 2011 ([FINMA][finma]). It compares risk-bearing capital with **target capital**, which is based on the expected shortfall of the change in risk-bearing capital over 12 months. Expected shortfall is another name for TVaR, and the level is set by the average of the worst outcomes with a total probability of 1% ([Insurance Supervision Ordinance, Articles 22, 35 and 36][os]). So the measure is a 99% TVaR.

How does that compare with a 99.5% VaR? On a normal curve they nearly agree, at 2.67 and 2.58 standard deviations above the mean. On the lognormal curve fitted to our example in section 2.3 they are £151.0m and £147.3m.

The Swiss rules also reverse the UK's emphasis on choice. The supervisor allows an internal model only if its standard models do not reflect the insurer's risks well enough ([Article 46][os]).

### B.5 International Groups: the ICS

The International Association of Insurance Supervisors adopted its Insurance Capital Standard (ICS) in December 2024. It applies to internationally active insurance groups, of which 59 had then been identified, and is meant as a common group-wide requirement ([announcement][iais]). Its target is a 99.5% VaR of qualifying capital over one year ([paragraph L1-80][ics]). Internal models are one of two "other methods" that the group's supervisor may allow ([paragraphs L1-151 to L1-154][ics]).

The standard takes effect through each country's own rules. The association planned a first round of self-assessments in 2026, and detailed reviews of each jurisdiction from 2027. The United States intends to use a different approach, which adds up the requirements of a group's separate companies. The association judged that this provides a basis for comparable outcomes, with some points still to be resolved ([announcement][iais]).

## Appendix C. Lloyd's Calendar and Thresholds

These tables are for reference, and support sections 3.4, 9.1 and 9.5. They are as of 22 December 2026. Lloyd's resets the dates every year and can change the thresholds, so check its [business timetable][ltt] before relying on any of them. A **year of account** is the year in which a policy starts. Its capital is set in the autumn before.

### C.1 The Annual Cycle

The table shows two cycles. "Plan" is the Syndicate Business Forecast and "return" is the Lloyd's Capital Return, which carries the one-year and ultimate SCRs.

| Step | 2026 year of account | 2027 year of account |
|---|---|---|
| Letter assigning each syndicate to a phase | Week of 26 May 2025 | By week of 25 May 2026 |
| Optional early submissions, not reviewed | July 2025 | 6 to 24 July 2026 |
| Phase 1, non-aligned syndicates: plan, then return | 1 and 4 September 2025 | 1 and 4 September 2026 |
| Phase 2, aligned, with letters of credit | 15 and 18 September 2025 | 14 and 17 September 2026 |
| Phase 3, aligned, without letters of credit | 29 September and 2 October 2025 | 28 September and 1 October 2026 |
| Validation report and annual attestation | One week after the return | One week after the return |
| Feedback on deferred reviews | End of January 2026 | 31 January 2027 |
| Re-assessment on the year-end position | March 2026 | 1 March 2027 |
| Annual capital statement to members | 16 April 2026 | 14 April 2027 |
| Members' shortfalls made good | 22 June 2026 | 18 June 2027 |

An aligned syndicate has a single member, or members dedicated to it. Phase 2 syndicates could ask to use the Phase 3 dates for 2027, subject to Lloyd's approval. *Sources: [Y5456][y5456], [Y5462][y5462] and [2026 instructions][lcr26] for 2026; [Y5481][y5481], [2027 instructions, sections 3.1 and 4.1][lcr27] and [business timetable][ltt] for 2027.*

### C.2 Deadlines for Model Changes

The next table gives the recurring deadlines for major changes to a syndicate's model. The 2027 dates are worked out from the rule, except the last, which Lloyd's stated.

| Step | Rule | In 2027 |
|---|---|---|
| Notice of a planned major change | Third Monday in January | 18 January |
| Change to platform or method, for the March re-assessment | First Thursday in January | 7 January |
| Change to platform or method, for the autumn return | Third Thursday in June | 17 June |
| Application for a partial internal model, for 2028 capital | Indicative, April 2026 | 31 March; for a move from a full model, a later date in the second quarter |

*Sources: [Model Change Guidance, section 4][lmcg]; [capital briefing, slides 25 and 27][lbrief].*

### C.3 Thresholds

This table collects the numbers that trigger an action. "Capital" means the ultimate SCR unless stated.

| Subject | Threshold | Effect |
|---|---|---|
| Economic uplift | "Currently 35%" ([Member Guidance][mcg27]) | Added to the ultimate SCR |
| Capital moves during the year | More than 10%, before exchange rate and reinsurance contract boundary effects | Tell Lloyd's; a new return is usually needed ([Capital Guidance, §5.4 and §5.6][lcg]) |
| Plan resubmitted, capital rises | Under 5% | No update |
| | 5% to 10% | New return, or an adjustment by Lloyd's |
| | Over 10% | New return ([Capital Guidance, §5.3][lcg]) |
| Plan resubmitted, capital falls | Under 10% | New return optional; no reduction without one |
| | Over 10% | New return, or as agreed with Lloyd's ([Capital Guidance, §5.3][lcg]; [2027 instructions, §3.6][lcr27]) |
| Quarterly corridor test | Member's assets below 90% of adjusted requirement | Member adds funds, unless the shortfall is trivial |
| | Above 110% | Surplus may be released ([Capital Guidance, §5.5][lcg]; [Member Guidance, §6.3][mcg27]) |
| Fast Track review | Ultimate SCR over £1bn | Not available |
| | Stress relative to exposure falls by more than 10% overall, or 20% for premium or reserve risk, or the ratio of one-year to ultimate stress falls by more than 20% | Normally not available ([2027 instructions, §4.1][lcr27]) |
| Major model change, net total | Trigger expected between 10% and 15% of SCR, on each horizon | Needs permission |
| Major model change, ignoring signs | Trigger no more than twice the net one | Needs permission ([Model Change Guidance, §2.3][lmcg]) |
| Model limitation adjustments | More than 10% of SCR in total | Taken as a sign of possible non-compliance ([Capital Guidance, §4.11][lcg]) |
| Loading for weak controls | Starting point 10% of ultimate SCR | Added by Lloyd's |
| Loading for non-compliance with Solvency UK | Usually 20% of ultimate SCR | Added by Lloyd's ([2027 instructions, §4.3][lcr27]) |
| Partial model pilot | Each simplified risk under 15% of total risk, all under 30% | Eligible, on the April 2026 terms ([capital briefing, slide 26][lbrief]) |

## Appendix D. Glossary

The table gives short meanings, as the terms are used in this report, and the section that explains each one.

| Term | Meaning | See |
|---|---|---|
| Aggregate curve | The chance that a year's total catastrophe loss exceeds a given amount | 6.2 |
| Allocation | Dividing the firm's required capital between its lines or risks | 4.3 |
| Attritional losses | The mass of small claims that turn up every year | 5.2 |
| Back-testing | Comparing what the model said with what happened | 9.4 |
| Best estimate | The probability-weighted average of possible outcomes, neither prudent nor hopeful | 2.1 |
| Bootstrap | Reshuffling past deviations to build a distribution of future claim payments | 6.4 |
| Capital | The owners' funds that absorb losses beyond those expected | 1.1 |
| Chain ladder | Projecting unfinished claims from the way earlier years developed | 6.4 |
| Claims development result | The change over a year in the estimated cost of old claims | 2.4 |
| Coefficient of variation | The standard deviation divided by the mean | 2.3 |
| Copula | A recipe for pairing the ranks of different risks' outcomes | 7.2 |
| Co-TVaR | A line's average loss in the firm's worst years, used to allocate capital | 4.3 |
| Coverage ratio | Own funds that count, divided by the requirement | 2.1 |
| Diversification | The amount by which the whole needs less capital than the sum of its parts | 1.2 |
| Economic Capital Assessment | At Lloyd's only: the ultimate SCR plus an uplift | 2.5 |
| Economic scenario generator (ESG) | A model of interest rates, inflation and markets, simulated together | 6.5 |
| Emergence factor | The share of an ultimate surprise that is recognised within one year | 6.4 |
| ENIDs | Events not in data: possible events absent from the record | 8.1 |
| Event loss table | A list of modelled events with their rates and losses | 6.2 |
| Frequency-severity model | Drawing the number of claims, then the size of each | 6.1 |
| Internal model | The kernel and the data, processes, governance and use around it | 1.3 |
| Kernel | The simulation engine | 1.3 |
| Layer | Reinsurance that pays the part of a loss between two amounts | 6.3 |
| Loss ratio | Claims as a share of premium | 4.1 |
| Managing agent | The company that runs a Lloyd's syndicate | 3.4 |
| MCR | Minimum Capital Requirement: the lower line, with the harsher consequences | 3.1 |
| Member | A provider of capital at Lloyd's | 3.4 |
| Model drift | The gradual weakening of modelled capital until it no longer reflects the risks | 9.4 |
| Model limitation adjustment | A firm's own correction, inside the model, for a known weakness | 9.5 |
| Model risk | The risk that a model is wrong, or is used for something it does not suit | 9.3 |
| Modelling platform | Software that supplies the simulation engine and insurance parts from which a capital model is built | 9.7 |
| Occurrence curve | The chance that a year's largest single event exceeds a given amount | 6.2 |
| ORSA | Own Risk and Solvency Assessment: the firm's view of its needs in its own terms | 3.3 |
| Own funds | Assets less liabilities at regulatory values, plus some subordinated debt: capital held | 2.1 |
| Parameter uncertainty | Not knowing the right values for the curves used | 8.3 |
| PRA | Prudential Regulation Authority, which supervises UK insurers | 1.1 |
| Quota share | Reinsurance that takes a fixed share of every loss | 6.3 |
| Reinstatement premium | The charge for restoring a cover after it has paid | 6.3 |
| Re-reserving | Finding one-year reserve risk by simulating a year and estimating again | 6.4 |
| Reserves | Money set aside for claims from past events | 1.1 |
| Return period | One divided by the yearly chance of a loss that large | 2.3 |
| Reverse stress test | Starting from business failure and asking what could cause it | 9.4 |
| Risk appetite | The amount of risk a board is willing to run | 4.1 |
| Risk margin | The addition to the best estimate for the cost of holding capital against it | 2.1 |
| RORAC | Expected profit divided by allocated capital | 4.4 |
| SCR | Solvency Capital Requirement: 99.5% VaR of basic own funds over one year | 3.1 |
| Shared driver | A variable, simulated once a year, that affects several risks | 7.2 |
| Simulated year | One complete imagined version of the coming year | 1.2 |
| Simulation error | The part of the answer that depends on which random numbers were drawn | 8.4 |
| Spread VaR | Contributions to VaR averaged over a band of simulations around it | 7.4 |
| Standard formula | The prescribed calculation of the SCR | 3.2 |
| Subadditivity | The property that a whole is never riskier than the sum of its parts | 2.2 |
| Syndicate | A group of Lloyd's members that accepts risks together | 3.4 |
| Tail dependence | How far two risks still go wrong together in ever more extreme conditions | 7.2 |
| Teaching level | This report's invented yardstick: 90% TVaR, less premium, on one year of new business | 2.2 |
| Technical provisions | The regulatory value of an insurer's obligations: best estimate plus risk margin | 2.1 |
| TVaR | Tail Value at Risk: the average loss beyond a confidence level | 2.2 |
| Ultimate | Followed until the last claim is settled | 2.4 |
| Use test | The rule that a permitted model must play an important role in running the firm | 9.6 |
| Validation | The regular, independent attempt to find fault with a model | 9.4 |
| VaR | Value at Risk: the loss not exceeded at a given confidence level | 2.2 |
| Year loss table | A list of simulated years with the events and losses in each | 6.2 |
| Year of account | At Lloyd's, the year in which a policy starts | Appendix C |

## Appendix E. Sources and Open Points

The links in the text lead to the sources listed here. We opened every one of these sources, unless the entry says that only an abstract was read or that a video was not watched. Textbooks are cited in full where they are used.

### E.1 Sources

**UK rules and legislation.** [PRA Rulebook, SCR: Internal Models][im]; [PRA Rulebook, SCR: General Provisions][scr]; [PRA Rulebook, SCR: Standard Formula][sf]; [PRA Rulebook, Minimum Capital Requirement][mcr]; [PRA Rulebook, Own Funds][of]; [PRA Rulebook, Technical Provisions][tp]; [PRA Rulebook, Technical Provisions: Further Requirements][tpfr]; [PRA Rulebook, Valuation][val]; [PRA Rulebook, Conditions Governing Business][cgb]; [PRA Rulebook, Undertakings in Difficulty][uid]; [PRA Rulebook, Investments][inv]; [PRA2026/30, instrument amending the own funds rules][ps22i]; [Risk margin regulations, SI 2023/1346][sirm]; [HMRC, General Insurance Manual, GIM10150][hmrc].

**PRA, Bank of England, FCA and FRC documents.** [PRA's approach to insurance supervision, 2023][praapp]; [SS1/24, internal model requirements][ss124]; [SS17/16, internal models: assessment, model change and the role of non-executive directors][ss1716]; [SS26/15, ORSA and the ultimate time horizon, October 2018][ss26]; [SS26/15, web page with the text in force from 31 December 2026][ssp]; [LIAF03/26, finalising the revised SS26/15, December 2026][liaf]; [SS5/25, climate-related risks][ss525]; [SS1/23, model risk management principles for banks][ss123]; [Statement of policy, internal model permissions and monitoring][sop324]; [PS2/24, review of Solvency II][ps224]; [PS15/24, restatement of assimilated law][ps1524]; [Letter on cyber underwriting risk, January 2019][pra19cy]; [Insurance stress test 2022, feedback letter][gist22]; [Letter on the claims inflation thematic review, June 2023][pra23jun]; [Letter on underwriting profit in internal models, December 2023][pra23dec]; [Insurance supervision priorities, 2024][pra24]; [Insurance supervision priorities, 2025][pra25]; [Insurance supervision priorities, 2026][pra26]; [PRA Annual Report 2025/26][praar26]; [DyGIST 2026 results][dygist]; [David Rule, *Model use and misuse*, 2019][rule19]; [Charlotte Gerken, *The fox and the hedgehog*, 2020][gerken20]; [Shoib Khan, *It's not the plane, it's the pilot*, 2023][khan23]; [Procyclicality Working Group, discussion paper, 2014][procyc]; [Artificial intelligence in UK financial services, 2026][ai26]; [PRA insurance aggregate annual data][pradata]; [Bank of England terms, including the Open Government Licence][boelegal]; [PRA technical information on risk-free rates][ti]; [FCA, business interruption test case, 2021][fcabi]; [FRC, TAS 100][tas100]; [FRC, TAS 200][tas200]; [FRC, Technical Actuarial Guidance: Models][tagm].

**Lloyd's.** [Capital Guidance, April 2026][lcg]; [Internal Model Validation Guidance, April 2026][lval]; [Model Change Guidance, April 2026][lmcg]; [Capital briefing slides, April 2026][lbrief]; [Solvency and Financial Condition Report 2025][lsfcr25]; [Member Capital Guidance 2027][mcg27]; [Lloyd's Capital Return instructions, 2027][lcr27]; [Lloyd's Capital Return instructions, 2026][lcr26]; [New Syndicate Capital Guidance, June 2026][lnsg]; [Climate risk market trends, July 2025][lclim]; [Business timetable][ltt]; [Market Bulletin Y5381, state-backed cyber attacks][y5381]; [Market Bulletin Y5456, 2026 planning and capital timetable][y5456]; [Market Bulletin Y5462, 2026 Economic Capital Assessment process][y5462]; [Market Bulletin Y5481, 2027 process][y5481].

**Other regimes.** [Solvency II Directive, consolidated][eudir]; [First non-life Directive, 73/239/EEC][dir73]; [Directive (EU) 2025/2][dir2025]; [Delegated Regulation (EU) 2026/269][dr2026]; [European Commission, questions and answers on the delegated regulation][ecqa]; [EIOPA, Solvency II][eiopa]; [Swiss Insurance Supervision Ordinance (in French)][os]; [FINMA, Swiss Solvency Test][finma]; [NAIC risk-based capital instructions, property and casualty, 2026][rbc]; [NAIC Model Act 312][naic312]; [NAIC, UK country comparison, 2009][naic09]; [Bermuda Monetary Authority, group instructions handbook, 2026][bmahb]; [Bermuda solvency requirement rules, Class 4 and Class 3B][bmar]; [Skadden, guide to the Bermuda regime][skadb]; [IAIS, announcement of the Insurance Capital Standard][iais]; [IAIS, Insurance Capital Standard texts][ics].

**Company reports, surveys and rating agencies.** [Direct Line, solvency report 2024][dlg24]; [RTTNews on Direct Line's capital model][dlgrev]; [Aviva, update on Direct Line's capital model, January 2026][avdl]; [Aviva, first-quarter trading update, May 2026][avq1]; [RSA, solvency report 2025][rsa25]; [British Gas Insurance, solvency report 2024][bgil24]; [Milliman, analysis of 2025 UK and Gibraltar solvency reports][mill26]; [Grant Thornton, capital modelling survey, 2024][gt24]; [LCP, capital modelling and validation report, July 2025][lcp25]; [Skadden, *A Guide to Solvency II*, chapter 9][skad9]; [AM Best, rating report on Lloyd's, 2026][amb]; [AM Best, capital model brochure, US][bcarus]; [Lockton Re, summary of the S&P capital model update][lock23]; [Guy Carpenter on legacy transactions][gc23]; [Internal Model Industry Forum, asset management at AIG][imif]; [Moody's, catastrophe modelling][mdy].

**Papers and monographs.** [Major and Mildenhall, CAS Monograph 15, 2026][mm26]; [Artzner and others, *Coherent Measures of Risk*, 1999 (abstract)][artz]; [Tasche, *Capital Allocation to Business Units and Sub-Portfolios: the Euler Principle*][tas]; [Venter, *Capital Allocation: An Opinionated Survey*, 2003][venter]; [Bodoff, *Capital Allocation by Percentile Layer*, 2008][bodoff]; [Mack on the chain ladder standard error, 1993][mack]; [Merz and Wüthrich, *Modelling the Claims Development Result*, 2008][mw08]; [England, Verrall and Wüthrich on lifetime and one-year reserve risk][evw]; [Leong, Wang and Chen, back-test of the bootstrap][lwc]; [Homer and Li, *Notes on Using Property Catastrophe Model Results*][homer]; [Sigona, catastrophe modelling overview, 2019][sigona]; [Conning, *A User's Guide to Economic Scenario Generation*][conning]; [Embrechts, McNeil and Straumann, *Correlation: Pitfalls and Alternatives*][ems]; [Life aggregation working party, *Simulation-based capital models*, 2017][kzm]; [Toller and others, risk drivers in capital modelling, November 2025][a7]; [Operational Risk Working Party, *Operational risk dependencies*][opd]; [Gerrard and Tsanakas, *Failure Probability Under Parameter Uncertainty*][gt11]; [*Expert judgement*, British Actuarial Journal, 2016 (abstract)][expert]; [*Difficult risks and capital models*, British Actuarial Journal, 2014 (abstract)][difficult]; [Model Risk Working Party, *Model risk: illuminating the black box*][blackbox]; [GIRO working party on internal model approval, draft paper, August 2012][giroim]; [GIRO working party, *Integrating Pricing and Capital Modelling*][crozet]; [Warthen and Sommer, *Dynamic Financial Modeling*, 1996][dfa96]; [Daykin and Hey, report of the Solvency Working Party, 1988][wp88].

**Past events.** [Bain, *Insurance Spirals and the Lloyd's Market*][lmx]; [Australian Treasury on HIH][hih]; [Insurance Journal on Katrina and catastrophe models, 2025][katrina]; [Swiss Re, *Lessons from recent major earthquakes*, 2012][swissre]; [Monetary Authority of Singapore speech on catastrophe risk, 2014][thai].

**Data and software.** [CAS loss reserving data from Schedule P][schedp]; [CAS terms of use][casterms]; [OasisPiWind][piwind]; [SynthETIC][synthetic]; [NetSimR][netsimr]; [Proteus Actuarial Library (PAL)][pal]; [ChainLadder][clrman]; [actuar][actuar]; [copula][copula]; [furrr options][furrr].

**Software vendors, products and licences (section 9.7).** [Insurance Journal on Igloo 5, 2017][igloo17]; [Insurance Business on Igloo Cloud, 2021][iglooc]; [Insurance Business on Igloo's leadership and client numbers, February 2026][igloo26]; [Aon, capital modelling solutions][aoncap]; [Aon, guide to ReMetrica, 2020][remint]; [Aon, ReMetrica version 8 product sheet, 2020][remv8]; [Aon, ReMetrica version 8 video, 2020 (not watched; listing and three stills only)][remvid]; [Aon, purchase of Tyche, March 2022][tychepr]; [Insurance Journal on the renaming of Guy Carpenter, September 2026][marshre]; [Marsh Re, capital modelling tools][metapage]; [Guy Carpenter, MetaRisk brochure, 2015][metabro]; [Reinsurance News on Risk Explorer, 2022][urs]; [Moody's, Risk Modeler (its video not watched)][riskmod]; [Verisk, launch of Synergy Studio, June 2026][synnews]; [Artemis on Synergy Studio][synart]; [Cotality, change of name from CoreLogic][cot]; [Cotality, Navigate][navigate]; [Wikipedia, Cotality][cotw]; [WTW, STAR RW brochure][starrw]; [Moody's, Scenario Generator][mdesg]; [Moody's on its actuarial products, December 2026][mdchange]; [Conning, GEMS][conesg]; [Insurance Journal on ResQ, 2024][resq24]; [Reinsurance News on Arius, 2024][arius]; [Oasis Loss Modelling Framework][oasis]; [Oasis user interface, repository][oasisui]; [Oasis user interface, guide, 2020][oasisguide]; [Oasis user interface, video, 2020 (not watched; listing and three stills only)][oasisvid]; [PAL, catastrophe notebook][palnb]; [aggregate][agg]; [chainladder for Python][chpy]; [About R][rabout]; package descriptions for [tidyverse][tvdesc], [furrr][furrrdesc], [actuar][actdesc], [copula][copdesc] and [ChainLadder][cldesc].

### E.2 Open Points

These are the claims that rest on weak or partial evidence, and the questions we could not answer, as of 22 December 2026.

| Point | Section | What would settle it |
|---|---|---|
| Lloyd's final terms and dates for partial internal models | 3.4, C.2, C.3 | Lloyd's final guidance, for which the April 2026 briefing gave the end of 2026 |
| The position after the 31 December 2026 deadline for adding limitation adjustments to a model change policy | 9.5 | The PRA Rulebook as it stands after that date |
| The PRA's "more evidence-based approach" to underwriting profit | 10.4 | A published proposal |
| Whether Direct Line's business has moved to Aviva's own model | 4.5 | An announcement from Aviva or the PRA |
| S&P's confidence levels and treatment of diversification, taken from a broker's summary | 2.5, 4.5 | S&P's own criteria |
| AM Best's levels, taken from a brochure for the US market | 2.5 | Its global criteria |
| How a model has shaped a decision to buy an insurer | 4.5 | A detailed public account |
| Whether pricing now follows capital models more than it did in the late 2000s | 4.4 | A recent survey |
| Cost of building a new model, for which we found no reliable figure | 9.2, 11.2 | Evidence from firms that have built one |
| Time to build one. The five-year figure is from 2007 and second-hand | 9.2, 11.2 | The original briefing, and something more recent |
| The period behind Grant Thornton's employee-years, which we take to be one year | 9.2 | The authors |
| How the commercial platforms look and work in use, which we know only from vendors' documents | 9.7 | Demonstrations, or a user's account |
| WTW's own description of Igloo, whose pages refused our requests | 9.7 | Reading the pages |
| What LCP's labels ICM and TCM stand for, and the exact shares behind its chart, which we read by eye | 9.7 | The authors |
| UK shares for reserving tools, and prices for any product, for which we found nothing public | 9.7 | A survey; the vendors |
| The values in Lloyd's Standard Model for new syndicates, which we have not checked | 11.2 | The spreadsheet |
| The new EU standard formula parameters, which we have not analysed | B.1 | A reading of the delegated regulation |
| How the R and Python packages perform, which we have not tested | 11.2 | A trial of each |
| Three papers read only in abstract, as marked in the list above | 2.2, 8.2, 10.2 | The full papers |
| Standard results credited to textbooks that we did not open | 2.2, 3.2, 6.1, 7.2, 8.4 | A check against the books |

Two wider cautions apply. Much of the detail on how models are built and tested comes from Lloyd's, because Lloyd's publishes the most, and practice elsewhere may differ. And the surveys rest on firms that chose to answer.

[a7]: https://vle.actuaries.org.uk/pluginfile.php/177091/mod_resource/content/1/A7.pdf
[actdesc]: https://cran.r-project.org/web/packages/actuar/DESCRIPTION
[actuar]: https://cran.r-project.org/web/packages/actuar/vignettes/risk.pdf
[agg]: https://github.com/mynl/aggregate
[ai26]: https://www.bankofengland.co.uk/report/2026/artificial-intelligence-in-uk-financial-services-2026
[amb]: https://web.ambest.com/docs/default-source/ratings/lloydsrating.pdf?sfvrsn=fee4217c_9
[aoncap]: https://www.aon.com/en/capabilities/strategy-and-technology-group/capital-modeling-solutions
[arius]: https://www.reinsurancene.ws/akur8-enhances-its-actuarial-capabilities-through-arius-acquisition/
[artz]: https://econpapers.repec.org/RePEc:bla:mathfi:v:9:y:1999:i:3:p:203-228
[avdl]: https://www.investegate.co.uk/announcement/rns/aviva--av./update-on-direct-line-capital-model/9334312
[avq1]: https://www.rns-pdf.londonstockexchange.com/rns/2384E_1-2026-5-13.pdf
[bcarus]: https://web.ambest.com/docs/default-source/brochures-kits/bcar-pc-us-brochure.pdf?sfvrsn=75e0c06e_15
[bgil24]: https://www.centrica.com/media/tukb0ick/bgil-sfcr-2024-final-signed.pdf
[blackbox]: https://web.actuaries.ie/sites/default/files/erm-resources/Model%20risk%20%E2%80%93%20illuminating%20the%20black%20box.pdf
[bmahb]: https://cdn.bma.bm/documents/2026-12-18-13-39-34-2026-Year-end-Insurance-Group-Instructions-Handbook.pdf
[bmar]: https://www.bma.bm/downloadPDF/documents/2026-10-20-16-35-34-Insurance-Prudential-Standrards-Class-4-and-Class-3B-Solvency-Requirement-Rules-2008.pdf
[bodoff]: https://casact.org/sites/default/files/database/forum_08wforum_bodoff_capital.pdf
[boelegal]: https://www.bankofengland.co.uk/legal
[casterms]: https://www.casact.org/terms-use
[cgb]: https://www.prarulebook.co.uk/pra-rules/conditions-governing-business
[chpy]: https://github.com/casact/chainladder-python
[cldesc]: https://cran.r-project.org/web/packages/ChainLadder/DESCRIPTION
[clrman]: https://cran.r-project.org/web/packages/ChainLadder/ChainLadder.pdf
[conesg]: https://www.conning.com/software-and-services/economic-scenario-generator
[conning]: https://www.casact.org/sites/default/files/2021-02/economic-scenario-generation-conning1020.pdf
[copdesc]: https://cran.r-project.org/web/packages/copula/DESCRIPTION
[copula]: https://cran.r-project.org/web/packages/copula/copula.pdf
[cot]: https://www.cotality.com/press-releases/meet-cotality
[cotw]: https://en.wikipedia.org/wiki/Cotality
[crozet]: https://www.actuaries.org.uk/system/files/documents/pdf/Crozet.pdf
[dfa96]: https://www.casact.org/sites/default/files/database/forum_96spforum_96spf291.pdf
[difficult]: https://www.cambridge.org/core/journals/british-actuarial-journal/article/abs/difficult-risks-and-capital-models/FF7A441C9F4FFC73E7030462C8E447AE
[dir2025]: http://publications.europa.eu/resource/celex/32025L0002
[dir73]: http://publications.europa.eu/resource/celex/31973L0239
[dlg24]: https://static.aviva.io/content/dam/aviva-corporate/documents/investors/pdfs/regulatoryreturns/DLG/31-Dec-2024-DLG-plc-single-Group-wide-SFCR.pdf
[dlgrev]: https://www.rttnews.com/3607738/aviva-shares-update-on-direct-line-capital-model.aspx
[dr2026]: http://publications.europa.eu/resource/celex/32026R0269
[dygist]: https://www.bankofengland.co.uk/prudential-regulation/publication/2026/november/dygist-2026
[ecqa]: https://finance.ec.europa.eu/news/questions-and-answers-solvency-ii-delegated-regulation-2025-10-29_en
[eiopa]: https://www.eiopa.europa.eu/browse/regulation-and-policy/solvency-ii_en
[ems]: https://people.math.ethz.ch/~embrecht/ftp/pitfalls.pdf
[eudir]: http://publications.europa.eu/resource/celex/02009L0138-20250117
[evw]: https://openaccess.city.ac.uk/id/eprint/21270/1/On%20the%20lifetime%20and%20one%20year%20views%20of%20reserve%20risk%2011%20Jan%202019.pdf
[expert]: https://www.cambridge.org/core/journals/british-actuarial-journal/article/expert-judgement/8466B3A9CCE93865C8D0B5DBB1D048FF
[fcabi]: https://www.fca.org.uk/news/press-releases/supreme-court-judgment-business-interruption-insurance-test-case
[finma]: https://www.finma.ch/en/supervision/insurers/cross-sectoral-tools/swiss-solvency-test-sst/
[furrr]: https://furrr.futureverse.org/reference/furrr_options.html
[furrrdesc]: https://cran.r-project.org/web/packages/furrr/DESCRIPTION
[gc23]: https://www.guycarp.com/insights/2023/12/legacy-transactions-and-their-capital-benefit-for-insurers.html
[gerken20]: https://www.bankofengland.co.uk/speech/2020/charlotte-gerken-insurance-risk-and-capital-emea-2020
[giroim]: http://insightriskconsulting.co.uk/wp-content/uploads/2021/09/practical-issues-solvency-ii.pdf
[gist22]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/letter/2023/insurance-stress-test-2022-feedback.pdf
[gt11]: https://openaccess.city.ac.uk/id/eprint/5979/1/GerrardTsanakas2011.pdf
[gt24]: https://www.grantthornton.co.uk/globalassets/1.-member-firms/united-kingdom/pdf/publication/2024/annual-capital-modelling-survey-2024.pdf
[hih]: https://treasury.gov.au/publication/economic-roundup-issue-1-2015/economic-roundup-issue-1/the-hih-claims-support-scheme/2-the-rise-and-fall-of-hih-insurance-group
[hmrc]: https://www.gov.uk/hmrc-internal-manuals/general-insurance-manual/gim10150
[homer]: https://www.casact.org/sites/default/files/2021-02/2017_most-practical-paper_homer-li.pdf
[iais]: https://www.iais.org/2024/12/iais-adopts-insurance-capital-standard-and-other-enhancements-to-its-global-standards-to-promote-a-resilient-insurance-sector/
[ics]: https://www.iais.org/uploads/2025/12/ICS-level-1-and-level-2-texts.pdf
[igloo17]: https://www.insurancejournal.com/news/international/2017/11/30/472703.htm
[igloo26]: https://www.insurancebusinessmag.com/uk/news/breaking-news/wtw-elevates-igloo-vet-lewkowicz-to-global-pandc-capital-modelling-chief-566242.aspx
[iglooc]: https://www.insurancebusinessmag.com/uk/news/technology/wtw-launches-new-cloudbased-modelling-solution-256811.aspx
[im]: https://www.prarulebook.co.uk/pra-rules/solvency-capital-requirement---internal-models
[imif]: https://www.theirm.org/media/8532/imif-asset-management-in-general-insurance.pdf
[inv]: https://www.prarulebook.co.uk/pra-rules/investments
[katrina]: https://www.insurancejournal.com/news/national/2025/08/29/836870.htm
[khan23]: https://www.bankofengland.co.uk/speech/2023/march/shoib-khan-speech-at-the-westminster-business-forum-on-risk-management
[kzm]: https://www.cambridge.org/core/services/aop-cambridge-core/content/view/863B98FAE3774A70A7BE8307A5BAC891/S1357321717000071a.pdf/div-class-title-simulation-based-capital-models-testing-justifying-and-communicating-choices-a-report-from-the-life-aggregation-and-simulation-techniques-working-party-div.pdf
[lbrief]: https://assets.lloyds.com/media-651c0e64-c1d0-4f97-90f7-883c69fe2ef2/5937fa3f-4047-4ac4-ab6b-7d4ec9173662/Capital%20Briefing%20Slides%202026_.pdf
[lcg]: <https://assets.lloyds.com/media-651c0e64-c1d0-4f97-90f7-883c69fe2ef2/98e644ce-bc42-48ca-a574-f2446b3af301/Lloyd's%20Capital%20Guidance%20-%20April%202026%20FINAL.pdf>
[lclim]: https://assets.lloyds.com/media-651c0e64-c1d0-4f97-90f7-883c69fe2ef2/1cec7cba-a0b3-4744-b9e0-2a21f0558f57/Climate%20Risk%20-%20Market%20Trends%20-%20Published.pdf
[lcp25]: https://insights.lcp.com/rs/032-PAO-331/images/LCP-Market-Insights-Report-%20Capital-Modelling-and-Validation-July-2025.pdf
[lcr26]: https://assets.lloyds.com/media-651c0e64-c1d0-4f97-90f7-883c69fe2ef2/d04237b0-2b4e-43dd-818a-50d5b10488ff/LCR%202026%20YOA%20Instructions.pdf
[lcr27]: <https://assets.lloyds.com/media-651c0e64-c1d0-4f97-90f7-883c69fe2ef2/819e7fad-47d9-4e97-838c-a80ffe8d216f/LCR%202027%20YOA%20Instructions%20(1).pdf>
[liaf]: https://www.bankofengland.co.uk/prudential-regulation/publication/2026/december/low-impact-amendments-finalisation-december-2026
[lmcg]: https://assets.lloyds.com/media-651c0e64-c1d0-4f97-90f7-883c69fe2ef2/7a3704c2-1148-4478-bbf4-5b56d801e435/Model%20Change%20Guidance%20-%20April%202026%20FINAL.pdf
[lmx]: https://www.gla.ac.uk/media/media_219037_en.pdf
[lnsg]: https://www.lloyds.com/new-syndicate-guidance.pdf
[lock23]: https://assets.ctfassets.net/zr7mmeciv2ps/5pLhtTry0q9zNYtt5LaN14/9b9a56044e74fb66cdb662b89a689619/Lockton_Re_SP_Capital_Model_Summary_LinkedIn.pdf
[lsfcr25]: <https://assets.lloyds.com/media-651c0e64-c1d0-4f97-90f7-883c69fe2ef2/dae999dc-d31c-45f8-b0d0-1fe85845afcc/Lloyd's%20of%20London%20-%20SFCR%202025%20.pdf>
[ltt]: https://www.lloyds.com/market-resources/business-timetable
[lval]: https://assets.lloyds.com/media-651c0e64-c1d0-4f97-90f7-883c69fe2ef2/81508fa3-aede-4faa-b696-c4af20d6e9ea/Internal%20Model%20Validation%20Guidance%20-%20April%202026%20FINAL.pdf
[lwc]: https://casact.org/sites/default/files/database/forum_12sumforum_leong_wang_chen.pdf
[mack]: https://www.casact.org/sites/default/files/database/astin_vol23no2_213.pdf
[marshre]: https://www.insurancejournal.com/news/international/2026/09/01/883528.htm
[mcg27]: https://www.lloyds.com/member-capital-guidance-2027.pdf
[mcr]: https://www.prarulebook.co.uk/pra-rules/minimum-capital-requirement
[mdchange]: https://www.moodys.com/web/en/us/insights/insurance/supporting-clients-through-change-moodys-actuarial-solutions-recognized-by-chartis-and-InsuranceERM.html
[mdesg]: https://www.moodys.com/web/en/us/solutions/capital-management/actuarial-modeling/scenario-generator.html
[mdy]: https://www.moodys.com/web/en/us/capabilities/catastrophe-modeling.html
[metabro]: https://www.guycarp.com/content/dam/guycarp/en/documents/dynamic-content/MetaRisk_Brochure.pdf
[metapage]: https://www.guycarp.com/solutions/capabilities/strategic-advisory/capital-modeling.html
[mill26]: https://media.milliman.com/v1/media/edge/images/millimaninc5660-milliman6442-prod27d5-0001/media/Milliman/PDFs/2026-Articles/8-21-26_UK-Gibraltar-Nonlife-SFCR-report-YE2025.pdf
[mm26]: https://www.casact.org/sites/default/files/2026-01/CAS_Monograph_15_-_Intro_to_Capital_Modeling.pdf
[mw08]: https://www.casact.org/sites/default/files/database/forum_08fforum_21merz_wuetrich.pdf
[naic09]: https://content.naic.org/sites/default/files/inline-files/committees_smi_int_solvency_uk.pdf
[naic312]: https://content.naic.org/sites/default/files/model-law-312.pdf
[navigate]: https://www.cotality.com/uk/solutions/catastrophe-risk-management
[netsimr]: https://cran.r-project.org/web/packages/NetSimR/DESCRIPTION
[oasis]: https://github.com/OasisLMF/OasisLMF
[oasisguide]: https://github.com/OasisLMF/OasisUI/raw/HEAD/documentation/Oasis_UI_Guide.pdf
[oasisui]: https://github.com/OasisLMF/OasisUI
[oasisvid]: https://www.youtube.com/watch?v=tHRetuhpQzA
[of]: https://www.prarulebook.co.uk/pra-rules/own-funds
[opd]: https://www.actuaries.org.uk/system/files/field/document/Operational%20Risk%20Dependency%20Paper.pdf
[os]: https://fedlex.data.admin.ch/filestore/fedlex.data.admin.ch/eli/cc/2005/735/20260226/fr/html/fedlex-data-admin-ch-eli-cc-2005-735-20260226-fr-html-2.html
[pal]: https://github.com/ProteusLLP/proteusllp-actuarial-library
[palnb]: https://github.com/ProteusLLP/proteusllp-actuarial-library/blob/HEAD/examples/example_catastrophes.ipynb
[piwind]: https://raw.githubusercontent.com/OasisLMF/OasisPiWind/HEAD/README.md
[pra19cy]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/letter/2019/cyber-underwriting-risk-follow-up-survey-results.pdf
[pra23dec]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/letter/2023/december/underwriting-profit-allowed-for-in-internal-models-for-general-insurance.pdf
[pra23jun]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/letter/2023/june/insights-from-thematic-review.pdf
[pra24]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/letter/2024/insurance-supervision-2024-priorities.pdf
[pra25]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/letter/2025/insurance-supervision-2025-priorities.pdf
[pra26]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/publication/2026/insurance-supervision-2026-priorities.pdf
[praapp]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/approach/insurance-approach-2023.pdf
[praar26]: https://www.bankofengland.co.uk/prudential-regulation/publication/2026/june/pra-annual-report-2025-26
[pradata]: https://www.bankofengland.co.uk/statistics/insurance-aggregate-annual-data-report
[procyc]: https://www.bankofengland.co.uk/-/media/boe/files/news/2014/july/boe-and-procyclicality-working-group-discussion-paper.pdf
[ps1524]: https://www.bankofengland.co.uk/prudential-regulation/publication/2024/november/review-of-solvency-ii-restatement-of-assimilated-law-policy-statement
[ps224]: https://www.bankofengland.co.uk/prudential-regulation/publication/2024/february/review-of-solvency-ii-adapting-to-the-uk-insurance-market-policy-statement
[ps22i]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/policy-statement/2026/december/ps2226app1.pdf
[rabout]: https://www.r-project.org/about.html
[rbc]: https://www.in.gov/idoi/files/2026%20RBC%20Property%20-%20Final.pdf
[remint]: https://www.aon.com.au/reinsurance/getmedia/c8227166-ad97-487b-8c80-f455b071b3cc/remetrica_int_ss.pdf
[remv8]: https://www.aon.com.au/reinsurance/getmedia/0cccd9d0-a6fd-4be6-ac5d-4e0b556675e4/remetrica-v8-ss.pdf
[remvid]: https://www.youtube.com/watch?v=CrGat3T_ta4
[resq24]: https://www.insurancejournal.com/news/international/2024/11/08/800549.htm
[riskmod]: https://www.moodys.com/web/en/us/who-we-serve/insurance/intelligent-risk-platform/risk-modeler.html
[rsa25]: https://static.rsagroup.com/intact-insurance/reports/rsa-group-sfcr-2025.pdf
[rule19]: https://www.bankofengland.co.uk/-/media/boe/files/speech/2019/model-use-and-misuse-speech-by-david-rule.pdf
[schedp]: https://www.casact.org/publications-research/research/research-resources/loss-reserving-data-pulled-naic-schedule-p
[scr]: https://www.prarulebook.co.uk/pra-rules/solvency-capital-requirement---general-provisions
[sf]: https://www.prarulebook.co.uk/pra-rules/solvency-capital-requirement---standard-formula
[sigona]: https://www.casact.org/sites/default/files/old/las_2019_reinsurance_bootcamp_sigona.pdf
[sirm]: https://www.legislation.gov.uk/uksi/2023/1346/made
[skad9]: https://www.skadden.com/-/media/files/publications/2024/07/a_guide_to_solvency_ii_chapter_9_internal_models.pdf?rev=4ae128aa5ec2457ebc9a91bdb26132fb
[skadb]: https://www.skadden.com/-/media/files/publications/2025/03/chapter_2_the_bermuda_prudential_solvency_regime.pdf
[sop324]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/statement-of-policy/2024/solvency-ii-internal-models-permissions-and-ongoing-monitoring-november-2024-update.pdf
[ss123]: https://www.bankofengland.co.uk/prudential-regulation/publication/2023/may/model-risk-management-principles-for-banks-ss
[ss124]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/supervisory-statement/2024/ss124-february-2024-update.pdf
[ss1716]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/supervisory-statement/2024/ss1716-november-2024-update.pdf
[ss26]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/supervisory-statement/2018/ss2615update-october-18.pdf
[ss525]: https://www.bankofengland.co.uk/-/media/boe/files/prudential-regulation/supervisory-statement/2025/ss425-december-2025.pdf
[ssp]: https://www.bankofengland.co.uk/prudential-regulation/publication/2015/solvency2-orsa-and-the-ultimate-time-horizon-non-life-firms-ss
[starrw]: https://edge.sitecorecloud.io/willistower8735-wtw7458-prode832-66e2/media/project/wtw-sites/wtwco/solutions/products/star-rw.pdf
[swissre]: https://www.swissre.com/dam/jcr:dbdf9660-9061-4eca-a5b3-ed48af267bfe/Exp_Pub_Lessons_from_recent_major_earthquakes.pdf
[synart]: https://www.artemis.bm/news/verisk-synergy-studio-a-major-milestone-that-reflects-risk-landscape-demands-natarajan/
[synnews]: https://www.verisk.com/company/newsroom/verisk-redefines-u.s.-hurricane-risk-modeling-with-reengineered-tropical-cyclone-model-delivered-on-its-new-synergy-studio-platform/
[synthetic]: https://cran.r-project.org/web/packages/SynthETIC/DESCRIPTION
[tagm]: https://www.frc.org.uk/documents/7748/Technical_Actuarial_Guidance_Models_October_2024.pdf
[tas]: https://arxiv.org/pdf/0708.2542
[tas100]: https://www.frc.org.uk/documents/4287/TAS_100_General_Actuarial_Standards_Version_2.0.pdf
[tas200]: https://www.frc.org.uk/documents/7708/TAS_200_version_2-0.pdf
[thai]: https://www.bis.org/speeches/20140711-public-private-partnership-way-forward-natural-catastrophe-risk-management-asia
[ti]: https://www.bankofengland.co.uk/prudential-regulation/key-initiatives/solvency-ii/technical-information
[tp]: https://www.prarulebook.co.uk/pra-rules/technical-provisions
[tpfr]: https://www.prarulebook.co.uk/pra-rules/technical-provisions-further-requirements
[tvdesc]: https://cran.r-project.org/web/packages/tidyverse/DESCRIPTION
[tychepr]: https://aon.mediaroom.com/2022-03-01-Aon-Acquires-Tyche-Platform-to-Expand-Insurance-Consulting-Capabilities-for-Clients
[uid]: https://www.prarulebook.co.uk/pra-rules/undertakings-in-difficulty
[urs]: https://www.reinsurancene.ws/cybercube-partners-with-actuarial-capital-modeller/
[val]: https://www.prarulebook.co.uk/pra-rules/valuation
[venter]: https://www.casact.org/sites/default/files/database/forum_03sforum_03sf279.pdf
[wp88]: https://www.actuaries.org.uk/system/files/documents/pdf/wp-solvency-1988.pdf
[y5381]: https://assets.lloyds.com/media/35926dc8-c885-497b-aed8-6d2f87c1415d/Y5381%20Market%20Bulletin%20-%20Cyber-attack%20exclusions.pdf
[y5456]: https://uksprctx106strgacc.blob.core.windows.net/media/1a9364b9-bc46-41ce-b20d-df15f21064a3/Y5456.pdf
[y5462]: https://uksprctx106strgacc.blob.core.windows.net/media/ddbc1696-b64a-4880-9ba5-90b842b87b09/Y5462.pdf
[y5481]: https://uksprctx112strgacc.blob.core.windows.net/media-651c0e64-c1d0-4f97-90f7-883c69fe2ef2/e81b694f-5bf9-474a-b2af-6c9917c3e9ed/Y5481.pdf
