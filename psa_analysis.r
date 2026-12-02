# =====================================================================
# PROBABILISTIC SENSITIVITY ANALYSIS (PSA)
# Varenicline vs nicotine patch - Markov cohort model (UK NHS perspective)
#
# Companion to markov_model.R. Uses the same model structure, inputs
# and conventions (annual cycles, half-cycle correction, 3.5%
# discounting applied from t-1, cohort-sum check).
#
# Base R only. Run the whole script. It writes:
#   psa_results.csv   - per-simulation incremental results
#   psa_summary.txt   - summary statistics
#   psa_ce_plane.png  - cost-effectiveness plane
#   psa_ceac.png      - cost-effectiveness acceptability curve
# =====================================================================

rm(list = ls())
set.seed(2026)

# ---------- 1. MODEL (identical to markov_model.R) ----------
or_to_p <- function(p0, or) {
  odds <- p0 / (1 - p0) * or
  odds / (1 + odds)
}
relapse_prob <- function(cycle) {
  ifelse(cycle <= 5, 0.13, ifelse(cycle <= 10, 0.03, 0.0009))
}
ref_age <- c(40, 60, 70, 80)
qx_m    <- c(0.001731, 0.008134, 0.019951, 0.055679)
qx_f    <- c(0.001004, 0.005261, 0.013278, 0.039758)
qx_avg  <- (qx_m + qx_f) / 2
gomp    <- lm(log(qx_avg) ~ ref_age)
qx_general <- function(age) pmin(1, exp(coef(gomp)[1] + coef(gomp)[2] * age))
utility <- function(age) {
  ifelse(age < 55, 0.9275, ifelse(age < 65, 0.8855, ifelse(age < 75, 0.8695, 0.793)))
}
start_age <- 45
n_cycles  <- 55
disc      <- 0.035
cost_vareni <- 6  * 27.30
cost_nrt    <- 12 * 9.97

# run_markov now takes the uncertain parameters as arguments so the
# PSA can feed in sampled values. Defaults reproduce the base case.
run_markov <- function(p_quit, drug_cost, rr = 2.0, discount = disc,
                       rel1 = 0.13, rel2 = 0.03, rel3 = 0.0009,
                       u = c(0.9275, 0.8855, 0.8695, 0.793)) {
  relapse_prob <- function(cycle) {
    ifelse(cycle <= 5, rel1, ifelse(cycle <= 10, rel2, rel3))
  }
  utility <- function(age) {
    ifelse(age < 55, u[1], ifelse(age < 65, u[2], ifelse(age < 75, u[3], u[4])))
  }
  S <- 1 - p_quit; Q <- p_quit; D <- 0
  qalys <- 0; lys <- 0
  for (t in 1:n_cycles) {
    age   <- start_age + t - 1
    q_gen <- qx_general(age)
    q_Q   <- q_gen
    q_S   <- min(1, rr * q_gen)
    r     <- relapse_prob(t)
    Q_new <- Q * (1 - q_Q) * (1 - r)
    S_new <- S * (1 - q_S) + Q * (1 - q_Q) * r
    D_new <- D + Q * q_Q + S * q_S
    stopifnot(abs(S_new + Q_new + D_new - 1) < 1e-10)
    alive_avg <- ((S + Q) + (S_new + Q_new)) / 2
    df <- 1 / (1 + discount)^(t - 1)
    qalys <- qalys + alive_avg * utility(age) * df
    lys   <- lys   + alive_avg * df
    S <- S_new; Q <- Q_new; D <- D_new
  }
  c(cost = drug_cost, qalys = qalys, life_years = lys)
}

# ---------- 2. BASE CASE CHECK (should match markov_model.R) ----------
p0_point <- 0.06
or_v_point <- 2.33
or_p_point <- 1.37
p_quit_vareni <- or_to_p(p0_point, or_v_point)
p_quit_nrt    <- or_to_p(p0_point, or_p_point)

