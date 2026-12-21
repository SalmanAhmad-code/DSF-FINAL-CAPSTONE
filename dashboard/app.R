library(shiny)
library(ggplot2)
library(readxl)

root <- normalizePath("..", winslash = "/", mustWork = FALSE)
# runApp("dashboard") uses the repository root as the working directory.
data_dir <- file.path(root, "data")
results_dir <- file.path(root, "results")

synthetic <- read.csv(file.path(data_dir, "tap_flow_synthetic.csv"),
                      stringsAsFactors = FALSE)
real <- as.data.frame(read_excel(file.path(data_dir, "tap_flow-real.xlsx")))
real <- real[!is.na(real$fill_seconds) & !is.na(real$volume_L), ]
real$tap_code <- gsub("-", "_", real$tap_code)

for (nm in c("tap_code", "slot", "valve_band")) {
  levels_available <- sort(unique(synthetic[[nm]]))
  synthetic[[nm]] <- factor(synthetic[[nm]], levels = levels_available)
}
fit <- lm(fill_seconds ~ tap_code + slot + volume_L + valve_band,
          data = synthetic)
metrics <- read.csv(file.path(results_dir, "model_results.csv"),
                    stringsAsFactors = FALSE)

ui <- fluidPage(
  titlePanel("Tap Flow Time Study"),
  p("DSC293 | Synthetic training data with evaluation on 12 real pilot readings"),
  sidebarLayout(
    sidebarPanel(
      h4("Explore the data"),
      selectInput("tap_filter", "Tap", choices = c("All", levels(synthetic$tap_code)),
                  selected = "All"),
      selectInput("slot_filter", "Time slot", choices = c("All", levels(synthetic$slot)),
                  selected = "All"),
      hr(),
      h4("Predict fill time"),
      selectInput("pred_tap", "Tap", choices = levels(synthetic$tap_code)),
      selectInput("pred_slot", "Time slot", choices = levels(synthetic$slot)),
      numericInput("pred_volume", "Container volume (L)", value = 1, min = 0.01, step = 0.1),
      selectInput("pred_valve", "Valve opening", choices = levels(synthetic$valve_band),
                  selected = "Full"),
      actionButton("predict_btn", "Predict fill time", class = "btn-primary")
    ),
    mainPanel(
      h3("Project overview"),
      fluidRow(
        column(4, wellPanel(h4("Synthetic training records"), h2(nrow(synthetic)))),
        column(4, wellPanel(h4("Real pilot readings"), h2(nrow(real)))),
        column(4, wellPanel(h4("Selected model"), h2("Linear Regression")))
      ),
      h3("Interactive exploratory charts"),
      fluidRow(column(6, plotOutput("tap_plot", height = "300px")),
               column(6, plotOutput("slot_plot", height = "300px"))),
      plotOutput("volume_plot", height = "330px"),
      h3("Model comparison on real pilot readings"),
      tableOutput("model_table"),
      h3("Linear Regression prediction"),
      wellPanel(
        h4("Predicted fill time"),
        h2(textOutput("prediction", inline = TRUE)),
        textOutput("prediction_detail")
      )
    )
  )
)

server <- function(input, output, session) {
  filtered <- reactive({
    d <- synthetic
    if (input$tap_filter != "All") d <- d[d$tap_code == input$tap_filter, ]
    if (input$slot_filter != "All") d <- d[d$slot == input$slot_filter, ]
    d
  })

  output$tap_plot <- renderPlot({
    d <- filtered()
    validate(need(nrow(d) > 0, "No records match these filters."))
    ggplot(d, aes(x = tap_code, y = fill_seconds, fill = tap_code)) +
      geom_boxplot(show.legend = FALSE) +
      labs(title = "Fill time by tap", x = "Tap", y = "Fill time (seconds)") +
      theme_minimal()
  })

  output$slot_plot <- renderPlot({
    d <- filtered()
    validate(need(nrow(d) > 0, "No records match these filters."))
    ggplot(d, aes(x = slot, y = fill_seconds, fill = slot)) +
      geom_boxplot(show.legend = FALSE) +
      labs(title = "Fill time by time slot", x = "Slot", y = "Fill time (seconds)") +
      theme_minimal() +
      theme(axis.text.x = element_text(angle = 25, hjust = 1))
  })

  output$volume_plot <- renderPlot({
    d <- filtered()
    validate(need(nrow(d) > 0, "No records match these filters."))
    ggplot(d, aes(x = volume_L, y = fill_seconds, color = valve_band)) +
      geom_point(alpha = 0.8, size = 2) +
      geom_smooth(method = "lm", se = FALSE, formula = y ~ x) +
      labs(title = "Volume vs fill time", x = "Volume (L)",
           y = "Fill time (seconds)", color = "Valve opening") +
      theme_minimal()
  })

  output$model_table <- renderTable({
    metrics[, c("Model", "MAE", "RMSE")]
  }, digits = 2, striped = TRUE, bordered = TRUE, spacing = "s")

  prediction_value <- eventReactive(input$predict_btn, {
    new_data <- data.frame(
      tap_code = factor(input$pred_tap, levels = levels(synthetic$tap_code)),
      slot = factor(input$pred_slot, levels = levels(synthetic$slot)),
      volume_L = input$pred_volume,
      valve_band = factor(input$pred_valve, levels = levels(synthetic$valve_band))
    )
    as.numeric(predict(fit, newdata = new_data))
  })

  output$prediction <- renderText({
    req(prediction_value())
    paste0(round(prediction_value(), 2), " seconds")
  })
  output$prediction_detail <- renderText({
    req(prediction_value())
    paste("Model: Linear Regression | Prediction is based on the synthetic training data.")
  })
}

shinyApp(ui, server)
