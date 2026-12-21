# DSC293 Tap Flow - analysis script
# Run from the repository root:
#   source("src/tap_flow_analysis.R")
# Input files are in data/; generated charts and metrics are saved in results/.

needed <- c("readxl", "rpart", "randomForest")
missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing) > 0) install.packages(missing)

library(readxl)
library(rpart)

dir.create("results", showWarnings = FALSE, recursive = TRUE)
synth <- read.csv(file.path("data", "tap_flow_synthetic.csv"), stringsAsFactors = FALSE)
real <- as.data.frame(read_excel(file.path("data", "tap_flow-real.xlsx")))
real <- real[!is.na(real$fill_seconds) & !is.na(real$volume_L), ]
real$tap_code <- gsub("-", "_", real$tap_code)

cat("Synthetic rows:", nrow(synth), " Real pilot rows:", nrow(real), "\n")
print(summary(synth$fill_seconds))
print(summary(real$fill_seconds))

png(file.path("results", "chart1_fill_time_by_tap.png"), width = 900, height = 600)
boxplot(fill_seconds ~ tap_code, data = synth,
        main = "Fill time by tap (synthetic training data)",
        xlab = "Tap", ylab = "Fill seconds")
dev.off()

png(file.path("results", "chart2_volume_vs_fill_time.png"), width = 900, height = 600)
plot(synth$volume_L, synth$fill_seconds, pch = 19,
     col = as.factor(synth$valve_band),
     main = "Volume vs fill time (synthetic training data)",
     xlab = "Volume (L)", ylab = "Fill seconds")
legend("topleft", legend = levels(as.factor(synth$valve_band)),
       col = seq_along(levels(as.factor(synth$valve_band))),
       pch = 19, title = "Valve")
dev.off()

png(file.path("results", "chart3_fill_time_by_slot.png"), width = 900, height = 600)
boxplot(fill_seconds ~ slot, data = synth,
        main = "Fill time by time slot (synthetic training data)",
        xlab = "Time slot", ylab = "Fill seconds")
dev.off()

for (col in c("tap_code", "slot", "valve_band")) {
  lv <- sort(unique(synth[[col]]))
  synth[[col]] <- factor(synth[[col]], levels = lv)
  real[[col]] <- factor(real[[col]], levels = lv)
}
model_formula <- fill_seconds ~ tap_code + slot + volume_L + valve_band
lm_model <- lm(model_formula, data = synth)
dt_model <- rpart(model_formula, data = synth)

preds <- list(
  "Baseline (mean)" = rep(mean(synth$fill_seconds), nrow(real)),
  "Linear Regression" = as.numeric(predict(lm_model, real)),
  "Decision Tree" = as.numeric(predict(dt_model, real))
)
rf_pred <- tryCatch({
  library(randomForest)
  set.seed(42)
  rf_model <- randomForest(model_formula, data = synth, ntree = 300)
  as.numeric(predict(rf_model, real))
}, error = function(e) {
  cat("Random Forest skipped:", conditionMessage(e), "\n")
  NULL
})
if (!is.null(rf_pred)) preds[["Random Forest"]] <- rf_pred

cat("\n--- Model results on real pilot readings (lower is better) ---\n")
results <- data.frame(Model = character(), MAE = numeric(), RMSE = numeric())
for (nm in names(preds)) {
  mae <- mean(abs(real$fill_seconds - preds[[nm]]))
  rmse <- sqrt(mean((real$fill_seconds - preds[[nm]])^2))
  cat(nm, "| MAE:", round(mae, 2), "| RMSE:", round(rmse, 2), "\n")
  results <- rbind(results, data.frame(Model = nm, MAE = round(mae, 2),
                                       RMSE = round(rmse, 2)))
}
write.csv(results, file.path("results", "model_results.csv"), row.names = FALSE)

demo <- data.frame(
  tap_code = factor("TAP_01", levels = levels(synth$tap_code)),
  slot = factor("Morning_Peak", levels = levels(synth$slot)),
  volume_L = 1.0,
  valve_band = factor("Full", levels = levels(synth$valve_band))
)
cat("\nDemo prediction:", round(as.numeric(predict(lm_model, demo)), 1),
    "seconds (Linear Regression)\n")
cat("Done. Outputs saved in results/.\n")
