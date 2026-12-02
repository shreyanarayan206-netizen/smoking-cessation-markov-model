# Cost-effectiveness of varenicline versus nicotine patch for smoking cessation: a Markov cohort model in R

A small decision-analytic model comparing varenicline with the nicotine patch for adults making a quit attempt, from a UK NHS perspective. It combines a decision tree for the quit attempt with a three-state Markov cohort model for the long term, and includes one-way sensitivity analysis, a probabilistic sensitivity analysis, and a comparison with a published UK model.

**Status:** learning and portfolio project. It has not been peer reviewed and is not intended to inform policy or clinical decisions.

## Key result

| | Varenicline | Nicotine patch | Difference |
|---|---|---|---|
| Cost per person (GBP, drug course only) | 163.80 | 119.64 | 44.16 |
| Discounted QALYs per person | 16.561 | 16.518 | 0.0424 |
| Discounted life years per person | 18.524 | 18.474 | 0.0507 |
| ICER (GBP per QALY gained) | | | about 1,042 |

In this simplified model varenicline was cost-effective against a threshold of GBP 20,000 per QALY in every scenario tested, including every simulation of the probabilistic sensitivity analysis. The size of the ICER is much lower than a published UK model reports (see Validation), so the result should be read as showing the direction of the finding, not a precise figure.

## Model in plain words

Imagine 1,000 smokers, all aged 45, who each try to quit with either varenicline or the nicotine patch. Varenicline works for more people: about 13 in 100 are still not smoking after six months or more, compared with about 8 in 100 using the patch.

From there, the model moves the group forward one year at a time. In any year a person is in one of three states: still smoking, quit, or dead. People who have quit can slip back to smoking, and this is most likely in the first five years. Everyone can die, but a person who smokes is twice as likely to die in a given year as a person who has quit.

The model follows the group until age 99 and counts how many years of good-quality life each treatment gives. These are called quality-adjusted life years (QALYs), and future years are counted for slightly less than present ones. It then compares the extra cost of varenicline, about GBP 44 per person, with the extra healthy life it gives, about 0.04 of a year or roughly two weeks. That works out at about GBP 1,000 for each QALY gained, well below the GBP 20,000 per QALY that the NHS commonly treats as good value.


- ## Model structure

- **Decision tree stage:** each person either quits or continues to smoke after the treatment course. The probabilities come from relative effects in a network meta-analysis applied to a baseline quit rate.
- **Markov stage:** annual cycles from age 45 to 99 (55 cycles), half-cycle correction, 3.5% annual discounting of costs and QALYs.
- **Perspective:** UK NHS, drug costs only.

![Decision tree structure](your-decision-tree-filename.png)

### Markov cohort trace

![Markov cohort trace showing proportions in Smoking, Quit, and Dead states over 55 annual cycles](your-cohort-trace-filename.png)

![Decision tree structure](your-filename.png) 
## Inputs and sources

All inputs and their sources are listed in [model_inputs.csv](model_inputs.csv). The main ones:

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

### One-way analysis

Changing a single input at a time:

| Scenario | ICER (GBP per QALY) |
|---|---|
| Base case | 1,042 |
| Smoker mortality ratio 1.5 | 1,871 |
| Smoker mortality ratio 3.0 | 617 |
| Discount rate 0% | 357 |
| Real-world NRT quit rate of 21.2% (Taylor 2017) | 502 |

### Probabilistic sensitivity analysis

A probabilistic sensitivity analysis (PSA) was run with 5,000 Monte Carlo simulations (`psa_analysis.R`). Quit probabilities and relapse risks were sampled from Beta distributions, the odds ratios and the smoker mortality ratio from lognormal distributions parameterised by 95% confidence intervals, and utilities from Beta distributions. Shared parameters (baseline quit rate, relapse, mortality, utilities) were sampled once per simulation and applied to both treatments, so the comparison isolates the treatment effect. Drug costs were held fixed at Drug Tariff prices.

| PSA result | Value |
|---|---|
| Mean incremental cost | GBP 44.16 |
| Mean incremental QALYs | 0.0434 (95% interval 0.0141 to 0.0926) |
| Mean incremental life years | 0.0519 |
| ICER of the means | GBP 1,017 per QALY |
| P(varenicline gives more QALYs) | 100% |
| P(cost-effective at GBP 20,000/QALY) | 100% |
| P(cost-effective at GBP 30,000/QALY) | 100% |

Varenicline was cost-effective at the GBP 20,000 per QALY threshold in every simulation, so the cost-effectiveness acceptability curve is flat at 100% across the whole range plotted. The PSA therefore shows that the *size* of the QALY gain is uncertain (roughly 0.014 to 0.093), not its direction. Because the probability of cost-effectiveness is 100% at all plausible thresholds, the PSA does not distinguish between this model's ICER and the much higher one reported by Keeney et al. (2021); that difference is structural, as discussed under Validation.

*Note on inputs: the 95% confidence intervals for the odds ratios and the standard errors for the Beta distributions are assumptions (documented in `psa_analysis.R`), not values taken directly from the source papers. They should be replaced with the exact figures from Lindson et al. 2023 and the relapse and mortality sources in a future version.*
![Cost-effectiveness plane: incremental QALYs vs incremental costs, with the GBP 20,000 per QALY threshold line](psa_ce_plane.png)

