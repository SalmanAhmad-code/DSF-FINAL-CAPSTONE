# DSC293 Tap Flow - ready-to-run R script
# 1) Put this file in the SAME folder as tap_flow_synthetic.csv and tap_flow-real.xlsx
# 2) In RStudio: Session > Set Working Directory > To Source File Location
# 3) Select all (Ctrl+A) and Run (Ctrl+Enter)
# Charts save as PNG files in the same folder. Results print in the Console.

# --- Packages: rpart comes with R. Only readxl + randomForest may need installing.
needed <- c("readxl", "randomForest")
missing <- needed[!sapply(needed, requireNamespace, quietly = TRUE)]
if (length(missing) > 0) install.packages(missing)

library(readxl)
library(rpart)

# --- Load data
synth <- read.csv("tap_flow_synthetic.csv", stringsAsFactors = FALSE)
real  <- as.data.frame(read_excel("tap_flow-real.xlsx"))

# Remove blank rows at the end of the Excel file
real <- real[!is.na(real$fill_seconds) & !is.na(real$volume_L), ]

# Make tap names match: TAP-01 -> TAP_01
real$tap_code <- gsub("-", "_", real$tap_code)

cat("Synthetic rows:", nrow(synth), " Real rows:", nrow(real), "\n")
print(summary(synth$fill_seconds))
print(summary(real$fill_seconds))

# --- EDA charts (base R, no tidyverse needed)
png("chart1_fill_time_by_tap.png", width = 900, height = 600)
boxplot(fill_seconds ~ tap_code, data = synth,
        main = "Fill time by tap (synthetic training data)",
        xlab = "Tap", ylab = "Fill seconds")
dev.off()

png("chart2_volume_vs_fill_time.png", width = 900, height = 600)
plot(synth$volume_L, synth$fill_seconds, pch = 19,
     col = as.factor(synth$valve_band),
     main = "Volume vs fill time (synthetic training data)",
     xlab = "Volume (L)", ylab = "Fill seconds")
legend("topleft", legend = levels(as.factor(synth$valve_band)),
       col = 1:3, pch = 19, title = "Valve")
dev.off()

png("chart3_fill_time_by_slot.png", width = 900, height = 600)
boxplot(fill_seconds ~ slot, data = synth,
        main = "Fill time by time slot (synthetic training data)",
        xlab = "Time slot", ylab = "Fill seconds")
dev.off()

# --- Align factor levels so predict() does not fail on the small real set
for (col in c("tap_code", "slot", "valve_band")) {
  lv <- sort(unique(synth[[col]]))
  synth[[col]] <- factor(synth[[col]], levels = lv)
  real[[col]]  <- factor(real[[col]],  levels = lv)
}

formula <- fill_seconds ~ tap_code + slot + volume_L + valve_band

lm_model <- lm(formula, data = synth)
dt_model <- rpart(formula, data = synth)

preds <- list(
  "Baseline (mean)"   = rep(mean(synth$fill_seconds), nrow(real)),
  "Linear Regression" = as.numeric(predict(lm_model, real)),
  "Decision Tree"     = as.numeric(predict(dt_model, real))
)

# Random Forest: script still finishes even if this package fails.
# Fix (21 Dec): return the predictions from tryCatch and assign outside it.
# The old version used preds[[...]] <<- inside tryCatch, which failed with
# "object 'preds' not found" and left Random Forest out of model_results.csv.
rf_pred <- tryCatch({
  library(randomForest)
  set.seed(42)
  rf_model <- randomForest(formula, data = synth, ntree = 300)
  as.numeric(predict(rf_model, real))
}, error = function(e) {
  cat("Random Forest skipped:", conditionMessage(e), "\n")
  NULL
})
if (!is.null(rf_pred)) {
  preds[["Random Forest"]] <- rf_pred
}

# --- Compare models on the real readings
cat("\n--- Model results on real readings (lower MAE/RMSE = better) ---\n")
results <- data.frame(Model = character(), MAE = numeric(), RMSE = numeric())
for (nm in names(preds)) {
  mae  <- mean(abs(real$fill_seconds - preds[[nm]]))
  rmse <- sqrt(mean((real$fill_seconds - preds[[nm]])^2))
  cat(nm, "| MAE:", round(mae, 2), "| RMSE:", round(rmse, 2), "\n")
  results <- rbind(results, data.frame(Model = nm, MAE = round(mae, 2),
                                       RMSE = round(rmse, 2)))
}
write.csv(results, "model_results.csv", row.names = FALSE)

# --- Prediction demo for the presentation
demo <- data.frame(tap_code = factor("TAP_01", levels = levels(synth$tap_code)),
                   slot = factor("Morning_Peak", levels = levels(synth$slot)),
                   volume_L = 1.0,
                   valve_band = factor("Full", levels = levels(synth$valve_band)))
cat("\nDemo: 1 litre, TAP_01, Morning_Peak, Full valve -> predicted",
    round(as.numeric(predict(lm_model, demo)), 1), "seconds (Linear Regression)\n")
cat("Done. Charts + model_results.csv saved in this folder.\n")
