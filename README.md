# Cost-effectiveness of varenicline versus nicotine patch for smoking cessation: a Markov cohort model in R

A small decision-analytic model comparing varenicline with the nicotine patch for adults making a quit attempt, from a UK NHS perspective. It combines a decision tree for the quit attempt with a three-state Markov cohort model for the long term, and includes one-way and probabilistic sensitivity analysis and a comparison with a published UK model.

**Status:** learning and portfolio project. It has not been peer reviewed and is not intended to inform policy or clinical decisions.

## Key result

| | Varenicline | Nicotine patch | Difference |
|---|---|---|---|
| Cost per person (GBP, drug course only) | 163.80 | 119.64 | 44.16 |
| Discounted QALYs per person | 16.561 | 16.518 | 0.0424 |
| Discounted life years per person | 18.524 | 18.474 | 0.0507 |
| **ICER (GBP per QALY gained)** | | | **about 1,042** |

In this simplified model varenicline was cost-effective against a threshold of GBP 20,000 per QALY in every scenario of the one-way analysis and in every simulation of the probabilistic analysis. The size of the ICER is much lower than a published UK model reports (see Validation), so the result should be read as showing the direction of the finding, not a precise figure.

## Model in plain words

Imagine 1,000 smokers, all aged 45, who each try to quit with either varenicline or the nicotine patch. Varenicline works for more people: about 13 in 100 are still not smoking after six months or more, compared with about 8 in 100 using the patch.

From there, the model moves the group forward one year at a time. In any year a person is in one of three states: still smoking, quit, or dead. People who have quit can slip back to smoking, and this is most likely in the first five years. Everyone can die, but a person who smokes is twice as likely to die in a given year as a person who has quit.

The model follows the group until age 99 and counts how many years of good-quality life each treatment gives. These are called quality-adjusted life years (QALYs), and future years are counted for slightly less than present ones. It then compares the extra cost of varenicline, about GBP 44 per person, with the extra healthy life it gives, about 0.04 of a year or roughly two weeks. That works out at about GBP 1,000 for each QALY gained, well below the GBP 20,000 per QALY that the NHS commonly treats as good value.

## Model structure

The model has two stages. First, a decision tree describes the quit attempt: each treatment gives a different chance of quitting.

![Decision tree for the quit attempt](figures/decision_tree.png)

Second, a three-state Markov cohort model follows people over the rest of their lives.

```mermaid
stateDiagram-v2
    [*] --> Quit: chance of quitting depends on treatment
    [*] --> Smoker: otherwise
    Quit --> Smoker: relapse each year
    Quit --> Dead: general population mortality
    Smoker --> Dead: higher mortality
```

- **Decision tree stage:** each person either quits or continues to smoke after the treatment course. The probabilities come from relative effects in a network meta-analysis applied to a baseline quit rate.
- **Markov stage:** annual cycles from age 45 to 99 (55 cycles), half-cycle correction, 3.5% annual discounting of costs and QALYs.
- **Perspective:** UK NHS, drug costs only.

The figure below shows how the cohort moves between states. Quitters fall away quickly in the first years as relapse takes its toll, and the smoking group shrinks later as people die.

![Cohort over time: smoker, quit and dead](figures/cohort_trace.png)

## Inputs and sources

All inputs and their sources are listed in [`model_inputs.csv`](model_inputs.csv). The main ones:

| Input | Value | Source |
|---|---|---|
| Baseline quit rate, no medicine | 6% | Lindson et al. 2023 (Cochrane) |
| Odds ratio, varenicline vs control | 2.33 | Lindson et al. 2023 |
| Odds ratio, nicotine patch vs control | 1.37 | Lindson et al. 2023 |
| Resulting quit probability | 12.95% varenicline, 8.04% patch | Calculated |
| 12-week course cost | GBP 163.80 varenicline, GBP 119.64 patch | NHS Drug Tariff, 2025 prices |
| Annual relapse risk | 0.13 (years 1-5), 0.03 (years 6-10), 0.0009 after | Hawkins 2010 and Krall 2002, as reported by Keeney et al. 2021 |
| Mortality | Curve fitted to ONS qx at ages 40, 60, 70, 80 | ONS National Life Tables UK 2021-2023 |
| Smoker vs quitter mortality ratio | 2.0 | Derived from Jha 2013, Pirie 2013, Jha 2020 |
| Utility by age | 0.9275, 0.8855, 0.8695, 0.793 (45-54, 55-64, 65-74, 75+) | Janssen et al. 2021 (pooled European EQ-5D-3L norms) |

The 2.0 mortality ratio is derived, not taken directly from a paper. Smokers have about three times the mortality of never-smokers, and former smokers carry about a quarter of that excess risk. So former smokers are at 1 + (3 - 1)/4 = 1.5 times never-smoker risk, and smokers are 3 / 1.5 = 2.0 times quitter risk.

## Sensitivity analysis

One-way analysis, changing a single input at a time:

| Scenario | ICER (GBP per QALY) |
|---|---|
| Base case | 1,042 |
| Smoker mortality ratio 1.5 | 1,871 |
| Smoker mortality ratio 3.0 | 617 |
| Discount rate 0% | 357 |
| Real-world NRT quit rate of 21.2% (Taylor 2017) | 502 |

![One-way sensitivity analysis](figures/sensitivity_analysis.png)

