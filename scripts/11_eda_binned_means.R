library(tidyverse)

binned_orders <- read_csv("data/processed/olist_delivery_analysis.csv",
                          show_col_types = FALSE)
stopifnot(nrow(binned_orders) == 86834L,
          anyDuplicated(binned_orders$order_id) == 0L,
          all(is.finite(binned_orders$seller_delay_days)),
          all(binned_orders$final_late == (binned_orders$final_delay_days > 0)))

seller_binned_means <- binned_orders |>
  mutate(delay_band = cut(
    seller_delay_days, breaks = c(-Inf, -10, -7, -4, -2, 0, 1, 3, 7, Inf),
    labels = c("<= -10", "(-10, -7]", "(-7, -4]", "(-4, -2]", "(-2, 0]",
               "(0, 1]", "(1, 3]", "(3, 7]", "> 7")
  )) |>
  group_by(delay_band) |>
  summarize(n_orders = n(), mean_seller_delay = mean(seller_delay_days),
            mean_final_delay = mean(final_delay_days), .groups = "drop")
stopifnot(nrow(seller_binned_means) == 9L,
          sum(seller_binned_means$n_orders) == nrow(binned_orders))
print(seller_binned_means, n = Inf)

binned_figure <- ggplot(seller_binned_means, aes(mean_seller_delay, mean_final_delay)) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = "#666666") +
  geom_vline(xintercept = 0, linetype = "dashed", colour = "#666666") +
  geom_line(colour = "#286889", linewidth = 0.8) +
  geom_point(colour = "#286889", size = 2.8) +
  labs(x = "Mean seller handoff delay within band (24-hour days)",
       y = "Mean final delivery delay (calendar days)") +
  theme_minimal(base_size = 12)

dir.create("outputs/final", recursive = TRUE, showWarnings = FALSE)
ggsave("outputs/final/seller_delay_binned_means.png", binned_figure,
       width = 7.5, height = 3.25, dpi = 300, bg = "white")
write_csv(seller_binned_means, "outputs/final/seller_delay_binned_means.csv")

# A schematic example, with equally spaced markers rather than a scaled clock.
timeline_events <- tibble(
  position = 1:4,
  event = c("Seller shipping\ndeadline", "Carrier\nhandoff",
            "Estimated\ndelivery date", "Actual customer\ndelivery"),
  time = c("Sep 1, 18:00", "Sep 4, 18:00", "Sep 11, 00:00", "Sep 11, 15:00")
)
timeline_figure <- ggplot(timeline_events, aes(position, 0)) +
  geom_line(colour = "#7694A2", linewidth = 1.1) +
  geom_point(colour = "#286889", size = 4) +
  geom_text(aes(y = 0.37, label = event), fontface = "bold", size = 4.1,
            lineheight = 1) +
  geom_text(aes(y = -0.26, label = time), size = 3.9) +
  scale_x_continuous(limits = c(0.36, 4.65)) +
  scale_y_continuous(limits = c(-0.48, 0.70)) +
  theme_void()
ggsave("outputs/final/illustrative_order_timeline.png", timeline_figure,
       width = 7.5, height = 2.05, dpi = 300, bg = "white")
