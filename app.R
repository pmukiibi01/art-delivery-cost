# ART Delivery Cost-Effectiveness Analysis
# Shiny Application for State-Transition Model

library(shiny)
library(heemod)
library(dampack)
library(ggplot2)
library(dplyr)
library(DT)
library(plotly)

# Source the model functions
source("model_functions.R")

# Define UI
ui <- fluidPage(
  titlePanel("ART Delivery Cost-Effectiveness Analysis"),
  
  sidebarLayout(
    sidebarPanel(
      h3("Model Parameters"),
      
      # Intervention parameters
      h4("Intervention Settings"),
      numericInput("ddp_cost", "DDP Cost per Patient per Month ($)", 
                   value = 25, min = 0, max = 100),
      numericInput("facility_cost", "Facility-based Cost per Patient per Month ($)", 
                   value = 35, min = 0, max = 100),
      
      # Clinical parameters
      h4("Clinical Parameters"),
      numericInput("baseline_utility", "Baseline Health Utility", 
                   value = 0.8, min = 0, max = 1, step = 0.01),
      numericInput("art_utility", "ART Health Utility", 
                   value = 0.9, min = 0, max = 1, step = 0.01),
      numericInput("mortality_rate", "Annual Mortality Rate (%)", 
                   value = 5, min = 0, max = 20, step = 0.1),
      
      # Economic parameters
      h4("Economic Parameters"),
      numericInput("discount_rate", "Discount Rate (%)", 
                   value = 3, min = 0, max = 10, step = 0.1),
      numericInput("willingness_to_pay", "Willingness to Pay per QALY ($)", 
                   value = 500, min = 100, max = 2000),
      
      # Analysis settings
      h4("Analysis Settings"),
      numericInput("time_horizon", "Time Horizon (years)", 
                   value = 10, min = 1, max = 20),
      numericInput("n_sim", "Number of Simulations", 
                   value = 1000, min = 100, max = 10000),
      
      actionButton("run_analysis", "Run Analysis", class = "btn-primary"),
      
      br(), br(),
      
      # Data upload
      h4("Upload Data"),
      fileInput("data_file", "Upload CSV Data File", 
                accept = c("text/csv", ".csv")),
      
      downloadButton("download_sample", "Download Sample Data")
    ),
    
    mainPanel(
      tabsetPanel(
        tabPanel("Results",
          h3("Cost-Effectiveness Results"),
          DT::dataTableOutput("results_table"),
          
          h3("Cost-Effectiveness Plane"),
          plotlyOutput("ce_plane"),
          
          h3("ICER Summary"),
          verbatimTextOutput("icer_summary")
        ),
        
        tabPanel("Sensitivity Analysis",
          h3("Tornado Diagram"),
          plotlyOutput("tornado_plot"),
          
          h3("Probabilistic Sensitivity Analysis"),
          plotlyOutput("psa_plot")
        ),
        
        tabPanel("Model Details",
          h3("State Transition Model"),
          plotOutput("model_diagram"),
          
          h3("Parameter Distributions"),
          DT::dataTableOutput("param_table")
        )
      )
    )
  )
)

# Define server logic
server <- function(input, output, session) {
  
  # Reactive values for storing results
  results <- reactiveValues(
    model_results = NULL,
    sensitivity_results = NULL
  )
  
  # Run analysis when button is clicked
  observeEvent(input$run_analysis, {
    withProgress(message = "Running analysis...", value = 0, {
      
      # Create parameter list
      params <- list(
        ddp_cost = input$ddp_cost,
        facility_cost = input$facility_cost,
        baseline_utility = input$baseline_utility,
        art_utility = input$art_utility,
        mortality_rate = input$mortality_rate / 100,
        discount_rate = input$discount_rate / 100,
        willingness_to_pay = input$willingness_to_pay,
        time_horizon = input$time_horizon,
        n_sim = input$n_sim
      )
      
      incProgress(0.2, detail = "Building model...")
      
      # Run the cost-effectiveness model
      model_results <- run_cost_effectiveness_model(params)
      
      incProgress(0.6, detail = "Running sensitivity analysis...")
      
      # Run sensitivity analysis
      sensitivity_results <- run_sensitivity_analysis(params)
      
      incProgress(0.8, detail = "Generating plots...")
      
      # Store results
      results$model_results <- model_results
      results$sensitivity_results <- sensitivity_results
      
      incProgress(1, detail = "Complete!")
    })
  })
  
  # Results table
  output$results_table <- DT::renderDataTable({
    if (!is.null(results$model_results)) {
      results$model_results$summary_table
    }
  })
  
  # Cost-effectiveness plane
  output$ce_plane <- renderPlotly({
    if (!is.null(results$model_results)) {
      plot_cost_effectiveness_plane(results$model_results)
    }
  })
  
  # ICER summary
  output$icer_summary <- renderText({
    if (!is.null(results$model_results)) {
      paste0(
        "Incremental Cost-Effectiveness Ratio (ICER): $", 
        round(results$model_results$icer, 2), " per QALY\n",
        "Net Monetary Benefit: $", 
        round(results$model_results$nmb, 2), "\n",
        "Cost-Effective at WTP threshold: ", 
        ifelse(results$model_results$icer <= input$willingness_to_pay, "Yes", "No")
      )
    }
  })
  
  # Tornado plot
  output$tornado_plot <- renderPlotly({
    if (!is.null(results$sensitivity_results)) {
      plot_tornado_diagram(results$sensitivity_results)
    }
  })
  
  # PSA plot
  output$psa_plot <- renderPlotly({
    if (!is.null(results$sensitivity_results)) {
      plot_psa_scatter(results$sensitivity_results)
    }
  })
  
  # Model diagram
  output$model_diagram <- renderPlot({
    plot_state_transition_model()
  })
  
  # Parameter table
  output$param_table <- DT::renderDataTable({
    if (!is.null(results$model_results)) {
      results$model_results$parameter_table
    }
  })
  
  # Download sample data
  output$download_sample <- downloadHandler(
    filename = function() {
      "sample_art_data.csv"
    },
    content = function(file) {
      sample_data <- create_sample_data()
      write.csv(sample_data, file, row.names = FALSE)
    }
  )
}

# Run the application
shinyApp(ui = ui, server = server)