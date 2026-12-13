library(tidyverse)

state_analysis <- new.env()
source("scripts/04_eda_state.R", local = state_analysis)

purchase_dates <- read_csv(
  "data/raw/olist_orders_dataset.csv",
  col_select = c(order_id, order_purchase_timestamp), show_col_types = FALSE
)
model_orders <- state_analysis$state_orders |>
  left_join(purchase_dates, by = "order_id", relationship = "one-to-one") |>
  mutate(
    purchase_date = as.Date(order_purchase_timestamp),
    month_start = as.Date(format(purchase_date, "%Y-%m-01")),
    purchase_month = factor(month_start)
  )
stopifnot(
  nrow(model_orders) == 86834L,
  anyDuplicated(model_orders$order_id) == 0L,
  !anyNA(model_orders$purchase_month),
  all(is.finite(model_orders$final_delay_days))
)
sample_period <- range(model_orders$purchase_date)

delay_distribution <- model_orders |>
  select(seller_delay_days, final_delay_days) |>
  pivot_longer(everything(), names_to = "measure", values_to = "days") |>
  mutate(measure = factor(
    measure, levels = c("seller_delay_days", "final_delay_days"),
    labels = c("Seller handoff delay (24-hour days)", "Final delivery delay (calendar days)")
  ))
delay_statistics <- delay_distribution |>
  group_by(measure) |>
  summarize(
    q05 = quantile(days, 0.05), median = median(days),
    q95 = quantile(days, 0.95), visible_share = mean(between(days, -40, 40)),
    .groups = "drop"
  )
delay_correlation <- with(model_orders, cor(seller_delay_days, final_delay_days))

monthly_rates <- model_orders |>
  group_by(month_start) |>
  summarize(n_orders = n(), `Seller handoff late` = mean(seller_late),
            `Final delivery late` = mean(final_late), .groups = "drop")
monthly_long <- monthly_rates |>
  filter(month_start >= as.Date("2017-01-01")) |>
  pivot_longer(c(`Seller handoff late`, `Final delivery late`),
               names_to = "measure", values_to = "rate")

distribution_plot <- ggplot(delay_distribution, aes(days)) +
  geom_histogram(binwidth = 1, boundary = 0, fill = "#286889") +
  geom_vline(xintercept = 0, colour = "#A34327", linetype = "dashed", linewidth = 0.6) +
  facet_wrap(vars(measure), ncol = 1, scales = "free_y") +
  coord_cartesian(xlim = c(-40, 40)) +
  labs(x = "Days relative to the relevant deadline", y = "Orders per one-day bin") +
  theme_minimal(base_size = 11)

monthly_plot <- ggplot(monthly_long, aes(month_start, rate, colour = measure)) +
  geom_line(linewidth = 0.8) +
  geom_point(size = 1.6) +
  scale_color_manual(values = c("Seller handoff late" = "#A34327",
                                "Final delivery late" = "#286889")) +
  scale_y_continuous(labels = scales::label_percent(), limits = c(0, NA)) +
  scale_x_date(date_breaks = "4 months", date_labels = "%b %Y") +
  labs(x = "Purchase month", y = "Share of orders classified as late", colour = NULL) +
  theme_minimal(base_size = 11) +
  theme(legend.position = "top")

print(delay_statistics)
print(monthly_rates, n = Inf)

output_dir <- "outputs/final"
ggsave(file.path(output_dir, "delay_distributions.png"), distribution_plot,
       width = 7.5, height = 4.2, dpi = 300, bg = "white")
ggsave(file.path(output_dir, "monthly_late_rates.png"), monthly_plot,
       width = 7.5, height = 3.4, dpi = 300, bg = "white")
