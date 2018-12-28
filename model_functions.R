# ART Delivery Cost-Effectiveness Model Functions
# State-transition model for comparing DDP vs facility-based care

library(heemod)
library(dampack)
library(ggplot2)
library(dplyr)

# Main cost-effectiveness model function
run_cost_effectiveness_model <- function(params) {
  
  # Define states
  states <- c("On_ART", "Off_ART", "Dead")
  
  # Transition probabilities
  # Probability of staying on ART (1 - mortality - dropout)
  p_stay_on_art <- 1 - params$mortality_rate - 0.1  # 10% dropout rate
  
  # Transition matrix
  transition_matrix <- matrix(
    c(
      p_stay_on_art, 0.1, params$mortality_rate,  # From On_ART
      0.2, 0.7, 0.1,                              # From Off_ART  
      0, 0, 1                                     # From Dead
    ),
    nrow = 3, ncol = 3, byrow = TRUE,
    dimnames = list(states, states)
  )
  
  # Define strategies
  ddp_strategy <- define_strategy(
    transition = transition_matrix,
    ddp_cost = define_state(
      cost = params$ddp_cost,
      utility = params$art_utility
    ),
    facility_cost = define_state(
      cost = params$facility_cost,
      utility = params$art_utility
    ),
    off_art = define_state(
      cost = 0,
      utility = params$baseline_utility
    ),
    dead = define_state(
      cost = 0,
      utility = 0
    )
  )
  
  facility_strategy <- define_strategy(
    transition = transition_matrix,
    facility_cost = define_state(
      cost = params$facility_cost,
      utility = params$art_utility
    ),
    off_art = define_state(
      cost = 0,
      utility = params$baseline_utility
    ),
    dead = define_state(
      cost = 0,
      utility = 0
    )
  )
  
  # Run model
  model <- run_model(
    ddp = ddp_strategy,
    facility = facility_strategy,
    cycles = params$time_horizon,
    cost = params$ddp_cost,
    effect = params$art_utility,
    method = "life-table"
  )
  
  # Calculate ICER
  ddp_results <- model$ddp
  facility_results <- model$facility
  
  incremental_cost <- ddp_results$cost - facility_results$cost
  incremental_effect <- ddp_results$effect - facility_results$effect
  
  icer <- ifelse(incremental_effect > 0, incremental_cost / incremental_effect, NA)
  
  # Net monetary benefit
  nmb <- incremental_effect * params$willingness_to_pay - incremental_cost
  
  # Create summary table
  summary_table <- data.frame(
    Strategy = c("DDP", "Facility-based"),
    Cost = c(ddp_results$cost, facility_results$cost),
    Effect = c(ddp_results$effect, facility_results$effect),
    ICER = c(NA, icer),
    NMB = c(nmb, 0)
  )
  
  # Parameter table
  parameter_table <- data.frame(
    Parameter = names(params),
    Value = unlist(params),
    stringsAsFactors = FALSE
  )
  
  return(list(
    model = model,
    icer = icer,
    nmb = nmb,
    summary_table = summary_table,
    parameter_table = parameter_table,
    incremental_cost = incremental_cost,
    incremental_effect = incremental_effect
  ))
}

# Sensitivity analysis function
run_sensitivity_analysis <- function(params) {
  
  # Define parameter ranges for sensitivity analysis
  param_ranges <- list(
    ddp_cost = seq(params$ddp_cost * 0.5, params$ddp_cost * 1.5, length.out = 10),
    facility_cost = seq(params$facility_cost * 0.5, params$facility_cost * 1.5, length.out = 10),
    mortality_rate = seq(params$mortality_rate * 0.5, params$mortality_rate * 1.5, length.out = 10),
    art_utility = seq(params$art_utility * 0.8, params$art_utility * 1.0, length.out = 10)
  )
  
  # One-way sensitivity analysis
  sensitivity_results <- list()
  
  for (param_name in names(param_ranges)) {
    param_values <- param_ranges[[param_name]]
    icer_values <- numeric(length(param_values))
    
    for (i in seq_along(param_values)) {
      test_params <- params
      test_params[[param_name]] <- param_values[i]
      
      tryCatch({
        result <- run_cost_effectiveness_model(test_params)
        icer_values[i] <- result$icer
      }, error = function(e) {
        icer_values[i] <<- NA
      })
    }
    
    sensitivity_results[[param_name]] <- data.frame(
      parameter = param_name,
      value = param_values,
      icer = icer_values
    )
  }
  
  # Probabilistic sensitivity analysis
  psa_results <- data.frame(
    ddp_cost = rnorm(params$n_sim, params$ddp_cost, params$ddp_cost * 0.1),
    facility_cost = rnorm(params$n_sim, params$facility_cost, params$facility_cost * 0.1),
    mortality_rate = rbeta(params$n_sim, 2, 38) * 0.1,  # Beta distribution for rates
    art_utility = rnorm(params$n_sim, params$art_utility, 0.05)
  )
  
  # Ensure parameters are within reasonable bounds
  psa_results$mortality_rate <- pmax(0.01, pmin(0.2, psa_results$mortality_rate))
  psa_results$art_utility <- pmax(0.5, pmin(1.0, psa_results$art_utility))
  
  psa_icer <- numeric(params$n_sim)
  
  for (i in 1:params$n_sim) {
    test_params <- params
    test_params$ddp_cost <- psa_results$ddp_cost[i]
    test_params$facility_cost <- psa_results$facility_cost[i]
    test_params$mortality_rate <- psa_results$mortality_rate[i]
    test_params$art_utility <- psa_results$art_utility[i]
    
    tryCatch({
      result <- run_cost_effectiveness_model(test_params)
      psa_icer[i] <- result$icer
    }, error = function(e) {
      psa_icer[i] <<- NA
    })
  }
  
  psa_results$icer <- psa_icer
  
  return(list(
    one_way = sensitivity_results,
    psa = psa_results
  ))
}

