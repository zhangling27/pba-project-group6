library(readr)

sensitivity_orders <- read_csv(
  "data/processed/olist_delivery_analysis.csv", show_col_types = FALSE
)
stopifnot(
  nrow(sensitivity_orders) == 86834L,
  !anyNA(sensitivity_orders$order_id),
  anyDuplicated(sensitivity_orders$order_id) == 0L,
  all(is.finite(sensitivity_orders$seller_delay_days)),
  all(is.finite(sensitivity_orders$final_delay_days)),
  all(sensitivity_orders$final_late == (sensitivity_orders$final_delay_days > 0))
)

trim_cutoffs <- quantile(
  sensitivity_orders$seller_delay_days, c(0.01, 0.99), type = 7, names = FALSE
)
below_cutoff <- sensitivity_orders$seller_delay_days < trim_cutoffs[1]
above_cutoff <- sensitivity_orders$seller_delay_days > trim_cutoffs[2]
trim_counts <- c(earliest = sum(below_cutoff), latest = sum(above_cutoff))
central_orders <- sensitivity_orders[!below_cutoff & !above_cutoff, ]

sensitivity_full_model <- lm(final_delay_days ~ seller_delay_days, data = sensitivity_orders)
sensitivity_trim_model <- lm(final_delay_days ~ seller_delay_days, data = central_orders)
stopifnot(nobs(sensitivity_trim_model) + sum(trim_counts) == nobs(sensitivity_full_model))

trim_comparison <- data.frame(
  sample = c("Full analytical sample", "Central seller-delay range"),
  n_orders = c(nobs(sensitivity_full_model), nobs(sensitivity_trim_model)),
  seller_slope = c(
    unname(coef(sensitivity_full_model)["seller_delay_days"]),
    unname(coef(sensitivity_trim_model)["seller_delay_days"])
  )
)

if (sys.nframe() == 0L) {
  print(setNames(trim_cutoffs, c("1st percentile", "99th percentile")))
  print(trim_counts)
  print(trim_comparison, row.names = FALSE)
}
