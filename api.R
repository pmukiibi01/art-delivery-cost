# Plumber API for ART Delivery Cost-Effectiveness Analysis

library(plumber)
library(jsonlite)
library(httr)

# Source model functions
source("model_functions.R")

# Health check endpoint
#* @get /health
function() {
  list(
    status = "healthy",
    timestamp = Sys.time(),
    version = "1.0.0"
  )
}

# Run cost-effectiveness model
#* @post /model/run
#* @param ddp_cost:float DDP cost per patient per month
#* @param facility_cost:float Facility-based cost per patient per month
#* @param baseline_utility:float Baseline health utility
#* @param art_utility:float ART health utility
#* @param mortality_rate:float Annual mortality rate
#* @param discount_rate:float Discount rate
#* @param willingness_to_pay:float Willingness to pay per QALY
#* @param time_horizon:int Time horizon in years
#* @param n_sim:int Number of simulations
function(req, res) {
  
  # Parse request body
  body <- fromJSON(req$postBody)
  
  # Set default parameters
  params <- list(
    ddp_cost = body$ddp_cost %||% 25,
    facility_cost = body$facility_cost %||% 35,
    baseline_utility = body$baseline_utility %||% 0.8,
    art_utility = body$art_utility %||% 0.9,
    mortality_rate = (body$mortality_rate %||% 5) / 100,
    discount_rate = (body$discount_rate %||% 3) / 100,
    willingness_to_pay = body$willingness_to_pay %||% 500,
    time_horizon = body$time_horizon %||% 10,
    n_sim = body$n_sim %||% 1000
  )
  
  tryCatch({
    # Run the model
    result <- run_cost_effectiveness_model(params)
    
    # Return results
    list(
      success = TRUE,
      icer = result$icer,
      nmb = result$nmb,
      incremental_cost = result$incremental_cost,
      incremental_effect = result$incremental_effect,
      summary_table = result$summary_table,
      parameters = params
    )
  }, error = function(e) {
    res$status <- 400
    list(
      success = FALSE,
      error = e$message
    )
  })
}

# Run sensitivity analysis
#* @post /model/sensitivity
#* @param params:list Model parameters
function(req, res) {
  
  # Parse request body
  body <- fromJSON(req$postBody)
  params <- body$params
  
  tryCatch({
    # Run sensitivity analysis
    result <- run_sensitivity_analysis(params)
    
    # Return results
    list(
      success = TRUE,
      one_way = result$one_way,
      psa = result$psa
    )
  }, error = function(e) {
    res$status <- 400
    list(
      success = FALSE,
      error = e$message
    )
  })
}

# Get model parameters
#* @get /model/parameters
function() {
  list(
    default_parameters = list(
      ddp_cost = 25,
      facility_cost = 35,
      baseline_utility = 0.8,
      art_utility = 0.9,
      mortality_rate = 5,
      discount_rate = 3,
      willingness_to_pay = 500,
      time_horizon = 10,
      n_sim = 1000
    ),
    parameter_ranges = list(
      ddp_cost = c(10, 50),
      facility_cost = c(20, 60),
      baseline_utility = c(0.5, 1.0),
      art_utility = c(0.7, 1.0),
      mortality_rate = c(1, 20),
      discount_rate = c(0, 10),
      willingness_to_pay = c(100, 2000),
      time_horizon = c(1, 20),
      n_sim = c(100, 10000)
    )
  )
}

# Download sample data
#* @get /data/sample
function() {
  sample_data <- create_sample_data()
  
  # Convert to CSV
  csv_data <- capture.output(write.csv(sample_data, row.names = FALSE))
  
  list(
    data = paste(csv_data, collapse = "\n"),
    filename = "sample_art_data.csv",
    n_rows = nrow(sample_data),
    n_cols = ncol(sample_data)
  )
}

# Upload and validate data
#* @post /data/validate
#* @param data:file CSV data file
function(req, res) {
  
  tryCatch({
    # Read uploaded data
    data <- read.csv(req$postBody, stringsAsFactors = FALSE)
    
    # Validate required columns
    required_columns <- c("patient_id", "age", "gender", "baseline_cd4")
    missing_columns <- setdiff(required_columns, names(data))
    
    if (length(missing_columns) > 0) {
      res$status <- 400
      return(list(
        success = FALSE,
        error = paste("Missing required columns:", paste(missing_columns, collapse = ", "))
      ))
    }
    
    # Validate data types and ranges
    validation_results <- list()
    
    if ("age" %in% names(data)) {
      validation_results$age_valid <- all(data$age >= 0 & data$age <= 120)
    }
    
    if ("baseline_cd4" %in% names(data)) {
      validation_results$cd4_valid <- all(data$baseline_cd4 >= 0 & data$baseline_cd4 <= 2000)
    }
    
    if ("gender" %in% names(data)) {
      validation_results$gender_valid <- all(data$gender %in% c("Male", "Female", "M", "F"))
    }
    
    # Return validation results
    list(
      success = TRUE,
      n_rows = nrow(data),
      n_cols = ncol(data),
      validation_results = validation_results,
      data_preview = head(data, 5)
    )
    
  }, error = function(e) {
    res$status <- 400
    list(
      success = FALSE,
      error = e$message
    )
  })
}

# Get model documentation
#* @get /docs
function() {
  list(
    title = "ART Delivery Cost-Effectiveness Analysis API",
    version = "1.0.0",
    description = "API for analyzing cost-effectiveness of alternative ART delivery methods",
    endpoints = list(
      health = "GET /health - Health check",
      model_run = "POST /model/run - Run cost-effectiveness model",
      model_sensitivity = "POST /model/sensitivity - Run sensitivity analysis",
      model_parameters = "GET /model/parameters - Get model parameters",
      data_sample = "GET /data/sample - Download sample data",
      data_validate = "POST /data/validate - Validate uploaded data",
      docs = "GET /docs - API documentation"
    ),
    examples = list(
      model_run = list(
        method = "POST",
        url = "/model/run",
        body = list(
          ddp_cost = 25,
          facility_cost = 35,
          baseline_utility = 0.8,
          art_utility = 0.9,
          mortality_rate = 5,
          discount_rate = 3,
          willingness_to_pay = 500,
          time_horizon = 10,
          n_sim = 1000
        )
      )
    )
  )
}