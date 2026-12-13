library(tidyverse)

window_analysis <- new.env()
source("scripts/05_eda_delivery_window.R", local = window_analysis)

delivery_timestamps <- read_csv(
  "data/raw/olist_orders_dataset.csv",
  col_select = c(order_id, order_delivered_customer_date), show_col_types = FALSE
)
definitions <- window_analysis$window_orders |>
  left_join(delivery_timestamps, by = "order_id", relationship = "one-to-one") |>
  mutate(
    late_a = order_delivered_customer_date > order_estimated_delivery_date,
    late_b = as.Date(order_delivered_customer_date) > as.Date(order_estimated_delivery_date)
  )
stopifnot(
  nrow(definitions) == 86834L, anyDuplicated(definitions$order_id) == 0L,
  all(definitions$late_b == definitions$final_late),
  all(!definitions$late_b | definitions$late_a)
)
definition_overall <- definitions |>
  summarize(
    n_orders = n(), n_late_a = sum(late_a), n_late_b = sum(late_b),
    reclassified = sum(late_a != late_b),
    reclassified_on_estimated_date = sum(
      late_a != late_b &
        as.Date(order_delivered_customer_date) == as.Date(order_estimated_delivery_date)
    )
  )
stopifnot(definition_overall$reclassified ==
            definition_overall$n_late_a - definition_overall$n_late_b,
          definition_overall$reclassified ==
            definition_overall$reclassified_on_estimated_date)

compare_definitions <- function(grouped_orders) {
  grouped_orders |>
    summarize(n_orders = n(), rate_a = mean(late_a), rate_b = mean(late_b),
              .groups = "drop")
}
definition_by_delay <- definitions |>
  group_by(delay_band) |>
  compare_definitions()
definition_by_window <- definitions |>
  filter(delivery_window_days >= 0) |>
  group_by(delay_band, window_band) |>
  compare_definitions()
stopifnot(
  sum(definition_by_delay$n_orders) == nrow(definitions),
  sum(definition_by_window$n_orders) == nrow(window_analysis$eligible)
)
print(definition_overall, width = Inf)
print(definition_by_delay, n = Inf)
print(definition_by_window, n = Inf)
write_csv(definition_by_delay, "outputs/final/definition_by_delay.csv")
write_csv(definition_by_window, "outputs/final/definition_by_window.csv")
