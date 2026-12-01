# Predicting unhealthy air-pollution hours in Beijing from the weather

![Confusion matrix and weather odds ratios](figures/key_plot.png)

**Course:** SDS 307 Modern Regression Analysis, Homework 2 (individual work), extended for this portfolio
**Code:** [`analysis.ipynb`](analysis.ipynb) (Python: pandas, scikit-learn, matplotlib)

## Question
Can we tell from weather and season alone whether an hour in Beijing will have unhealthy air,
meaning a fine-particle (PM2.5) concentration above 75 µg/m³?

## Data
- **Source:** [Beijing PM2.5 Data, UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/381/beijing+pm2+5+data)
  (Liang et al., 2015). PM2.5 was measured at the US Embassy in Beijing. The weather data come from Beijing Capital International Airport.
- **One row** = one hour, from 1 January 2010 to 31 December 2014.
- **Size:** 43,824 rows and 13 columns. 41,757 rows remain after removing hours with no PM2.5 reading.
- **Variables used:** dew point, temperature, air pressure, cumulative wind speed, wind direction,
  cumulative hours of snow and rain, hour of day and month. The target `unhealthy` = 1 if PM2.5 > 75 µg/m³ (48.5 % of hours).
- **File:** [`data/PRSA_data_2010.1.1-2014.12.31.csv`](data/PRSA_data_2010.1.1-2014.12.31.csv) (CC BY 4.0)

## Method
- **Logistic regression**, because the outcome is yes/no and the coefficients can be read as odds ratios.
- A **simple model** with temperature and wind speed, then a **full model** with all weather
  variables plus wind direction and month as categories. Numeric inputs are standardized.
- **L2 regularization** compared at C = 0.01, 1 and 100.
- Evaluation on a stratified 30 % test set. There is also a stricter **time-based check**: the model is trained on
  2010–2013 and tested on 2014, because neighbouring hours are very similar and a random split can be optimistic.

## Main result
| Model | Test accuracy |
|---|---|
| Always predict "healthy" (baseline) | 51.5 % |
| Temperature + wind speed | 60.9 % |
| Full model, random test set | **77.9 %** (precision 75.5 %, recall 80.4 %) |
| Full model, trained 2010–2013, tested on 2014 | **77.1 %** |

Weather and season alone correctly classify almost 4 out of 5 hours. Humid air (high dew point for a
given temperature) and south-east or calm wind raise the odds of unhealthy air. Strong wind, rain
and the summer months lower them, which fits winter coal heating as a driver. Accuracy holds up on an unseen year, so the
result is not an artefact of the random split.

## What I learned
Turning a continuous measurement into a yes/no target is a modelling choice that has to be justified.
For time-ordered data, a chronological test split is the honest check. Running it here answered the main limitation I listed in the original homework.

## Run it
```bash
pip install -r ../requirements.txt
jupyter nbconvert --to notebook --execute analysis.ipynb
```
