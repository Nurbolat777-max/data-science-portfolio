# Study time, sleep and GPA: a Bayesian linear regression
# Author: Nurbolat Serikov (Bayesian Statistics, Group 4 project)
# Data:   Student Lifestyle Dataset, Kaggle
#         https://www.kaggle.com/datasets/steve1215rogg/student-lifestyle-dataset
#
# How to run (base R only, no extra packages):
#   1. Download the CSV from the link above into data/student_lifestyle_dataset.csv
#   2. From this folder run:  Rscript analysis.R
# Figures are written to figures/, tables are printed to the console.

set.seed(240183001)
data_path <- file.path("data", "student_lifestyle_dataset.csv")
fig_dir <- "figures"
dir.create(fig_dir, showWarnings = FALSE)

if (!file.exists(data_path)) {
  stop("Data file not found. Download it from Kaggle (link at the top) into ", data_path)
}

# ---------------------------------------------------------------------------
# 1. Load and check the data
# ---------------------------------------------------------------------------
students <- read.csv(data_path)
cat("Rows:", nrow(students), " Columns:", ncol(students), "\n")
stopifnot(!anyNA(students),
          !any(duplicated(students$Student_ID)),
          all(students$GPA >= 0 & students$GPA <= 4))

# The dataset records study time per day; we convert it to hours per week.
study_week <- students$Study_Hours_Per_Day * 7
sleep_night <- students$Sleep_Hours_Per_Day
gpa <- students$GPA
n <- nrow(students)

print(round(cor(data.frame(Study_week = study_week, Sleep = sleep_night, GPA = gpa)), 3))

# The five daily activities always add up to exactly 24 hours,
# a sign that the data may be simulated. We keep this in mind when interpreting.
total_hours <- rowSums(students[, c("Study_Hours_Per_Day", "Extracurricular_Hours_Per_Day",
                                    "Sleep_Hours_Per_Day", "Social_Hours_Per_Day",
                                    "Physical_Activity_Hours_Per_Day")])
cat("Rows where activities sum to 24 h:", sum(abs(total_hours - 24) < 1e-8), "of", n, "\n")

# ---------------------------------------------------------------------------
# 2. Model and priors
#    GPA_i ~ Normal(b0 + b1 * study_i + b2 * sleep_i, sigma^2)
#    Predictors are centred, so b0 is the expected GPA of an average student.
# ---------------------------------------------------------------------------
study_c <- study_week - mean(study_week)
sleep_c <- sleep_night - mean(sleep_night)
X <- cbind(Intercept = 1, Study = study_c, Sleep = sleep_c)

prior_mean <- c(3, 0, 0)       # GPA around 3; no assumed direction for the slopes
prior_sd <- c(0.5, 0.05, 0.2)  # 10 extra study hours/week: prior SD of 0.5 GPA points
sigma_prior_sd <- 0.5          # half-Normal prior for the residual SD

# ---------------------------------------------------------------------------
# 3. Posterior computation
#    For a fixed sigma the posterior of the coefficients is exactly Normal.
#    We evaluate sigma on a fine grid, weight each value by its posterior
#    probability, and then draw coefficients from the matching Normal.
# ---------------------------------------------------------------------------
fit_model <- function(prior_scale = 1, grid_size = 3001, draws = 20000) {
  sd_beta <- prior_sd * prior_scale
  prior_precision <- diag(1 / sd_beta^2)
  XtX <- crossprod(X)
  Xty <- crossprod(X, gpa)
  sigma_grid <- seq(0.05, 1.5, length.out = grid_size)
  log_weight <- numeric(grid_size)
  cond_mean <- matrix(0, grid_size, 3)
  cond_cov <- vector("list", grid_size)

  for (i in seq_len(grid_size)) {
    sigma <- sigma_grid[i]
    A <- XtX / sigma^2 + prior_precision
    V <- solve(A)
    m <- as.vector(V %*% (Xty / sigma^2 + prior_precision %*% prior_mean))
    cond_mean[i, ] <- m
    cond_cov[[i]] <- V
    rss <- sum((gpa - X %*% m)^2)
    prior_penalty <- sum(((m - prior_mean) / sd_beta)^2)
    log_det <- as.numeric(determinant(A, logarithm = TRUE)$modulus)
    log_weight[i] <- -n * log(sigma) - 0.5 * log_det -
      0.5 * (rss / sigma^2 + prior_penalty) +
      dnorm(sigma, 0, sigma_prior_sd * prior_scale, log = TRUE)
  }

  weights <- exp(log_weight - max(log_weight))  # subtract max to avoid underflow
  weights <- weights / sum(weights)
  picked <- sample(grid_size, draws, replace = TRUE, prob = weights)
  beta <- t(vapply(picked, function(j) {
    cond_mean[j, ] + as.vector(t(chol(cond_cov[[j]])) %*% rnorm(3))
  }, numeric(3)))
  colnames(beta) <- colnames(X)
  cbind(beta, Sigma = sigma_grid[picked])
}

