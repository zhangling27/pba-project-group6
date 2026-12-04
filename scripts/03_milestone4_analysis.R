library(readr)

data_path <- "data/processed/olist_delivery_analysis.csv"
orders <- read_csv(data_path, show_col_types = FALSE)
stopifnot(
  nrow(orders) == 86834L,
  !anyNA(orders$order_id),
  anyDuplicated(orders$order_id) == 0L,
  all(is.finite(orders$seller_delay_days)),
  all(is.finite(orders$final_delay_days))
)

delivery_model <- lm(final_delay_days ~ seller_delay_days, data = orders)
seller_delay_slope <- unname(coef(delivery_model)["seller_delay_days"])
model_r_squared <- summary(delivery_model)$r.squared
n_orders <- nobs(delivery_model)

# Resample paired order rows and recompute the simple regression slope.
# With one predictor and an intercept, the slope is covariance / variance.
set.seed(4066)
n_bootstrap <- 2000L
bootstrap_slopes <- numeric(n_bootstrap)
for (replicate_id in seq_len(n_bootstrap)) {
  rows <- sample.int(n_orders, n_orders, replace = TRUE)
  seller_days <- orders$seller_delay_days[rows]
  final_days <- orders$final_delay_days[rows]
  bootstrap_slopes[replicate_id] <- cov(seller_days, final_days) / var(seller_days)
}
bootstrap_ci <- quantile(bootstrap_slopes, c(0.025, 0.975), names = FALSE)

milestone4_estimates <- data.frame(
  Term = "Seller handoff delay (per 24-hour day)",
  Estimate = sprintf("%.2f", seller_delay_slope),
  `95% bootstrap CI` = sprintf("[%.2f, %.2f]", bootstrap_ci[1], bootstrap_ci[2]),
  check.names = FALSE
)

output_dir <- "outputs/milestone4"
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
write_csv(
  data.frame(
    term = "seller_delay_days",
    estimate = seller_delay_slope,
    ci_95_lower = bootstrap_ci[1],
    ci_95_upper = bootstrap_ci[2],
    n_orders = n_orders,
    r_squared = model_r_squared,
    n_bootstrap = n_bootstrap
  ),
  file.path(output_dir, "milestone4_estimates.csv")
)

if (sys.nframe() == 0L) {
  print(milestone4_estimates, row.names = FALSE)
  cat(sprintf("Orders: %s | R-squared: %.3f\n", n_orders, model_r_squared))
}
