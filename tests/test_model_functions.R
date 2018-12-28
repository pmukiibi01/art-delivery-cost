# Test file for model functions
library(testthat)

# Source the model functions
source("../model_functions.R")

# Test parameters
test_params <- list(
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

# Test 1: Model runs without errors
test_that("Model runs without errors", {
  expect_no_error({
    result <- run_cost_effectiveness_model(test_params)
  })
})

# Test 2: Model returns expected structure
test_that("Model returns expected structure", {
  result <- run_cost_effectiveness_model(test_params)
  
  expect_true(is.list(result))
  expect_true("icer" %in% names(result))
  expect_true("nmb" %in% names(result))
  expect_true("summary_table" %in% names(result))
  expect_true("parameter_table" %in% names(result))
})

# Test 3: ICER is calculated correctly
test_that("ICER is calculated correctly", {
  result <- run_cost_effectiveness_model(test_params)
  
  expect_true(is.numeric(result$icer))
  expect_true(!is.na(result$icer))
  expect_true(result$icer > 0)
})

# Test 4: Summary table has correct structure
test_that("Summary table has correct structure", {
  result <- run_cost_effectiveness_model(test_params)
  
  expect_true(is.data.frame(result$summary_table))
  expect_true("Strategy" %in% names(result$summary_table))
  expect_true("Cost" %in% names(result$summary_table))
  expect_true("Effect" %in% names(result$summary_table))
  expect_equal(nrow(result$summary_table), 2)
})

# Test 5: Parameter table has correct structure
test_that("Parameter table has correct structure", {
  result <- run_cost_effectiveness_model(test_params)
  
  expect_true(is.data.frame(result$parameter_table))
  expect_true("Parameter" %in% names(result$parameter_table))
  expect_true("Value" %in% names(result$parameter_table))
})

# Test 6: Sensitivity analysis runs without errors
test_that("Sensitivity analysis runs without errors", {
  expect_no_error({
    result <- run_sensitivity_analysis(test_params)
  })
})

# Test 7: Sensitivity analysis returns expected structure
test_that("Sensitivity analysis returns expected structure", {
  result <- run_sensitivity_analysis(test_params)
  
  expect_true(is.list(result))
  expect_true("one_way" %in% names(result))
  expect_true("psa" %in% names(result))
})

# Test 8: Sample data creation
test_that("Sample data creation works", {
  sample_data <- create_sample_data()
  
  expect_true(is.data.frame(sample_data))
  expect_true(nrow(sample_data) > 0)
  expect_true("patient_id" %in% names(sample_data))
})

# Test 9: Model handles edge cases
test_that("Model handles edge cases", {
  # Test with very low costs
  low_cost_params <- test_params
  low_cost_params$ddp_cost <- 1
  low_cost_params$facility_cost <- 2
  
  expect_no_error({
    result <- run_cost_effectiveness_model(low_cost_params)
  })
  
  # Test with very high costs
  high_cost_params <- test_params
  high_cost_params$ddp_cost <- 100
  high_cost_params$facility_cost <- 200
  
  expect_no_error({
    result <- run_cost_effectiveness_model(high_cost_params)
  })
})

# Test 10: Model performance
test_that("Model runs within reasonable time", {
  start_time <- Sys.time()
  result <- run_cost_effectiveness_model(test_params)
  end_time <- Sys.time()
  
  runtime <- as.numeric(difftime(end_time, start_time, units = "secs"))
  expect_true(runtime < 30)  # Should complete within 30 seconds
})