vareni <- run_markov(p_quit_vareni, cost_vareni)
nrt    <- run_markov(p_quit_nrt,    cost_nrt)
cat("== Base case check ==\n")
cat(sprintf("QALYs: %.3f vs %.3f (diff %.4f)\n",
            vareni["qalys"], nrt["qalys"], vareni["qalys"] - nrt["qalys"]))
cat(sprintf("ICER: GBP %.0f per QALY\n\n",
            (vareni["cost"] - nrt["cost"]) / (vareni["qalys"] - nrt["qalys"])))

# ---------- 3. UNCERTAINTY DISTRIBUTIONS ----------
# Helper: Beta parameters from mean and SE (method of moments)
beta_pars <- function(mean, se) {
  alpha <- mean * (mean * (1 - mean) / se^2 - 1)
  c(alpha, alpha * (1 - mean) / mean)
}
# Helper: lognormal parameters from point estimate and 95% CI
lnorm_pars <- function(point, lower, upper) {
  c(meanlog = log(point), sdlog = (log(upper) - log(lower)) / (2 * 1.96))
}

# Probabilities -> Beta. SEs are assumptions: replace with SEs (or
# events / sample sizes) from the source papers where available.
bp_p0 <- beta_pars(p0_point, 0.010)   # baseline quit rate (Lindson 2023)
bp_r1 <- beta_pars(0.13,     0.030)   # relapse years 1-5
bp_r2 <- beta_pars(0.03,     0.010)   # years 6-10
bp_r3 <- beta_pars(0.0009,   0.0005)  # after year 10

# Ratios -> lognormal, parameterised by 95% CI.
# OR CIs: replace with the exact CIs from Lindson et al. 2023.
lp_or_v <- lnorm_pars(or_v_point, 1.90, 2.86)
lp_or_p <- lnorm_pars(or_p_point, 1.17, 1.60)
# Smoker mortality ratio: bounds from the one-way sensitivity analysis
# in the README (1.5 to 3.0).
lp_rr   <- lnorm_pars(2.0, 1.5, 3.0)

# Utilities -> Beta (bounded 0-1), assumed SE 0.02 per age band
u_se <- 0.02
bp_u <- lapply(c(0.9275, 0.8855, 0.8695, 0.793), beta_pars, se = u_se)

# Drug costs: fixed (Drug Tariff list prices). To add cost uncertainty:
#   cost_v_sim <- rgamma(n_sim, shape = (cost_vareni/16)^2, scale = 16^2/cost_vareni)

# ---------- 4. MONTE CARLO SIMULATION ----------
n_sim <- 5000
res <- matrix(NA, nrow = n_sim, ncol = 6,
              dimnames = list(NULL, c("cost_v", "cost_p",
                                      "qaly_v", "qaly_p",
                                      "ly_v",   "ly_p")))
pb <- 0
for (i in seq_len(n_sim)) {
  # shared parameters: sampled once, used in BOTH arms, so the
  # comparison isolates the treatment effect
  p0 <- rbeta(1, bp_p0[1], bp_p0[2])
  rr <- exp(rnorm(1, lp_rr[1], lp_rr[2]))
  u  <- sapply(bp_u, function(b) rbeta(1, b[1], b[2]))
  r1 <- rbeta(1, bp_r1[1], bp_r1[2])
  r2 <- rbeta(1, bp_r2[1], bp_r2[2])
  r3 <- rbeta(1, bp_r3[1], bp_r3[2])
  # arm-specific parameters
  or_v <- exp(rnorm(1, lp_or_v[1], lp_or_v[2]))
  or_p <- exp(rnorm(1, lp_or_p[1], lp_or_p[2]))

  out_v <- run_markov(or_to_p(p0, or_v), cost_vareni, rr = rr,
                      rel1 = r1, rel2 = r2, rel3 = r3, u = u)
  out_p <- run_markov(or_to_p(p0, or_p), cost_nrt, rr = rr,
                      rel1 = r1, rel2 = r2, rel3 = r3, u = u)
  res[i, ] <- c(out_v["cost"], out_p["cost"],
                out_v["qalys"], out_p["qalys"],
                out_v["life_years"], out_p["life_years"])
  if (i / n_sim > pb) { pb <- pb + 0.1; cat(".") }   # progress
}
cat("\n\n")

