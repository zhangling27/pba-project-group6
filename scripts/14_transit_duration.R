library(tidyverse)

summarize_transit <- function(state_orders) {
  timestamps <- read_csv(
    "data/raw/olist_orders_dataset.csv",
    col_select = c(order_id, order_purchase_timestamp, order_delivered_carrier_date,
                   order_delivered_customer_date),
    show_col_types = FALSE
  )
  transit_orders <- state_orders |>
    select(order_id, delay_group, state_group) |>
    left_join(timestamps, by = "order_id", relationship = "one-to-one") |>
    mutate(
      transit_days = as.numeric(difftime(
        order_delivered_customer_date, order_delivered_carrier_date, units = "days"
      )),
      missing_timestamp = is.na(transit_days) | is.na(order_purchase_timestamp),
      reversed_transit = coalesce(transit_days < 0, FALSE),
      handoff_before_purchase = coalesce(
        order_delivered_carrier_date < order_purchase_timestamp, FALSE
      ),
      eligible = !(missing_timestamp | reversed_transit | handoff_before_purchase)
    )
  stopifnot(nrow(transit_orders) == nrow(state_orders),
            anyDuplicated(transit_orders$order_id) == 0L)

  audit <- transit_orders |>
    summarize(
      orders = n(), missing = sum(missing_timestamp),
      reversed_transit = sum(reversed_transit),
      handoff_before_purchase = sum(handoff_before_purchase),
      excluded = sum(!eligible), retained = sum(eligible),
      retained_zero = sum(eligible & transit_days == 0, na.rm = TRUE),
      max_retained_days = max(transit_days[eligible])
    )
  groups <- transit_orders |>
    filter(eligible) |>
    group_by(delay_group, state_group) |>
    summarize(
      n_orders = n(), median_days = median(transit_days),
      q1_days = quantile(transit_days, 0.25), q3_days = quantile(transit_days, 0.75),
      iqr_days = q3_days - q1_days, .groups = "drop"
    )
  stopifnot(nrow(groups) == 8L, sum(groups$n_orders) == audit$retained,
            audit$retained + audit$excluded == audit$orders)

  dodge <- position_dodge(width = 0.40)
  transit_plot <- ggplot(groups, aes(delay_group, median_days, colour = state_group)) +
    geom_linerange(aes(ymin = q1_days, ymax = q3_days), position = dodge, linewidth = 1.05) +
    geom_point(position = dodge, size = 2.8) +
    scale_colour_manual(values = c("Same state" = "#2C7FB8", "Cross-state" = "#A34327")) +
    scale_y_continuous(limits = c(0, NA), expand = expansion(mult = c(0, 0.07))) +
    labs(x = "Seller handoff delay band", y = "Handoff-to-delivery time (24-hour days)",
         colour = NULL) +
    theme_minimal(base_size = 12) +
    theme(legend.position = "top", panel.grid.major.x = element_blank(),
          panel.grid.minor = element_blank())

  dir.create("outputs/final", recursive = TRUE, showWarnings = FALSE)
  write_csv(audit, "outputs/final/transit_timestamp_audit.csv")
  write_csv(groups, "outputs/final/transit_by_state_and_delay.csv")
  ggsave("outputs/final/transit_by_state_and_delay.png", transit_plot,
         width = 7.5, height = 3.2, dpi = 300, bg = "white")
  list(audit = audit, groups = groups)
}

if (sys.nframe() == 0L) {
  state_inputs <- new.env()
  source("scripts/04_eda_state.R", local = state_inputs)
  transit <- summarize_transit(state_inputs$state_orders)
  print(transit$audit, width = Inf)
  print(transit$groups, n = Inf)
}
