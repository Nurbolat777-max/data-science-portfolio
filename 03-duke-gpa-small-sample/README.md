# Do study time and sleep predict GPA in a small real survey?

![Posterior regression lines and credible intervals](figures/key_plot.png)

**Course:** Bayesian Statistics, applied project (draft analysis)
**Code:** [`analysis.ipynb`](analysis.ipynb) (Python: NumPy, SciPy, pandas, matplotlib)

## Question
In a survey of 55 university students, how are weekly study hours and nightly sleep associated with
grade point average (GPA)? How much can we learn from so few students?

## Data
- **Source:** [OpenIntro `gpa` dataset](https://www.openintro.org/data/index.php?data=gpa), a survey of
  Duke University students.
- **One row** = one student.
- **Size:** 55 rows and 5 variables: GPA, study hours per week, sleep hours per night, nights out
  per week and gender.
- One GPA is 4.67, above the usual 4.0 maximum. It is kept, and a sensitivity check removes it.
- **File:** [`data/gpa.csv`](data/gpa.csv) (OpenIntro, CC BY-SA)

## Method
- **Bayesian linear regression** with a conjugate **Normal–Inverse-Gamma prior**. This prior gives
  an exact closed-form posterior, so no MCMC sampling is needed.
- Standardized predictors and weakly informative priors (expected GPA around 3, slopes centred at 0).
- **Posterior predictive check** and **sensitivity analyses**: three prior widths, adding
  nights out as a control, and dropping the GPA 4.67 record.

## Main result
| Effect on expected GPA | Posterior mean | 95 % credible interval | P(effect > 0) |
|---|---|---|---|
| +10 study hours per week | +0.014 | −0.060 to +0.089 | 0.65 |
| +1 hour of sleep per night | +0.023 | −0.067 to +0.112 | 0.69 |

Both intervals include zero. With 55 students, the data cannot tell whether study time or sleep is
linked to GPA in either direction. The conclusion holds under every sensitivity check. The model
fits the average and spread of GPA well, but it puts about 12 % of simulated GPAs above 4.0, which
shows the limit of a Normal model for a bounded score.

## What I learned
A small sample makes the uncertainty the main finding: "no clear evidence" is not the same as "no
effect". The contrast with [project 2](../02-student-lifestyle-gpa/) shows the same question can look completely different
depending on sample size and data quality.

## Run it
```bash
pip install -r ../requirements.txt
jupyter nbconvert --to notebook --execute analysis.ipynb
```
