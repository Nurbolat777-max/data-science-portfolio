# How study time and sleep relate to GPA: a Bayesian regression

![Study time, sleep and GPA with posterior effect sizes](figures/key_plot.png)

**Course:** Bayesian Statistics, Group 4 project (Fall 2026)
**Team:** Nurbolat Serikov (data preparation and exploratory analysis), Myrzagali Akslu (model and
priors), Serikov Almat (posterior computation), Oralbay Sherkhan (model checking), Nurzhanat Orden
(interpretation). This repository contains my individual version of the analysis.
**Code:** [`analysis.R`](analysis.R) (base R, no extra packages)

## Question
How are weekly study hours and nightly sleep associated with a student's grade point average (GPA)?
How sure can we be about the size of each effect?

## Data
- **Source:** [Student Lifestyle Dataset, Kaggle](https://www.kaggle.com/datasets/steve1215rogg/student-lifestyle-dataset)
- **One row** = one student.
- **Size:** 2,000 rows and 8 columns: daily hours of study, extracurricular activities, sleep, social life
  and physical activity, plus GPA and stress level. There are no missing values or duplicates.
- **Caveat:** in every row the five activities add up to exactly 24 hours, which suggests the data
  are simulated. The results describe this dataset, not real students.
- **File:** not included because redistribution rights are unclear. Download the CSV from the link above
  and save it as `data/student_lifestyle_dataset.csv`.

## Method
- **Bayesian multiple linear regression**: GPA ~ Normal(b0 + b1·study + b2·sleep, σ²), with centred
  predictors so that b0 is the expected GPA of an average student.
- **Weakly informative priors**: GPA centred at 3, no assumed direction for either slope, and a
  half-Normal prior on σ. A prior predictive simulation checked that the priors give sensible GPAs.
- **Posterior computation**: for a fixed σ the coefficients have an exact Normal posterior. σ is
  integrated over a fine grid (3,001 points), giving 20,000 independent draws without MCMC.
- **Checks**: prior sensitivity (all prior SDs halved or doubled) and a posterior predictive check.

## Main result
| Effect on expected GPA | Posterior mean | 95 % credible interval | P(effect > 0) |
|---|---|---|---|
| +10 study hours per week | **+0.22** | 0.21 to 0.23 | 1.00 |
| +1 hour of sleep per night | −0.005 | −0.011 to 0.001 | 0.06 |

Students who study 10 more hours a week have a GPA about 0.22 points higher, holding sleep constant,
and the interval is very narrow. Sleep shows no meaningful link with GPA. Halving or doubling the
prior widths changes the estimates only in the fifth decimal place, so the data dominate the prior.

![Posterior predictive check](figures/posterior_predictive_check.png)

## What I learned
With 2,000 rows the prior hardly matters, but checking *where the data come from* matters a lot:
the 24-hour sum revealed that the dataset is probably synthetic. That limits what the results mean.
Compare [project 3](../03-duke-gpa-small-sample/), where the same question on a small real survey gives a very different picture.

## Run it
```bash
Rscript analysis.R
```