# Plotting functions
plot_cost_effectiveness_plane <- function(results) {
  p <- ggplot(results$summary_table, aes(x = Effect, y = Cost, color = Strategy)) +
    geom_point(size = 3) +
    geom_line() +
    labs(
      title = "Cost-Effectiveness Plane",
      x = "Quality-Adjusted Life Years (QALYs)",
      y = "Cost ($)",
      color = "Strategy"
    ) +
    theme_minimal()
  
  return(ggplotly(p))
}

plot_tornado_diagram <- function(sensitivity_results) {
  # Create tornado diagram data
  tornado_data <- data.frame()
  
  for (param_name in names(sensitivity_results$one_way)) {
    param_data <- sensitivity_results$one_way[[param_name]]
    param_data <- param_data[!is.na(param_data$icer), ]
    
    if (nrow(param_data) > 0) {
      min_icer <- min(param_data$icer, na.rm = TRUE)
      max_icer <- max(param_data$icer, na.rm = TRUE)
      
      tornado_data <- rbind(tornado_data, data.frame(
        parameter = param_name,
        min_icer = min_icer,
        max_icer = max_icer,
        range = max_icer - min_icer
      ))
    }
  }
  
  if (nrow(tornado_data) > 0) {
    tornado_data <- tornado_data[order(tornado_data$range, decreasing = TRUE), ]
    
    p <- ggplot(tornado_data, aes(x = parameter, y = range)) +
      geom_col() +
      coord_flip() +
      labs(
        title = "Tornado Diagram - Parameter Sensitivity",
        x = "Parameter",
        y = "ICER Range"
      ) +
      theme_minimal()
    
    return(ggplotly(p))
  }
  
  return(NULL)
}

plot_psa_scatter <- function(sensitivity_results) {
  psa_data <- sensitivity_results$psa
  psa_data <- psa_data[!is.na(psa_data$icer), ]
  
  if (nrow(psa_data) > 0) {
    p <- ggplot(psa_data, aes(x = ddp_cost, y = icer)) +
      geom_point(alpha = 0.6) +
      labs(
        title = "Probabilistic Sensitivity Analysis",
        x = "DDP Cost",
        y = "ICER"
      ) +
      theme_minimal()
    
    return(ggplotly(p))
  }
  
  return(NULL)
}

plot_state_transition_model <- function() {
  # Create a simple state transition diagram
  library(igraph)
  
  # Define the graph
  g <- graph_from_adjacency_matrix(
    matrix(c(0, 1, 1, 1, 0, 1, 0, 0, 0), nrow = 3, byrow = TRUE),
    mode = "directed"
  )
  
  # Set vertex labels
  V(g)$label <- c("On ART", "Off ART", "Dead")
  
  # Plot
  plot(g, 
       layout = layout_in_circle,
       vertex.color = "lightblue",
       vertex.size = 50,
       edge.arrow.size = 0.8,
       main = "State Transition Model")
}

# Create sample data function
create_sample_data <- function() {
  data.frame(
    patient_id = 1:100,
    age = rnorm(100, 35, 10),
    gender = sample(c("Male", "Female"), 100, replace = TRUE),
    baseline_cd4 = rnorm(100, 200, 50),
    cost_ddp = rnorm(100, 25, 5),
    cost_facility = rnorm(100, 35, 7),
    utility_baseline = rnorm(100, 0.8, 0.1),
    utility_art = rnorm(100, 0.9, 0.05),
    mortality_risk = rbeta(100, 2, 38)
  )
}