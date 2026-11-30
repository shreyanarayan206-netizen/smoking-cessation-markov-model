# Cost-effectiveness of varenicline versus nicotine patch for smoking cessation: a Markov cohort model in R

A small decision-analytic model comparing varenicline with the nicotine patch for adults making a quit attempt, from a UK NHS perspective. It combines a decision tree for the quit attempt with a three-state Markov cohort model for the long term, and includes one-way sensitivity analysis and a comparison with a published UK model.

**Status:** learning and portfolio project. It has not been peer reviewed and is not intended to inform policy or clinical decisions.

## Key result

| | Varenicline | Nicotine patch | Difference |
|---|---|---|---|
| Cost per person (GBP, drug course only) | 163.80 | 119.64 | 44.16 |
| Discounted QALYs per person | 16.561 | 16.518 | 0.0424 |
| Discounted life years per person | 18.524 | 18.474 | 0.0507 |
| **ICER (GBP per QALY gained)** | | | **about 1,042** |

In this simplified model varenicline was cost-effective against a threshold of GBP 20,000 per QALY in every scenario tested. The size of the ICER is much lower than a published UK model reports (see Validation), so the result should be read as showing the direction of the finding, not a precise figure.

## Model in plain words

*(Rewrite this section in your own words before publishing.)*

A group of 45-year-old smokers each make one quit attempt. At the start, some quit and the rest keep smoking, according to the chance of quitting with each treatment. After that, each year every person is in one of three states: smoker, quitter or dead. Quitters can relapse to smoking, with a risk that falls the longer they have stayed quit. Everyone can die, and smokers have a higher risk of dying than quitters. The model follows the group to age 99, adds up the years of life and quality-adjusted life years each treatment gives, discounts them, and compares the extra cost with the extra health gained.

## Model structure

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
| Utility by age | 0.9275, 0.8855, 0.8695, 0.793 (45-54, 55-64, 65-74, 75+) | Pooled European EQ-5D-3L norms |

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

A probabilistic sensitivity analysis has not been done.

## Validation

- **Internal checks:** the cohort sums to 100% in every cycle (the model stops if it does not). If smoking carried no extra mortality risk, the QALY difference between treatments is exactly zero, as it should be.
- **Hand check:** the decision-tree stage was checked by hand from the quit-rate difference and the QALY gain per quitter.
- **Comparison with a published model:** Keeney et al. (2021) report an ICER of about GBP 15,665 per QALY for varenicline versus standard-dose NRT. Both models find varenicline cost-effective, but this model's ICER is far lower. Their QALY gain was under 0.01, against 0.042 here. Possible reasons, which have not been tested here, are that their model includes disease states and adverse events, compares against standard-dose NRT rather than the patch alone, and uses a different source for relative effectiveness.

## Limitations

- QALY gains come from survival only. There are no disease states, disease costs or adverse events, so the model cannot capture benefits such as fewer cases of COPD or the cost of side effects.
- A single quit attempt is modelled. Relapsers stay smokers.
- One start age (45) and both sexes averaged.
- Mortality is a smooth curve fitted to four ONS points (within about 12% of ONS at ages checked), not the full life table.
- The relative effects are from a network meta-analysis against control, not head-to-head trials, and measure abstinence at six months or longer, which is treated here as sustained quitting.
- Utilities are pooled European norms (including the UK), applied equally to smokers and quitters.
- Drug prices are 2025 Drug Tariff prices, and the NRT course is priced at the 21 mg pack throughout, a rough upper estimate.

## How to run

1. Install [R](https://www.r-project.org/). No packages are needed beyond base R.
2. Download `markov_model.R`.
3. Open it in R or RStudio and run the whole script.

It prints the results table, the incremental results, the sanity check and the sensitivity analysis.

## Repository contents

| File | Description |
|---|---|
| `markov_model.R` | The full model: inputs, Markov cohort model, results, checks, sensitivity analysis |
| `model_inputs.csv` | Every input with its value, source and status |
| `README.md` | This file |

## References

- Lindson N, et al. Pharmacological and electronic cigarette interventions for smoking cessation in adults: component network meta-analyses. Cochrane Database of Systematic Reviews 2023, CD015226.
- Keeney et al. (2021). Cost-effectiveness model of smoking cessation medicines in the UK. Value in Health. https://pmc.ncbi.nlm.nih.gov/articles/PMC8177405
- Jha P, et al. 21st-century hazards of smoking and benefits of cessation in the United States. New England Journal of Medicine 2013.
- Pirie K, et al. The 21st century hazards of smoking and benefits of stopping: a prospective study of one million women in the UK. The Lancet 2013.
- Jha P. The hazards of smoking and the benefits of cessation: a critical summation of the epidemiological evidence in high-income countries. eLife 2020.
- Office for National Statistics. National life tables, UK: 2021 to 2023.
- NHS Business Services Authority. Drug Tariff (prices via OpenPrescribing).
- EQ-5D-3L population norms, pooled European values. https://pmc.ncbi.nlm.nih.gov/articles/PMC8558182
- NICE. Guide to the methods of technology appraisal (reference case, 3.5% discounting).
- Briggs A, Sculpher M, Claxton K. Decision Modelling for Health Economic Evaluation. Oxford University Press, 2006.

## Author

Shreya Narayan. MPH (Health Economics), University of Glasgow; PharmD.

## Acknowledgements

I used an AI assistant (Claude) to help find sources and to explain modelling methods while I was learning decision modelling. I ran and checked the model and take responsibility for it.
