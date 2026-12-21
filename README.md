# A decision tree for e-commerce returns

Which returns should a person review? I trained a **CART decision tree** in R on a sample from 60,000 synthetic returns. Each decision follows a short sequence of questions about timing, return reason and item condition.

![Decision tree with seven paths ending in Review or No flag](docs/decision-tree.svg)

**Example.** An opened item comes back on day 12. If the packaging is intact, the tree leaves the return unflagged. If the packaging is damaged, it flags the return for manual review. A reviewer makes the refund decision.

## Run the example

Install `rpart` in R if needed, then [download the dataset](data/README.md). From the project root, run

```sh
Rscript run.R
Rscript score.R examples/returns.csv
```

The training script saves the tree and its decision rules in `results/`. Run `Rscript tests/test.R` to check the code without downloading the dataset.

Adapted from my contribution to the IS 507 team project at the University of Illinois Urbana-Champaign.
