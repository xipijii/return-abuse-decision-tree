# Training data

Download Sarvesh Chhetri’s [E-Commerce Return Abuse Detection Dataset](https://www.kaggle.com/datasets/sarveshchhetri/e-commerce-return-abuse-detection-dataset) from Kaggle. Extract `ecommerce_return_abuse_dataset.csv` into this folder. To use an existing copy, run `Rscript run.R /path/to/file.csv` from the project root.

The training script uses a stratified split with seed 507. Keep the original row order to reproduce the tree. It maps label 0 to legitimate returns and labels 1–3 to potential abuse.

## Scoring a return

Use the same five columns as [the examples](../examples/returns.csv). Enter whole days in `days_to_return` and a known category in `return_reason`. Use 1 for yes and 0 for no in `item_returned_opened`, `return_packaging_intact` and `photo_evidence_provided`.

The tree considered all five inputs and selected four for its splits. Photo evidence does not appear in the illustrated tree.
