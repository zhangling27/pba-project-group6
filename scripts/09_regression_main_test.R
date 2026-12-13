# Reuse the Version B model and bootstrap interval from Milestone 4.
main_analysis <- new.env()
source("scripts/03_milestone4_analysis.R", local = main_analysis)

x <- main_analysis$orders$seller_delay_days
y <- main_analysis$orders$final_delay_days
x_centered <- x - mean(x)
sum_squares_x <- sum(x_centered^2)
observed_slope <- main_analysis$seller_delay_slope
stopifnot(isTRUE(all.equal(sum(x_centered * y) / sum_squares_x, observed_slope)))

# Week 14 permutation principle with the regression slope as the statistic.
set.seed(1406)
n_permutations <- 4999L
null_slopes <- replicate(n_permutations, {
  sum(x_centered * sample(y, replace = FALSE)) / sum_squares_x
})
n_as_extreme <- sum(abs(null_slopes) >= abs(observed_slope))
permutation_p <- (n_as_extreme + 1) / (n_permutations + 1)

main_test <- data.frame(
  n_orders = main_analysis$n_orders,
  slope = observed_slope,
  ci_95_lower = main_analysis$bootstrap_ci[1],
  ci_95_upper = main_analysis$bootstrap_ci[2],
  r_squared = main_analysis$model_r_squared,
  n_permutations = n_permutations,
  n_as_extreme = n_as_extreme,
  permutation_p = permutation_p
)

if (sys.nframe() == 0L) print(main_test, row.names = FALSE)
