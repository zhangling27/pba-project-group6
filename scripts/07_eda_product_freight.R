source("scripts/06_eda_distributions.R", local = TRUE)

item_attributes <- read_csv(
  "data/raw/olist_order_items_dataset.csv",
  col_select = c(order_id, product_id, freight_value), show_col_types = FALSE
) |>
  add_count(order_id, name = "item_count") |>
  filter(item_count == 1) |>
  select(-item_count)
products <- read_csv("data/raw/olist_products_dataset.csv",
                     col_select = c(product_id, product_category_name, product_weight_g),
                     show_col_types = FALSE)
category_names <- read_csv("data/raw/product_category_name_translation.csv",
                           show_col_types = FALSE)

product_orders <- model_orders |>
  left_join(item_attributes, by = "order_id", relationship = "one-to-one") |>
  left_join(products, by = "product_id", relationship = "many-to-one") |>
  left_join(category_names, by = "product_category_name", relationship = "many-to-one",
            na_matches = "never") |>
  mutate(
    weight_kg = if_else(product_weight_g > 0, product_weight_g / 1000, NA_real_),
    freight_10_brl = if_else(freight_value >= 0, freight_value / 10, NA_real_),
    category_label = coalesce(product_category_name_english, product_category_name)
  )
stopifnot(nrow(product_orders) == nrow(model_orders),
          anyDuplicated(product_orders$order_id) == 0L)

attribute_audit <- product_orders |>
  summarize(
    n_orders = n(), unmatched_product_id = sum(is.na(product_id)),
    missing_weight = sum(is.na(product_weight_g)),
    nonpositive_weight = sum(product_weight_g <= 0, na.rm = TRUE),
    missing_or_invalid_freight = sum(is.na(freight_10_brl)),
    missing_category = sum(is.na(category_label))
  )
print(attribute_audit, width = Inf)

# Use the eight most frequent categories, selected by sample size alone.
top_categories <- product_orders |>
  filter(!is.na(category_label)) |>
  count(category_label, sort = TRUE) |>
  slice_head(n = 8) |>
  pull(category_label)
product_orders <- product_orders |>
  mutate(category_group = factor(
    if_else(is.na(category_label), NA_character_,
            if_else(category_label %in% top_categories, category_label, "Other")),
    levels = c(top_categories, "Other")
  ))
complete_orders <- product_orders |>
  filter(!is.na(weight_kg), !is.na(freight_10_brl), !is.na(category_group))
stopifnot(nrow(complete_orders) > 0, nrow(complete_orders) <= nrow(model_orders))

numeric_eda <- product_orders |>
  select(weight_kg, freight_value) |>
  pivot_longer(everything(), names_to = "measure", values_to = "value") |>
  mutate(measure = recode(measure, weight_kg = "Product weight (kg)",
                         freight_value = "Freight charge (BRL)")) |>
  filter(!is.na(value), value >= 0)
attribute_quantiles <- numeric_eda |>
  group_by(measure) |>
  summarize(n = n(), q25 = quantile(value, 0.25), median = median(value),
            q75 = quantile(value, 0.75), q99 = quantile(value, 0.99), .groups = "drop")

attribute_rates <- bind_rows(
  product_orders |> transmute(final_late, measure = "Product weight",
    group = as.character(cut(weight_kg, c(0, 0.5, 2, Inf),
                            labels = c("0-0.5 kg", ">0.5-2 kg", ">2 kg")))),
  product_orders |> transmute(final_late, measure = "Freight charge",
    group = as.character(cut(freight_10_brl * 10, c(-Inf, 15, 25, Inf),
                            labels = c("0-15 BRL", ">15-25 BRL", ">25 BRL")))),
  product_orders |> transmute(final_late, measure = "Product category",
    group = str_replace_all(as.character(category_group), "_", " "))
) |>
  filter(!is.na(group)) |>
  group_by(measure, group) |>
  summarize(n_orders = n(), n_late = sum(final_late), rate = mean(final_late), .groups = "drop")
print(attribute_quantiles)
print(attribute_rates, n = Inf)
cat("Complete product and freight observations:", nrow(complete_orders), "\n")

attribute_distribution <- numeric_eda |>
  left_join(select(attribute_quantiles, measure, q99), by = "measure") |>
  filter(value <= q99) |>
  ggplot(aes(value)) +
  geom_histogram(bins = 35, fill = "#286889") +
  facet_wrap(vars(measure), scales = "free") +
  labs(x = NULL, y = "Orders per bin") +
  theme_minimal(base_size = 12)

attribute_plot <- attribute_rates |>
  mutate(measure = factor(measure, levels = c("Product weight", "Freight charge", "Product category")),
         label = sprintf("%s (n = %s)", scales::percent(rate, accuracy = 0.1),
                         format(n_orders, big.mark = ",", trim = TRUE))) |>
  ggplot(aes(x = rate, y = reorder(group, rate))) +
  geom_col(fill = "#286889", width = 0.68) +
  geom_text(aes(label = label), hjust = -0.07, size = 3.2) +
  facet_grid(rows = vars(measure), scales = "free_y", space = "free_y") +
  scale_x_continuous(labels = scales::label_percent(), expand = expansion(mult = c(0, 0.75))) +
  labs(x = "Final late-delivery rate", y = NULL) +
  theme_minimal(base_size = 11) +
  theme(panel.grid.major.y = element_blank())

ggsave(file.path(output_dir, "product_freight_distributions.png"), attribute_distribution,
       width = 7.5, height = 2.7, dpi = 300, bg = "white")
ggsave(file.path(output_dir, "product_freight_late_rates.png"), attribute_plot,
       width = 7.5, height = 5.2, dpi = 300, bg = "white")
write_csv(attribute_rates, file.path(output_dir, "product_freight_eda.csv"))
