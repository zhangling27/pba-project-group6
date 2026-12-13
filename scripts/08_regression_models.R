source("scripts/07_eda_product_freight.R", local = TRUE)

# Keep the Milestone 4 full-sample simple model as the headline comparison.
baseline_fit <- lm(final_delay_days ~ seller_delay_days, data = model_orders)
complete_baseline <- lm(final_delay_days ~ seller_delay_days, data = complete_orders)
complete_context <- lm(final_delay_days ~ seller_delay_days + cross_state + purchase_month,
                       data = complete_orders)
complete_adjusted <- lm(
  final_delay_days ~ seller_delay_days + cross_state + purchase_month +
    weight_kg + freight_10_brl + category_group,
  data = complete_orders
)
fits <- list(
  "Baseline (full sample)" = baseline_fit,
  "Baseline (complete cases)" = complete_baseline,
  "+ State and month" = complete_context,
  "+ Weight, freight, and category" = complete_adjusted
)
stopifnot(all(vapply(fits[-1], nobs, integer(1)) == nrow(complete_orders)))
model_comparison <- tibble(
  model = names(fits), n_orders = vapply(fits, nobs, integer(1)),
  seller_slope = vapply(fits, function(fit) unname(coef(fit)["seller_delay_days"]), numeric(1)),
  cross_state = vapply(fits, function(fit) unname(coef(fit)["cross_state"]), numeric(1)),
  adjusted_r_squared = vapply(fits, function(fit) summary(fit)$adj.r.squared, numeric(1))
)
adjusted_coefficients <- tibble(
  term = names(coef(complete_adjusted)), estimate = unname(coef(complete_adjusted))
)
print(model_comparison, width = Inf)
print(filter(adjusted_coefficients, term %in% c("weight_kg", "freight_10_brl") |
               startsWith(term, "category_group")), n = Inf)

# Keep the existing full-sample state interaction and order-level bootstrap.
state_model <- lm(final_delay_days ~ seller_delay_days * cross_state, data = model_orders)
same_slope <- unname(coef(state_model)["seller_delay_days"])
slope_gap <- unname(coef(state_model)["seller_delay_days:cross_state"])
set.seed(4066)
group_bootstrap <- lapply(split(model_orders, model_orders$cross_state), function(group) {
  replicate(2000L, {
    rows <- sample.int(nrow(group), replace = TRUE)
    x <- group$seller_delay_days[rows]
    y <- group$final_delay_days[rows]
    cov(x, y) / var(x)
  })
})
intervals <- apply(cbind(group_bootstrap[["0"]], group_bootstrap[["1"]],
                         group_bootstrap[["1"]] - group_bootstrap[["0"]]),
                   2, quantile, probs = c(0.025, 0.975))
state_slopes <- tibble(
  term = c("Same state", "Cross-state", "Cross-state minus same state"),
  estimate = c(same_slope, same_slope + slope_gap, slope_gap),
  ci_95_lower = intervals[1, ], ci_95_upper = intervals[2, ],
  n_orders = c(sum(model_orders$cross_state == 0L),
               sum(model_orders$cross_state == 1L), nobs(state_model))
)
write_csv(model_comparison, file.path(output_dir, "model_comparison.csv"))
write_csv(adjusted_coefficients, file.path(output_dir, "adjusted_coefficients.csv"))
write_csv(state_slopes, file.path(output_dir, "state_interaction_estimates.csv"))