A probabilistic sensitivity analysis (5,000 simulations) is described in [PSA.md](PSA.md). Varenicline gave more QALYs than the patch in every simulation and was cost-effective at GBP 20,000 and GBP 30,000 per QALY in every simulation (mean ICER about GBP 1,041 per QALY). This reflects parameter uncertainty only. Several of the spreads used are assumptions, listed in PSA.md.

![Cost-effectiveness plane from the PSA](figures/psa_ce_plane.png)

![Cost-effectiveness acceptability curve](figures/psa_ceac.png)

## Validation

- **Internal checks:** the cohort sums to 100% in every cycle (the model stops if it does not). If smoking carried no extra mortality risk, the QALY difference between treatments is exactly zero, as it should be.
- **Hand check:** the decision-tree stage was checked by hand from the quit-rate difference and the QALY gain per quitter.
- **Comparison with a published model:** Keeney et al. (2021) report an ICER of about GBP 15,665 per QALY for varenicline standard dose versus standard-dose NRT. Both models find varenicline cost-effective, but this model's ICER is far lower. Their QALY gain was under 0.01 (11.127 vs 11.119), against 0.042 here. Their model differs from this one in several documented ways: it tracks five smoking-related diseases (COPD, lung cancer, coronary heart disease, stroke, asthma), includes depression and self-harm as adverse events, starts from a cohort of UK smokers across age groups and both sexes, takes the NRT quit rate from a primary care cohort (21.2% at one year), and compares against standard-dose NRT, which can include combination products. The likely reasons for the difference in ICER are these structural and input differences, but that has not been tested here by changing this model to match theirs.

## Limitations

- QALY gains come from survival only. There are no disease states, disease costs or adverse events, so the model cannot capture benefits such as fewer cases of COPD or the cost of side effects.
- A single quit attempt is modelled. Relapsers stay smokers.
- One start age (45) and both sexes averaged.
- Mortality is a smooth curve fitted to four ONS points (within about 12% of ONS at ages checked), not the full life table.
- The relative effects are from a network meta-analysis against control, not head-to-head trials, and measure abstinence at six months or longer, which is treated here as sustained quitting.
- Utilities are pooled European norms (including England as a UK proxy), applied equally to smokers and quitters. Keeney et al. used UK-specific utilities from Ara and Brazier (2010), which would be a better choice.
- Several of the spreads used in the probabilistic analysis are assumptions, not sourced values (see PSA.md).
- Drug prices are 2025 Drug Tariff prices, and the NRT course is priced at the 21 mg pack throughout, a rough upper estimate.

## How to run

1. Install [R](https://www.r-project.org/). No packages are needed beyond base R.
2. Download `markov_model.R`.
3. Open it in R or RStudio and run the whole script.

It prints the results table, the incremental results, the sanity check and the sensitivity analysis. To redraw the figures in the `figures` folder, keep `markov_model.R` in the same folder and run `make_figures.R`.

## Repository contents

| File | Description |
|---|---|
| `markov_model.R` | The full model: inputs, Markov cohort model, results, checks, sensitivity analysis |
| `model_inputs.csv` | Every input with its value, source and status |
| `psa_analysis.R` | Probabilistic sensitivity analysis (5,000 simulations) |
| `PSA.md` | Method, distributions and results of the PSA |
| `psa_summary.txt` | Summary statistics written by `psa_analysis.R` |
| `make_figures.R` | Draws the decision tree, cohort and sensitivity figures from the model |
| `figures/` | The figures shown in this README and in PSA.md |
| `README.md` | This file |

## References

- Lindson N, et al. Pharmacological and electronic cigarette interventions for smoking cessation in adults: component network meta-analyses. Cochrane Database of Systematic Reviews 2023, CD015226.
- Keeney E, Welton NJ, Stevenson M, Dalili MN, Lopez-Lopez JA, Caldwell DM, Phillippo DM, Munafo MR, Thomas KH. Cost-effectiveness analysis of smoking cessation interventions in the United Kingdom accounting for major neuropsychiatric adverse events. Value in Health 2021. doi:10.1016/j.jval.2020.12.012
- Jha P, et al. 21st-century hazards of smoking and benefits of cessation in the United States. New England Journal of Medicine 2013. doi:10.1056/NEJMsa1211128
- Pirie K, Peto R, Reeves GK, Green J, Beral V, for the Million Women Study Collaborators. The 21st century hazards of smoking and benefits of stopping: a prospective study of one million women in the UK. The Lancet 2013;381(9861):133-141. doi:10.1016/S0140-6736(12)61720-6
- Jha P. The hazards of smoking and the benefits of cessation: a critical summation of the epidemiological evidence in high-income countries. eLife 2020. https://pmc.ncbi.nlm.nih.gov/articles/PMC7093109/
- Office for National Statistics. National life tables, UK: 2021 to 2023.
- NHS Business Services Authority. Drug Tariff (prices via OpenPrescribing).
- Janssen MF, Pickard AS, Shaw JW. General population normative data for the EQ-5D-3L in the five largest European economies. European Journal of Health Economics 2021;22(9):1467-1475. doi:10.1007/s10198-021-01326-9
- NICE. Guide to the methods of technology appraisal (reference case, 3.5% discounting).
- Briggs A, Sculpher M, Claxton K. Decision Modelling for Health Economic Evaluation. Oxford University Press, 2006.

## Author

Shreya Narayan. MPH (Health Economics), University of Glasgow; PharmD.

## Acknowledgements

I used AI assistants (including Claude) to help find sources, explain modelling methods and help write and check code while I was learning decision modelling. I ran and checked the model and take responsibility for it.
