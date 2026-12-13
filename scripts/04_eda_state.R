library(tidyverse)

sample_orders <- read_csv("data/processed/olist_delivery_analysis.csv",
                          show_col_types = FALSE)
order_customers <- read_csv("data/raw/olist_orders_dataset.csv",
                            col_select = c(order_id, customer_id), show_col_types = FALSE)
items <- read_csv("data/raw/olist_order_items_dataset.csv",
                  col_select = c(order_id, seller_id), show_col_types = FALSE)
single_item_sellers <- items |>
  add_count(order_id, name = "item_count") |>
  filter(item_count == 1) |>
  select(order_id, seller_id)
customers <- read_csv("data/raw/olist_customers_dataset.csv",
                      col_select = c(customer_id, customer_state), show_col_types = FALSE)
sellers <- read_csv("data/raw/olist_sellers_dataset.csv",
                    col_select = c(seller_id, seller_state), show_col_types = FALSE)

stopifnot(
  nrow(sample_orders) == 86834L,
  all(is.finite(sample_orders$seller_delay_days)),
  all(sample_orders$final_late == (sample_orders$final_delay_days > 0))
)

# Keep the existing analysis sample and check join cardinality explicitly.
joined <- sample_orders |>
  left_join(order_customers, by = "order_id", relationship = "one-to-one") |>
  left_join(single_item_sellers, by = "order_id", relationship = "one-to-one") |>
  left_join(customers, by = "customer_id", relationship = "many-to-one") |>
  left_join(sellers, by = "seller_id", relationship = "many-to-one")

stopifnot(nrow(joined) == nrow(sample_orders), anyDuplicated(joined$order_id) == 0L)
join_audit <- joined |>
  summarize(
    n_orders = n(),
    missing_customer_id = sum(is.na(customer_id)),
    missing_seller_id = sum(is.na(seller_id)),
    missing_customer_state = sum(is.na(customer_state)),
    missing_seller_state = sum(is.na(seller_state)),
    missing_either_state = sum(is.na(customer_state) | is.na(seller_state))
  )
print(join_audit, width = Inf)

delay_labels <- c("On time", ">0 to 1 day", ">1 to 3 days", ">3 days")
state_orders <- joined |>
  filter(!is.na(customer_state), !is.na(seller_state)) |>
  mutate(
    cross_state = as.integer(customer_state != seller_state),
    delay_group = cut(seller_delay_days, c(-Inf, 0, 1, 3, Inf),
                      labels = delay_labels, right = TRUE),
    state_group = factor(if_else(customer_state == seller_state, "Same state", "Cross-state"),
                         levels = c("Same state", "Cross-state"))
  )
subgroups <- state_orders |>
  group_by(delay_group, state_group) |>
  summarize(
    n_orders = n(),
    final_late_n = sum(final_late),
    final_late_rate = mean(final_late),
    .groups = "drop"
  )

stopifnot(
  nrow(subgroups) == 8L,
  sum(subgroups$n_orders) == nrow(joined) - join_audit$missing_either_state,
  sum(subgroups$final_late_n) == sum(joined$final_late[
    !is.na(joined$customer_state) & !is.na(joined$seller_state)
  ])
)
print(subgroups, n = Inf)

bar_position <- position_dodge(width = 0.8)
figure <- subgroups |>
  mutate(label = sprintf("%.1f%%\n(n = %s)", 100 * final_late_rate,
                         format(n_orders, big.mark = ",", trim = TRUE))) |>
  ggplot(aes(delay_group, final_late_rate, fill = state_group)) +
  geom_col(position = bar_position, width = 0.72) +
  geom_text(aes(label = label), position = bar_position, vjust = -0.25,
            lineheight = 0.95, size = 3.5, show.legend = FALSE) +
  scale_fill_manual(values = c("Same state" = "#2C7FB8", "Cross-state" = "#C65D18")) +
  scale_y_continuous(labels = scales::label_percent(),
                     expand = expansion(mult = c(0, 0.19))) +
  labs(
    title = "Final late-delivery rates by seller handoff delay",
    x = "Seller handoff after the shipping deadline (24-hour days)",
    y = "Final late-delivery rate",
    fill = NULL,
    caption = paste(
      "Olist delivered single-item orders with known seller and customer states.",
      "Final delivery is late when it occurs after the estimated calendar date.",
      sep = "\n"
    )
  ) +
  theme_minimal(base_size = 12) +
  theme(
    legend.position = "top",
    plot.title.position = "plot",
    plot.caption = element_text(hjust = 0),
    panel.grid.major.x = element_blank(),
    panel.grid.minor = element_blank()
  )

output_dir <- "outputs/final"
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
write_csv(subgroups, file.path(output_dir, "delay_by_state_summary.csv"))
ggsave(file.path(output_dir, "delay_by_state.png"), figure,
       width = 8.2, height = 4.8, dpi = 300, bg = "white")
