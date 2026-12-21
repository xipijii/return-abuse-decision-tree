source("R/model.R")
args <- commandArgs(trailingOnly = TRUE)
path <- if (length(args)) args[1] else "examples/returns.csv"
if (!file.exists("results/tree.rds")) stop("Run Rscript run.R first.")
tree <- readRDS("results/tree.rds")
returns <- read_returns(path, labeled = FALSE)
write.csv(review_returns(tree, returns), stdout(), row.names = FALSE)
