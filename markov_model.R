# =====================================================================
# MARKOV COHORT MODEL: varenicline vs nicotine patch (UK, NHS perspective)
# 3 states: Smoker (S), Quit (Q), Dead (D). Annual cycles, lifetime horizon.
# =====================================================================

# ---------- 1. INPUTS (sources in the Model Inputs tab) ----------
# Efficacy: Lindson et al. 2023 Cochrane network meta-analysis
p_control <- 0.06
or_to_p <- function(p0, or) {
  odds <- p0 / (1 - p0) * or
  odds / (1 + odds)
}
p_quit_vareni <- or_to_p(p_control, 2.33)
p_quit_nrt    <- or_to_p(p_control, 1.37)

# Costs: NHS Drug Tariff (2025 prices)
cost_vareni <- 6  * 27.30    # 12-week course
cost_nrt    <- 12 * 9.97     # 12-week course

# Relapse (Hawkins 2010; Krall 2002; as reported in Keeney et al. 2021)
relapse_prob <- function(cycle) {
  ifelse(cycle <= 5, 0.13, ifelse(cycle <= 10, 0.03, 0.0009))
}

# Mortality: ONS National Life Tables UK 2021-2023 (qx = chance of dying in a year)
ref_age <- c(40, 60, 70, 80)
qx_m    <- c(0.001731, 0.008134, 0.019951, 0.055679)   # males
qx_f    <- c(0.001004, 0.005261, 0.013278, 0.039758)   # females
qx_avg  <- (qx_m + qx_f) / 2
gomp    <- lm(log(qx_avg) ~ ref_age)                   # smooth curve through the ONS points
qx_general <- function(age) {
  pmin(1, exp(coef(gomp)[1] + coef(gomp)[2] * age))
}

# Smoking raises mortality. Smokers about 3x never-smokers (Jha 2013; Pirie 2013);
# former smokers carry about a quarter of the excess risk (Jha 2020):
# former = 1 + (3 - 1)/4 = 1.5, so smoker vs quitter = 3 / 1.5 = 2.0
rr_smoker <- 2.0

# Utilities by age band (pooled European EQ-5D-3L norms incl. UK; male/female averaged)
utility <- function(age) {
  ifelse(age < 55, 0.9275, ifelse(age < 65, 0.8855, ifelse(age < 75, 0.8695, 0.793)))
}

start_age <- 45
n_cycles  <- 55                  # ages 45 to 99
disc      <- 0.035               # NICE reference case

# ---------- 2. THE MODEL ----------
run_markov <- function(p_quit, drug_cost, rr = rr_smoker, discount = disc) {
  S <- 1 - p_quit      # smokers at the start
  Q <- p_quit          # quitters at the start
  D <- 0               # dead
  qalys <- 0; lys <- 0
  for (t in 1:n_cycles) {
    age   <- start_age + t - 1
    q_gen <- qx_general(age)
    q_Q   <- q_gen                  # quitters: general-population mortality
    q_S   <- min(1, rr * q_gen)     # smokers: higher mortality
    r     <- relapse_prob(t)

    # transitions over one year
    Q_new <- Q * (1 - q_Q) * (1 - r)
    S_new <- S * (1 - q_S) + Q * (1 - q_Q) * r
    D_new <- D + Q * q_Q + S * q_S
    stopifnot(abs(S_new + Q_new + D_new - 1) < 1e-10)   # check: cohort always sums to 100%

    # half-cycle correction: average of alive at start and end of the year
    alive_avg <- ((S + Q) + (S_new + Q_new)) / 2
    df <- 1 / (1 + discount)^(t - 1)         # discount factor
    qalys <- qalys + alive_avg * utility(age) * df
    lys   <- lys   + alive_avg * df

    S <- S_new; Q <- Q_new; D <- D_new
  }
  c(cost = drug_cost, qalys = qalys, life_years = lys)
}

# ---------- 3. RUN BOTH STRATEGIES ----------
vareni <- run_markov(p_quit_vareni, cost_vareni)
nrt    <- run_markov(p_quit_nrt,    cost_nrt)

delta_cost <- vareni["cost"]  - nrt["cost"]
delta_qaly <- vareni["qalys"] - nrt["qalys"]
delta_ly   <- vareni["life_years"] - nrt["life_years"]
icer       <- delta_cost / delta_qaly

res <- rbind(varenicline = vareni, NRT = nrt)
print(round(res, 3))
cat("\nIncremental cost:", round(delta_cost, 2),
    "\nIncremental QALYs:", round(delta_qaly, 4),
    "\nIncremental life years:", round(delta_ly, 4),
    "\nICER (GBP per QALY):", round(icer, 0), "\n")

# ---------- 4. SANITY CHECK ----------
# The cohort-sums-to-100% check runs inside the model on every cycle.
# Check 2: if smoking carried no extra mortality risk, quitting should add nothing
no_risk <- run_markov(p_quit_vareni, 0, rr = 1) - run_markov(p_quit_nrt, 0, rr = 1)
cat("QALY difference if smoking had no extra mortality (should be 0):",
    round(no_risk["qalys"], 6), "\n")

# ---------- 5. ONE-WAY SENSITIVITY ANALYSIS ----------
icer_for <- function(pq_v, pq_n, rr = rr_smoker, discount = disc) {
  v <- run_markov(pq_v, cost_vareni, rr, discount)
  n <- run_markov(pq_n, cost_nrt,    rr, discount)
  unname((v["cost"] - n["cost"]) / (v["qalys"] - n["qalys"]))
}

sens <- data.frame(
  scenario = c("Base case",
               "Smoker mortality ratio 1.5",
               "Smoker mortality ratio 3.0",
               "Discount rate 0%",
               "Real-world NRT quit rate 21.2% (Taylor 2017)"),
  icer = c(icer_for(p_quit_vareni, p_quit_nrt),
           icer_for(p_quit_vareni, p_quit_nrt, rr = 1.5),
           icer_for(p_quit_vareni, p_quit_nrt, rr = 3.0),
           icer_for(p_quit_vareni, p_quit_nrt, discount = 0),
           icer_for(or_to_p(0.212, 2.33 / 1.37), 0.212))
)
sens$icer <- round(sens$icer, 0)
print(sens)
