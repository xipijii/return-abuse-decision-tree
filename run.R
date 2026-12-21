source("R/model.R")
args <- commandArgs(trailingOnly = TRUE)
path <- if (length(args)) args[1] else "data/ecommerce_return_abuse_dataset.csv"

split <- split_returns(read_returns(path))
tree <- fit_tree(split$train)
dir.create("results", showWarnings = FALSE)
saveRDS(tree, "results/tree.rds")
write.csv(decision_paths(tree), "results/rules.csv", row.names = FALSE)
message("Saved the decision tree and its rules in results/.")
