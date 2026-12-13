library(tidyverse)

if (sys.nframe() == 0L) {
  source("scripts/10_regression_sensitivity.R")
}

residual_orders <- tibble(
  fitted_days = fitted(sensitivity_full_model),
  residual_days = residuals(sensitivity_full_model)
)
residual_bands <- residual_orders |>
  mutate(fitted_band = ntile(fitted_days, 10)) |>
  group_by(fitted_band) |>
  summarize(
    n_orders = n(), mean_fitted = mean(fitted_days),
    mean_residual = mean(residual_days),
    p10 = quantile(residual_days, 0.10),
    p90 = quantile(residual_days, 0.90),
    .groups = "drop"
  )
stopifnot(sum(residual_bands$n_orders) == nobs(sensitivity_full_model))
print(residual_bands, n = Inf)

residual_figure <- ggplot(residual_bands, aes(mean_fitted, mean_residual)) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = "#666666") +
  geom_linerange(aes(ymin = p10, ymax = p90), colour = "#6D91A5", linewidth = 0.8) +
  geom_line(colour = "#286889", linewidth = 0.8) +
  geom_point(colour = "#286889", size = 2.5) +
  labs(x = "Mean fitted final delivery delay within decile (calendar days)",
       y = "Residual (calendar days)") +
  theme_minimal(base_size = 12)

dir.create("outputs/final", recursive = TRUE, showWarnings = FALSE)
ggsave("outputs/final/baseline_residual_diagnostics.png", residual_figure,
       width = 7.5, height = 3.5, dpi = 300, bg = "white")
write_csv(residual_bands, "outputs/final/baseline_residual_deciles.csv")
