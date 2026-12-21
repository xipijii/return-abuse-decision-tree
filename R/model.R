# Only these five fields can enter a model, even if the CSV contains labels or IDs.
features <- c("days_to_return", "return_reason", "item_returned_opened",
              "return_packaging_intact", "photo_evidence_provided")

read_returns <- function(path, labeled = TRUE) {
  if (!file.exists(path)) stop("CSV not found. See data/README.md for setup.")
  raw <- read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
  required <- c(features, if (labeled) "abuse_label")
  missing <- setdiff(required, names(raw))
  if (length(missing)) stop("Missing columns: ", paste(missing, collapse = ", "))
  if (anyDuplicated(names(raw))) stop("Duplicate column names.")
  if (!nrow(raw) || anyNA(raw[required])) stop("Empty input or missing values.")
  d <- raw[features]
  days <- d$days_to_return
  if (!is.numeric(days) || any(!is.finite(days) | days < 0 | days != floor(days))) {
    stop("days_to_return must contain nonnegative whole numbers.")
  }
  if (any(!nzchar(trimws(d$return_reason)))) stop("Empty return reason.")
  for (key in features[3:5]) {
    if (!all(d[[key]] %in% 0:1)) stop(key, " must be 0 or 1.")
  }
  if (labeled) {
    if (!all(raw$abuse_label %in% 0:3)) stop("Expected abuse_label in 0:3.")
    d$is_abuse <- as.integer(raw$abuse_label != 0)
  }
  d
}

split_returns <- function(d, seed = 507) {
  set.seed(seed)
  idx <- unlist(lapply(0:1, function(cls) {
    rows <- which(d$is_abuse == cls)
    if (length(rows) < 2) stop("Each class needs at least two rows.")
    sample(rows, floor(0.7 * length(rows)))
  }))
  train <- d[idx, ]
  test <- d[-idx, ]
  # Learn the vocabulary on training records only.
  train$return_reason <- factor(train$return_reason)
  test <- align_reasons(test, levels(train$return_reason))
  list(train = train, test = test)
}

align_reasons <- function(d, known) {
  unknown <- setdiff(unique(d$return_reason), known)
  if (length(unknown)) stop("Unseen return reason: ", paste(unknown, collapse = ", "))
  d$return_reason <- factor(d$return_reason, levels = known)
  d
}

fit_tree <- function(train) {
  train$is_abuse <- factor(train$is_abuse, levels = 0:1,
                           labels = c("Legitimate", "Abuse"))
  rpart::rpart(
    reformulate(features, response = "is_abuse", env = globalenv()),
    data = train, method = "class",
    control = rpart::rpart.control(maxdepth = 4, minsplit = 100, cp = 0.001, xval = 0)
  )
}

review_returns <- function(tree, new_data) {
  x <- align_reasons(new_data[features], attr(tree, "xlevels")$return_reason)
  flagged <- predict(tree, x, type = "class") == "Abuse"
  data.frame(row = seq_len(nrow(x)), decision = ifelse(flagged, "Review", "No flag"),
             row.names = NULL)
}

decision_paths <- function(tree) {
  frame <- tree$frame
  leaves <- frame$var == "<leaf>"
  ids <- as.integer(rownames(frame)[leaves])
  pdf(NULL)
  on.exit(dev.off())
  paths <- rpart::path.rpart(tree, nodes = ids, print.it = FALSE)
  data.frame(rule = vapply(paths, function(p) paste(p[-1], collapse = " AND "), character(1)),
             decision = ifelse(frame$yval[leaves] == 2, "Review", "No flag"),
             row.names = NULL)
}