summarize_draws <- function(draws) {
  data.frame(Mean = colMeans(draws),
             Lower95 = apply(draws, 2, quantile, 0.025),
             Upper95 = apply(draws, 2, quantile, 0.975),
             P_positive = colMeans(draws > 0))
}

posterior <- fit_model()
cat("\nPosterior summary (slopes are GPA points per extra hour):\n")
print(round(summarize_draws(posterior), 5))

# Practical scale: 10 more study hours per week, 1 more hour of sleep per night
effects <- cbind(Ten_more_study_hours_week = 10 * posterior[, "Study"],
                 One_more_sleep_hour_night = posterior[, "Sleep"])
cat("\nPractical differences in expected GPA:\n")
print(round(summarize_draws(effects), 4))

# ---------------------------------------------------------------------------
# 4. Sensitivity to the prior: halve and double every prior SD
# ---------------------------------------------------------------------------
cat("\nPrior sensitivity (posterior means):\n")
sensitivity <- sapply(c(Stronger = 0.5, Original = 1, Weaker = 2), function(s) {
  colMeans(fit_model(prior_scale = s, draws = 5000))
})
print(round(sensitivity, 5))

# ---------------------------------------------------------------------------
# 5. Model check: does the model reproduce the observed GPA distribution?
# ---------------------------------------------------------------------------
replicate_ids <- sample(nrow(posterior), 200)
replicated_gpa <- sapply(replicate_ids, function(k) {
  b <- posterior[k, ]
  rnorm(n, b["Intercept"] + b["Study"] * study_c + b["Sleep"] * sleep_c, b["Sigma"])
})
cat("\nShare of simulated GPAs above 4.0:", round(mean(replicated_gpa > 4), 4), "\n")

# ---------------------------------------------------------------------------
# 6. Key figure
# ---------------------------------------------------------------------------
png(file.path(fig_dir, "key_plot.png"), width = 1800, height = 650, res = 150)
par(mfrow = c(1, 3), mar = c(4.5, 4.5, 3, 1))

plot(study_week, gpa, pch = 16, col = adjustcolor("steelblue", 0.25),
     xlab = "Study time (hours per week)", ylab = "GPA (0-4 scale)",
     main = "GPA rises with study time")
abline(lm(gpa ~ study_week), col = "firebrick", lwd = 2)

plot(sleep_night, gpa, pch = 16, col = adjustcolor("steelblue", 0.25),
     xlab = "Sleep (hours per night)", ylab = "GPA (0-4 scale)",
     main = "Sleep shows no clear link")
abline(lm(gpa ~ sleep_night), col = "firebrick", lwd = 2)

effect_dens <- list(Study = density(effects[, 1]), Sleep = density(effects[, 2]))
plot(effect_dens$Study, xlim = range(c(-0.05, effect_dens$Study$x)),
     ylim = c(0, max(sapply(effect_dens, function(d) max(d$y)))),
     lwd = 2, col = "darkgreen",
     xlab = "Change in expected GPA (GPA points)", ylab = "Posterior density",
     main = "Posterior effect sizes")
lines(effect_dens$Sleep, lwd = 2, col = "darkorange")
abline(v = 0, lty = 2)
legend("top", c("+10 study h/week", "+1 sleep h/night"),
       col = c("darkgreen", "darkorange"), lwd = 2, bty = "n")
invisible(dev.off())

png(file.path(fig_dir, "posterior_predictive_check.png"), width = 1000, height = 650, res = 150)
plot(density(gpa), type = "n", ylim = c(0, 2.2), xlim = c(1.8, 4.4),
     main = "Simulated vs observed GPA distribution",
     xlab = "GPA (0-4 scale)", ylab = "Density")
for (k in 1:40) lines(density(replicated_gpa[, k]), col = "grey80")
lines(density(gpa), col = "steelblue", lwd = 2)
abline(v = 4, col = "firebrick", lty = 2)
legend("topleft", c("Observed", "Simulated from model", "GPA ceiling"),
       col = c("steelblue", "grey80", "firebrick"), lty = c(1, 1, 2), lwd = 2, bty = "n")
invisible(dev.off())

cat("\nDone. Figures saved to", fig_dir, "\n")
