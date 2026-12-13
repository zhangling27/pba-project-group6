library(tidyverse)

orders <- read_csv("data/processed/olist_delivery_analysis.csv", show_col_types = FALSE)
estimates <- read_csv(
  "data/raw/olist_orders_dataset.csv",
  col_select = c(order_id, order_estimated_delivery_date), show_col_types = FALSE
)
deadlines <- read_csv(
  "data/raw/olist_order_items_dataset.csv",
  col_select = c(order_id, shipping_limit_date), show_col_types = FALSE
) |>
  add_count(order_id, name = "item_count") |>
  filter(item_count == 1) |>
  select(order_id, shipping_limit_date)

window_orders <- orders |>
  left_join(estimates, by = "order_id", relationship = "one-to-one") |>
  left_join(deadlines, by = "order_id", relationship = "one-to-one") |>
  mutate(
    delivery_window_days = as.integer(
      as.Date(order_estimated_delivery_date) - as.Date(shipping_limit_date)
    ),
    delay_band = cut(
      seller_delay_days, c(-Inf, 0, 1, 3, Inf),
      labels = c("On time", ">0 to 1 day", ">1 to 3 days", ">3 days")
    ),
    # Approximate tercile cutoffs (14 and 20 days) from the initial distribution.
    window_band = cut(
      delivery_window_days, c(-Inf, 14, 20, Inf),
      labels = c("0-14 days", "15-20 days", "21+ days")
    )
  )

stopifnot(
  nrow(orders) == 86834L,
  nrow(window_orders) == nrow(orders),
  anyDuplicated(window_orders$order_id) == 0L,
  !anyNA(window_orders$delivery_window_days),
  !anyNA(window_orders$delay_band),
  all(window_orders$final_late == (window_orders$final_delay_days > 0))
)
print(quantile(window_orders$delivery_window_days, c(0, 0.25, 1/3, 0.5, 2/3, 0.75, 1)))
n_negative <- sum(window_orders$delivery_window_days < 0)
cat("Orders with a negative delivery window:", n_negative, "\n")

window_summary <- function(data) {
  data |>
    group_by(delay_band, window_band) |>
    summarize(
      n_orders = n(),
      final_late_n = sum(final_late),
      final_late_rate = mean(final_late),
      .groups = "drop"
    )
}

eligible <- window_orders |> filter(delivery_window_days >= 0)
window_by_delay <- window_summary(eligible)
stopifnot(
  nrow(window_by_delay) == 12L,
  sum(window_by_delay$n_orders) == nrow(window_orders) - n_negative,
  sum(window_by_delay$final_late_n) == sum(eligible$final_late),
  all(window_by_delay$final_late_rate ==
        window_by_delay$final_late_n / window_by_delay$n_orders)
)
print(window_by_delay, n = Inf)

# Sensitivity check: place negative windows in the shortest group.
including_negative <- window_orders |>
  mutate(window_band = forcats::fct_recode(window_band, "14 days or less" = "0-14 days")) |>
  window_summary()
print(including_negative, n = Inf)

position <- position_dodge(width = 0.9)
window_figure <- ggplot(window_by_delay, aes(delay_band, final_late_rate, fill = window_band)) +
  geom_col(position = position, width = 0.84) +
  geom_text(
    aes(label = scales::percent(final_late_rate, accuracy = 0.1)),
    position = position, vjust = -0.4, size = 3.7, show.legend = FALSE
  ) +
  scale_fill_manual(values = c("#A34327", "#DAA459", "#286889")) +
  scale_y_continuous(labels = scales::label_percent(),
                     expand = expansion(mult = c(0, 0.12))) +
  labs(
    title = "Final late-delivery rates by seller delay and delivery window",
    x = "Seller handoff delay (24-hour days)",
    y = "Final late-delivery rate",
    fill = "Planned delivery window",
    caption = sprintf(
      paste(
        "Olist delivered single-item orders (n = %s). The planned window is the estimated delivery",
        "date minus the seller shipping deadline, in calendar days. Late means delivery after",
        "the estimated date. %s orders with negative windows are excluded.", sep = "\n"
      ),
      format(nrow(eligible), big.mark = ","), format(n_negative, big.mark = ",")
    )
  ) +
  theme_minimal(base_size = 12) +
  theme(
    legend.position = "top", plot.title.position = "plot",
    plot.caption = element_text(hjust = 0),
    panel.grid.major.x = element_blank(), panel.grid.minor = element_blank()
  )

output_dir <- "outputs/final"
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
write_csv(window_by_delay, file.path(output_dir, "delay_by_window_summary.csv"))
ggsave(file.path(output_dir, "delay_by_window.png"), window_figure,
       width = 9, height = 5.2, dpi = 300, bg = "white")
