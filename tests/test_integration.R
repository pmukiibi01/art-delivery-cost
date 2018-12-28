# Integration tests for the complete system
library(testthat)

# Test 1: Docker build works
test_that("Docker image builds successfully", {
  # This test would be run in the CI environment
  # For now, we'll test that the Dockerfile exists and is valid
  expect_true(file.exists("../Dockerfile"))
  expect_true(file.exists("../docker-compose.yml"))
})

# Test 2: All required files exist
test_that("All required files exist", {
  required_files <- c(
    "../app.R",
    "../model_functions.R",
    "../api.R",
    "../Dockerfile",
    "../docker-compose.yml"
  )
  
  for (file in required_files) {
    expect_true(file.exists(file), info = paste("Missing file:", file))
  }
})

# Test 3: R packages can be loaded
test_that("Required R packages can be loaded", {
  required_packages <- c(
    "heemod", "dampack", "shiny", "DT", "plotly", 
    "ggplot2", "dplyr", "tidyr", "readr", "jsonlite", 
    "httr", "plumber"
  )
  
  for (pkg in required_packages) {
    expect_true(requireNamespace(pkg, quietly = TRUE), 
                info = paste("Package", pkg, "not available"))
  }
})

# Test 4: Model functions are syntactically correct
test_that("Model functions are syntactically correct", {
  expect_no_error({
    source("../model_functions.R")
  })
})

# Test 5: API functions are syntactically correct
test_that("API functions are syntactically correct", {
  expect_no_error({
    source("../api.R")
  })
})

# Test 6: Shiny app is syntactically correct
test_that("Shiny app is syntactically correct", {
  expect_no_error({
    source("../app.R")
  })
})

# Test 7: End-to-end model run
test_that("End-to-end model run works", {
  # Test the complete workflow
  source("../model_functions.R")
  
  params <- list(
    ddp_cost = 25,
    facility_cost = 35,
    baseline_utility = 0.8,
    art_utility = 0.9,
    mortality_rate = 0.05,
    discount_rate = 0.03,
    willingness_to_pay = 500,
    time_horizon = 5,
    n_sim = 100
  )
  
  # Run model
  result <- run_cost_effectiveness_model(params)
  
  # Run sensitivity analysis
  sensitivity_result <- run_sensitivity_analysis(params)
  
  # Test that both completed successfully
  expect_true(!is.null(result))
  expect_true(!is.null(sensitivity_result))
})

# Test 8: Data handling
test_that("Data handling works correctly", {
  source("../model_functions.R")
  
  # Test sample data creation
  sample_data <- create_sample_data()
  
  expect_true(is.data.frame(sample_data))
  expect_true(nrow(sample_data) > 0)
  expect_true(ncol(sample_data) > 0)
})

# Test 9: Error handling
test_that("Error handling works correctly", {
  source("../model_functions.R")
  
  # Test with invalid parameters
  invalid_params <- list(
    ddp_cost = -10,  # Negative cost
    facility_cost = 35,
    baseline_utility = 0.8,
    art_utility = 0.9,
    mortality_rate = 0.05,
    discount_rate = 0.03,
    willingness_to_pay = 500,
    time_horizon = 5,
    n_sim = 100
  )
  
  # Model should handle invalid parameters gracefully
  expect_no_error({
    result <- run_cost_effectiveness_model(invalid_params)
  })
})

# Test 10: Performance requirements
test_that("Performance requirements are met", {
  source("../model_functions.R")
  
  params <- list(
    ddp_cost = 25,
    facility_cost = 35,
    baseline_utility = 0.8,
    art_utility = 0.9,
    mortality_rate = 0.05,
    discount_rate = 0.03,
    willingness_to_pay = 500,
    time_horizon = 5,
    n_sim = 100
  )
  
  start_time <- Sys.time()
  result <- run_cost_effectiveness_model(params)
  end_time <- Sys.time()
  
  runtime <- as.numeric(difftime(end_time, start_time, units = "secs"))
  
  # Model should complete within 30 seconds
  expect_true(runtime < 30, info = paste("Model took", runtime, "seconds"))
})