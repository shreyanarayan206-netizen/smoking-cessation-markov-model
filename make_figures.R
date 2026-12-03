# =====================================================================
# make_figures.R
# Draws the figures used in the README, directly from markov_model.R.
# Run markov_model.R's logic first (this script does it for you), then:
#   Rscript make_figures.R
# Output: three PNG files in the "figures" folder.
# =====================================================================

# Run the model quietly so its objects (inputs, functions, results) are available
invisible(capture.output(source("markov_model.R")))

dir.create("figures", showWarnings = FALSE)

# Colours used throughout
col_smoker <- "#C0504D"   # red
col_quit   <- "#4F81BD"   # blue
col_dead   <- "#7F7F7F"   # grey
col_vareni <- "#2E7D32"   # green
col_nrt    <- "#E69F00"   # amber

# ---------------------------------------------------------------------
# FIGURE 1: decision tree for the quit attempt
# ---------------------------------------------------------------------
png("figures/decision_tree.png", width = 1800, height = 1000, res = 200, type = "cairo")
par(mar = c(0.5, 0.5, 2.5, 0.5))
plot(NA, xlim = c(0, 100), ylim = c(0, 100), axes = FALSE, xlab = "", ylab = "",
     main = "Decision tree: first-year quit outcome by treatment")

fmt_p <- function(p) sprintf("%.1f%%", 100 * p)

# decision node (square)
rect(0.5, 43, 11.5, 57, col = "white", border = "black", lwd = 2)
text(6, 50, "Quit\nattempt", cex = 0.8, font = 2)

# lines from decision node to the two chance nodes
segments(11.5, 50, 28, 75, lwd = 2)
segments(11.5, 50, 28, 25, lwd = 2)

# strategy labels
text(11, 90, "Varenicline", col = col_vareni, font = 2, cex = 0.95, adj = 0)
text(11, 84, sprintf("12-week course: GBP %.2f", cost_vareni), cex = 0.75, adj = 0)
text(11, 16, "Nicotine patch", col = col_nrt, font = 2, cex = 0.95, adj = 0)
text(11, 10, sprintf("12-week course: GBP %.2f", cost_nrt), cex = 0.75, adj = 0)

# chance nodes (circles)
symbols(32, 75, circles = 4, inches = FALSE, add = TRUE, bg = "white", fg = col_vareni, lwd = 2)
symbols(32, 25, circles = 4, inches = FALSE, add = TRUE, bg = "white", fg = col_nrt, lwd = 2)

# branches from chance nodes to outcomes
draw_outcome <- function(y_node, y_quit, y_smoke, p_quit, node_col) {
  segments(36, y_node, 62, y_quit, lwd = 2, col = node_col)
  segments(36, y_node, 62, y_smoke, lwd = 2, col = node_col)
  text(49, (y_node + y_quit) / 2 + 3.5, sprintf("Quit  p = %s", fmt_p(p_quit)), cex = 0.8, srt = 12)
  text(49, (y_node + y_smoke) / 2 - 3.5, sprintf("Still smoking  p = %s", fmt_p(1 - p_quit)), cex = 0.8, srt = -12)
  rect(62, y_quit - 5, 98, y_quit + 5, col = "#DCE6F1", border = col_quit, lwd = 2)
  text(80, y_quit, "Enter Markov model as QUITTER", cex = 0.8, font = 2)
  rect(62, y_smoke - 5, 98, y_smoke + 5, col = "#F2DCDB", border = col_smoker, lwd = 2)
  text(80, y_smoke, "Enter Markov model as SMOKER", cex = 0.8, font = 2)
}
draw_outcome(75, 91, 59, p_quit_vareni, col_vareni)
draw_outcome(25, 41, 9, p_quit_nrt, col_nrt)

mtext("Quit probabilities: baseline 6% x odds ratio (Lindson et al. 2023, Cochrane). Quit means abstinent at 6 months or longer.",
      side = 1, line = -0.5, cex = 0.6)
dev.off()

# ---------------------------------------------------------------------
# FIGURE 2: how the cohort moves between states over time
# ---------------------------------------------------------------------
trace_model <- function(p_quit) {
  S <- 1 - p_quit; Q <- p_quit; D <- 0
  out <- data.frame(age = start_age, smoker = S, quit = Q, dead = D)
  for (t in 1:n_cycles) {
    age   <- start_age + t - 1
    q_gen <- qx_general(age)
    r     <- relapse_prob(t)
    Q_new <- Q * (1 - q_gen) * (1 - r)
    S_new <- S * (1 - min(1, rr_smoker * q_gen)) + Q * (1 - q_gen) * r
    D_new <- D + Q * q_gen + S * min(1, rr_smoker * q_gen)
    S <- S_new; Q <- Q_new; D <- D_new
    out <- rbind(out, data.frame(age = age + 1, smoker = S, quit = Q, dead = D))
  }
  out
}
tr_v <- trace_model(p_quit_vareni)
tr_n <- trace_model(p_quit_nrt)

png("figures/cohort_trace.png", width = 2000, height = 900, res = 200, type = "cairo")
par(mfrow = c(1, 2), mar = c(4, 4, 3, 1))
plot_trace <- function(tr, title) {
  plot(tr$age, tr$smoker, type = "n", ylim = c(0, 1), xlab = "Age", ylab = "Proportion of cohort", main = title)
  lines(tr$age, tr$quit,   col = col_quit,   lwd = 3)
  lines(tr$age, tr$smoker, col = col_smoker, lwd = 3)
  lines(tr$age, tr$dead,   col = col_dead,   lwd = 3)
  grid(col = "grey90")
}
plot_trace(tr_v, "Varenicline")
legend("right", legend = c("Quit", "Smoker", "Dead"), col = c(col_quit, col_smoker, col_dead), lwd = 3, bty = "n", cex = 0.9)
plot_trace(tr_n, "Nicotine patch")
dev.off()

# ---------------------------------------------------------------------
# FIGURE 3: one-way sensitivity analysis
# ---------------------------------------------------------------------
sens_plot <- sens[order(sens$icer), ]
png("figures/sensitivity_analysis.png", width = 1800, height = 900, res = 200, type = "cairo")
par(mar = c(6.5, 17, 3, 2))
bars <- barplot(sens_plot$icer, horiz = TRUE, names.arg = sens_plot$scenario, las = 1,
                col = ifelse(sens_plot$scenario == "Base case", col_vareni, "#9DB7D5"),
                xlab = "ICER (GBP per QALY gained)", cex.names = 0.75,
                xlim = c(0, max(sens_plot$icer) * 1.15),
                main = "One-way sensitivity analysis: varenicline vs nicotine patch")
text(sens_plot$icer, bars, labels = format(sens_plot$icer, big.mark = ","), pos = 4, cex = 0.8)
abline(v = icer, lty = 2)
mtext("Dashed line = base case. Far below the GBP 20,000 per QALY threshold in every scenario.", side = 1, line = 5, cex = 0.65)
dev.off()

cat("Figures written to the 'figures' folder.\n")
