# Tests run without the Kaggle file. Pass the CSV path for the reference check.
source("R/model.R")

expect_error <- function(expr, pattern) {
  msg <- tryCatch({ force(expr); "" }, error = function(e) conditionMessage(e))
  stopifnot(grepl(pattern, msg, fixed = TRUE))
}

# Generate a small independent fixture.
set.seed(17)
n <- 1200
fixture <- data.frame(
  days_to_return = sample(1:45, n, replace = TRUE),
  return_reason = sample(c("Defective/Broken", "Too Large"), n, replace = TRUE),
  item_returned_opened = rbinom(n, 1, 0.5),
  return_packaging_intact = rbinom(n, 1, 0.7),
  photo_evidence_provided = rbinom(n, 1, 0.3)
)
event <- rbinom(n, 1, ifelse(fixture$days_to_return > 30, 0.8, 0.2))
fixture$abuse_label <- event * sample(1:3, n, replace = TRUE)
fixture$abuse_type <- ifelse(event, "Abuse", "Legitimate")
fixture$customer_id <- seq_len(n)
csv <- tempfile(fileext = ".csv")
write.csv(fixture, csv, row.names = FALSE)
d <- read_returns(csv)
stopifnot(identical(names(d), c(features, "is_abuse")), all(d$is_abuse == event))
s <- split_returns(d)
stopifnot(identical(s, split_returns(d)),
          !length(intersect(rownames(s$train), rownames(s$test))),
          nrow(s$train) + nrow(s$test) == n,
          all(table(s$train$is_abuse) == floor(0.7 * table(event))))
tree <- fit_tree(s$train)
decisions <- review_returns(tree, s$test)
stopifnot(nrow(decisions) == nrow(s$test),
          all(decisions$decision %in% c("Review", "No flag")),
          nrow(decision_paths(tree)) == sum(tree$frame$var == "<leaf>"),
          identical(decisions, review_returns(tree, s$test[features])))
expect_error(align_reasons(data.frame(return_reason = "Unknown"), "Too Large"), "Unseen")
for (key in c("abuse_label", "item_returned_opened", "days_to_return")) {
  bad <- fixture
  bad[[key]][1] <- -1
  write.csv(bad, csv, row.names = FALSE)
  expect_error(read_returns(csv), key)
}
write.csv(fixture[-1], csv, row.names = FALSE)
expect_error(read_returns(csv), "Missing columns")
unlink(csv)
cat("Unit and synthetic integration tests passed.\n")

args <- commandArgs(trailingOnly = TRUE)
if (length(args)) {
  split <- split_returns(read_returns(args[1]))
  tree <- fit_tree(split$train)
  examples <- read_returns("examples/returns.csv", labeled = FALSE)
  stopifnot(nrow(decision_paths(tree)) == 7,
            identical(review_returns(tree, examples)$decision,
                      c("No flag", "Review", "Review")))
  cat("Reference tree and example decisions passed.\n")
}