# ---------- 5. PSA RESULTS ----------
d_cost <- res[, "cost_v"] - res[, "cost_p"]
d_qaly <- res[, "qaly_v"] - res[, "qaly_p"]
d_ly   <- res[, "ly_v"]   - res[, "ly_p"]

summary_lines <- c(
  "=== Probabilistic Sensitivity Analysis ===",
  sprintf("Simulations: %d", n_sim),
  sprintf("Mean cost, varenicline: GBP %.2f", mean(res[, "cost_v"])),
  sprintf("Mean cost, patch:       GBP %.2f", mean(res[, "cost_p"])),
  sprintf("Mean QALYs, varenicline: %.3f", mean(res[, "qaly_v"])),
  sprintf("Mean QALYs, patch:       %.3f", mean(res[, "qaly_p"])),
  sprintf("Mean incremental cost: GBP %.2f", mean(d_cost)),
  sprintf("Mean incremental QALYs: %.4f", mean(d_qaly)),
  sprintf("Mean incremental life years: %.4f", mean(d_ly)),
  sprintf("ICER (mean cost / mean QALY): GBP %.0f per QALY",
          mean(d_cost) / mean(d_qaly)),
  sprintf("95%% CI of incremental QALYs: %.4f to %.4f",
          quantile(d_qaly, 0.025), quantile(d_qaly, 0.975)),
  sprintf("P(varenicline gives more QALYs): %.1f%%", 100 * mean(d_qaly > 0)),
  sprintf("P(cost-effective at GBP 20,000/QALY): %.1f%%",
          100 * mean(d_cost / d_qaly < 20000)),
  sprintf("P(cost-effective at GBP 30,000/QALY): %.1f%%",
          100 * mean(d_cost / d_qaly < 30000))
)
cat(paste(summary_lines, collapse = "\n"), "\n\n")

# ---------- 6. CEAC ----------
thresholds <- seq(0, 50000, by = 500)
ceac <- sapply(thresholds, function(k) mean(d_cost / d_qaly < k))

png("psa_ceac.png", width = 900, height = 650, res = 120)
plot(thresholds, ceac, type = "l", lwd = 2, col = "steelblue",
     xlab = "Willingness-to-pay threshold (GBP per QALY)",
     ylab = "Probability varenicline is cost-effective",
     main = "Cost-effectiveness acceptability curve")
abline(v = 20000, lty = 2, col = "grey40")
abline(h = 0.95,  lty = 3, col = "grey40")
dev.off()

# ---------- 7. COST-EFFECTIVENESS PLANE ----------
png("psa_ce_plane.png", width = 900, height = 650, res = 120)
plot(d_qaly, d_cost, pch = 19, cex = 0.5,
     col = rgb(0.2, 0.4, 0.7, 0.25),
     xlab = "Incremental QALYs (varenicline - patch)",
     ylab = "Incremental cost (GBP, varenicline - patch)",
     main = "Cost-effectiveness plane (PSA)")
abline(h = 0, v = 0, lty = 2)
abline(a = 0, b = 20000, col = "red", lwd = 2)
text(0.07, 32000, "GBP 20,000/QALY\nthreshold line", col = "red", cex = 0.8)
dev.off()

# ---------- 8. SAVE OUTPUTS ----------
write.csv(data.frame(simulation = seq_len(n_sim), res,
                     d_cost = d_cost, d_qaly = d_qaly, d_ly = d_ly),
          "psa_results.csv", row.names = FALSE)
writeLines(summary_lines, "psa_summary.txt")

cat("Files written: psa_results.csv, psa_summary.txt,\n",
    "psa_ce_plane.png, psa_ceac.png\n")
