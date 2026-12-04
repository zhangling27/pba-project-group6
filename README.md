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
checked-in analysis CSV is sufficient for both reports:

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