![Cost-effectiveness acceptability curve for varenicline vs nicotine patch](psa_ceac.png)

## Validation

**Internal checks:** the cohort sums to 100% in every cycle (the model stops if it does not). If smoking carried no extra mortality risk, the QALY difference between treatments is exactly zero, as it should be. The PSA script prints the deterministic base case before simulating, so its results can be checked against `markov_model.R` directly.

**Hand check:** the decision-tree stage was checked by hand from the quit-rate difference and the QALY gain per quitter.

**Comparison with a published model:** Keeney et al. (2021) report an ICER of about GBP 15,665 per QALY for varenicline standard dose versus standard-dose NRT. Both models find varenicline cost-effective, but this model's ICER is far lower. Their QALY gain was under 0.01 (11.127 vs 11.119), against 0.042 here. Their model differs from this one in several documented ways: it tracks five smoking-related diseases (COPD, lung cancer, coronary heart disease, stroke, asthma), includes depression and self-harm as adverse events, starts from a cohort of UK smokers across age groups and both sexes, takes the NRT quit rate from a primary care cohort (21.2% at one year), and compares against standard-dose NRT, which can include combination products. The likely reasons for the difference in ICER are these structural and input differences, but that has not been tested here by changing this model to match theirs.

## Limitations

- QALY gains come from survival only. There are no disease states, disease costs or adverse events, so the model cannot capture benefits such as fewer cases of COPD or the cost of side effects.
- A single quit attempt is modelled. Relapsers stay smokers.
- One start age (45) and both sexes averaged.
- Mortality is a smooth curve fitted to four ONS points (within about 12% of ONS at ages checked), not the full life table.
- The relative effects are from a network meta-analysis against control, not head-to-head trials, and measure abstinence at six months or longer, which is treated here as sustained quitting.
- Utilities are pooled European norms (including England as a UK proxy), applied equally to smokers and quitters. Keeney et al. used UK-specific utilities from Ara and Brazier (2010), which would be a better choice.
- Drug prices are 2025 Drug Tariff prices, and the NRT course is priced at the 21 mg pack throughout, a rough upper estimate.
- The uncertainty distributions in the PSA use assumed standard errors and confidence intervals where the source papers' exact values were not carried into the model (see the note in the PSA section above).

## How to run

1. Install [R](https://www.r-project.org/). No packages are needed beyond base R.
2. Download `markov_model.R` and/or `psa_analysis.R`.
3. Open the script in R or RStudio and run the whole script.

`markov_model.R` prints the results table, the incremental results, the sanity check and the one-way sensitivity analysis. `psa_analysis.R` first prints the base case (ICER about GBP 1,042, matching `markov_model.R`), then runs 5,000 simulations (a few minutes) and writes four files to the working directory: `psa_results.csv`, `psa_summary.txt`, `psa_ce_plane.png` and `psa_ceac.png`.

## Repository contents

| File | Description |
|---|---|
| `markov_model.R` | The full deterministic model: inputs, Markov cohort model, results, checks, one-way sensitivity analysis |
| `psa_analysis.R` | Probabilistic sensitivity analysis: 5,000 simulations, cost-effectiveness plane and acceptability curve |
| `model_inputs.csv` | Every input with its value, source and status |
| `psa_results.csv` | Per-simulation PSA results (generated by `psa_analysis.R`) |
| `psa_summary.txt` | PSA summary statistics (generated by `psa_analysis.R`) |
| `psa_ce_plane.png` | Cost-effectiveness plane with the GBP 20,000/QALY threshold line (generated) |
| `psa_ceac.png` | Cost-effectiveness acceptability curve (generated) |
| `README.md` | This file |

## References

1. Lindson N, et al. Pharmacological and electronic cigarette interventions for smoking cessation in adults: component network meta-analyses. Cochrane Database of Systematic Reviews 2023, CD015226.
2. Keeney E, Welton NJ, Stevenson M, Dalili MN, Lopez-Lopez JA, Caldwell DM, Phillippo DM, Munafo MR, Thomas KH. Cost-effectiveness analysis of smoking cessation interventions in the United Kingdom accounting for major neuropsychiatric adverse events. Value in Health 2021. doi:10.1016/j.jval.2020.12.012
3. Jha P, et al. 21st-century hazards of smoking and benefits of cessation in the United States. New England Journal of Medicine 2013.
4. Pirie K, et al. The 21st century hazards of smoking and benefits of stopping: a prospective study of one million women in the UK. The Lancet 2013.
5. Jha P. The hazards of smoking and the benefits of cessation: a critical summation of the epidemiological evidence in high-income countries. eLife 2020.
6. Office for National Statistics. National life tables, UK: 2021 to 2023.
7. NHS Business Services Authority. Drug Tariff (prices via OpenPrescribing).
8. Janssen MF, Pickard AS, Shaw JW. General population normative data for the EQ-5D-3L in the five largest European economies. European Journal of Health Economics 2021;22(9):1467-1475. doi:10.1007/s10198-021-01326-9
9. NICE. Guide to the methods of technology appraisal (reference case, 3.5% discounting).
10. Briggs A, Sculpher M, Claxton K. Decision Modelling for Health Economic Evaluation. Oxford University Press, 2006.
