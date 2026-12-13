# PBA Final Project - Group 6

## Seller Fulfillment Delays and Final Delivery Performance in E-Commerce

This project examines how seller handoff delays are associated with final
delivery performance among delivered single-item orders in the Olist Brazilian
E-Commerce Public Dataset. The analysis is descriptive and associational, not
causal.

## Team Members

- Zhang Jia Ling
- Tneoh Song Xian
- Wu Yi Cing

## Data

To rebuild the analysis dataset, download the CSV files from the
[Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
and place them in `data/raw/`. Raw CSV files are intentionally excluded from
Git. See `data/raw/README.md` for the required file names.

Data preparation uses:

- `olist_orders_dataset.csv`
- `olist_order_items_dataset.csv`

## Reproduce the reports

Use R with the `tidyverse`, `knitr`, and `rmarkdown` packages, plus Quarto
with a LaTeX distribution. Run commands from the repository root. The
checked-in analysis CSV is sufficient for the two milestone reports:

```bash
quarto render reports/milestone3.qmd --output-dir outputs/milestone3
quarto render reports/milestone4.qmd --output-dir outputs/milestone4
```

The rendered PDFs are in `outputs/milestone3/reports/milestone3.pdf`
and `outputs/milestone4/reports/milestone4.pdf`.

Run `Rscript scripts/02_milestone3_eda.R` for just the figures and summaries,
or `Rscript scripts/03_milestone4_analysis.R` to regenerate
`outputs/milestone4/milestone4_estimates.csv` with the estimate and interval.
With the raw data available, `Rscript scripts/01_prepare_data.R` rebuilds the
processed CSV and writes the sample counts to `outputs/data-prep/`.

The final report also uses the raw orders and order-items CSVs listed above,
plus `olist_customers_dataset.csv`, `olist_sellers_dataset.csv`,
`olist_products_dataset.csv`, and `product_category_name_translation.csv`
in `data/raw/`. Render it from the repository root:

```bash
quarto render reports/final-report.qmd --to pdf --output-dir outputs/final-report --output PBA_Group6_Final_Report.pdf
```

The render rebuilds the exploratory and subgroup figures, compares the
regression specifications, runs the main permutation test, and writes
`outputs/final-report/PBA_Group6_Final_Report.pdf`.

The final-report scripts follow the analysis order:

| Script | Role |
|---|---|
| `04_eda_state.R` | Check state joins and compare late rates |
| `05_eda_delivery_window.R` | Compare late rates by planned window |
| `06_eda_distributions.R` | Summarize the delay distributions and purchase-month patterns |
| `07_eda_product_freight.R` | Check product joins and explore weight, category, and freight |
| `08_regression_models.R` | Compare full-sample and complete-case regressions and run the state interaction |
| `09_regression_main_test.R` | Run the main permutation test and reuse the Milestone 4 bootstrap |
| `10_regression_sensitivity.R` | Compare simple regression slopes before and after trimming the seller-delay tails |
| `11_eda_binned_means.R` | Plot mean delays by handoff band and build the illustrative timeline |
| `12_sensitivity_delivery_definition.R` | Check timestamp versus calendar-date late classification by subgroup |
| `13_regression_diagnostics.R` | Summarize main-model residuals across fitted-value deciles |
| `14_transit_duration.R` | Audit event timestamps and compare recorded handoff-to-delivery time |

Run scripts from the repository root. Scripts 06, 07, and 08 source their
earlier prerequisites when run directly.

## Project structure

```text
data/raw/        Local Olist CSVs and download instructions
data/processed/  Shared analysis CSV and codebook
scripts/         Data preparation, EDA, and regression
reports/         Editable Quarto reports
outputs/         Regenerated summaries, figures, and PDFs (ignored by Git)
submissions/     Preserved submission PDFs
```

The analysis uses descriptive plots, grouped summaries, simple linear
regression, and an order-level bootstrap interval. The
[codebook](data/processed/codebook.md) defines the sample and the Version B
calendar-date outcome.
