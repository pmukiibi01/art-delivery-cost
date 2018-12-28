# ART Delivery Cost-Effectiveness Analysis

A web-based application for analyzing the cost-effectiveness of alternative ART (Antiretroviral Therapy) delivery methods, specifically comparing community pharmacy DDP (Directly Observed Therapy) versus facility-based care.

## Overview

This project implements a state-transition model to compare the cost-effectiveness of two ART delivery strategies:
- **DDP (Directly Observed Therapy)**: Community pharmacy-based delivery
- **Facility-based care**: Traditional healthcare facility delivery

The analysis calculates the Incremental Cost-Effectiveness Ratio (ICER) and performs probabilistic sensitivity analysis to inform policy decisions.

## Features

- **Interactive Web Interface**: Shiny-based web application for parameter input and results visualization
- **REST API**: Plumber-based API for programmatic access
- **State-Transition Model**: Markov model using the `heemod` package
- **Sensitivity Analysis**: One-way and probabilistic sensitivity analysis
- **Cost-Effectiveness Analysis**: ICER calculation and cost-effectiveness plane visualization
- **Docker Support**: Containerized deployment with Docker and Docker Compose

## Quick Start

### Prerequisites

- Docker and Docker Compose
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd art-delivery-cost
```

2. Build and run with Docker Compose:
```bash
docker-compose up --build
```

3. Access the application:
- **Shiny App**: http://localhost:3838
- **API**: http://localhost:8000

### Manual Installation (R Environment)

If you prefer to run without Docker:

1. Install R (version 4.3.2 or higher)
2. Install required packages:
```r
install.packages(c("heemod", "dampack", "shiny", "DT", "plotly", "ggplot2", "dplyr", "tidyr", "readr", "jsonlite", "httr", "plumber"))
```

3. Run the Shiny app:
```r
shiny::runApp("app.R")
```

## Usage

### Web Interface

1. Open http://localhost:3838 in your browser
2. Adjust model parameters in the sidebar
3. Click "Run Analysis" to generate results
4. View results in the "Results" tab
5. Explore sensitivity analysis in the "Sensitivity Analysis" tab

### API Usage

The API provides programmatic access to the model:

#### Health Check
```bash
curl http://localhost:8000/health
```

#### Run Model
```bash
curl -X POST http://localhost:8000/model/run \
  -H "Content-Type: application/json" \
  -d '{
    "ddp_cost": 25,
    "facility_cost": 35,
    "baseline_utility": 0.8,
    "art_utility": 0.9,
    "mortality_rate": 5,
    "discount_rate": 3,
    "willingness_to_pay": 500,
    "time_horizon": 10,
    "n_sim": 1000
  }'
```

#### Download Sample Data
```bash
curl http://localhost:8000/data/sample
```

### Data Input

The application accepts CSV data files with the following structure:

| Column | Description | Type | Required |
|--------|-------------|------|----------|
| patient_id | Unique patient identifier | Integer | Yes |
| age | Patient age in years | Numeric | Yes |
| gender | Patient gender (Male/Female) | String | Yes |
| baseline_cd4 | Baseline CD4 count | Numeric | Yes |
| cost_ddp | DDP cost per patient | Numeric | No |
| cost_facility | Facility cost per patient | Numeric | No |
| utility_baseline | Baseline health utility | Numeric | No |
| utility_art | ART health utility | Numeric | No |
| mortality_risk | Mortality risk factor | Numeric | No |

## Model Parameters

### Clinical Parameters
- **Baseline Utility**: Health utility without ART (0-1)
- **ART Utility**: Health utility with ART (0-1)
- **Mortality Rate**: Annual mortality rate (%)

### Economic Parameters
- **DDP Cost**: Cost per patient per month for DDP delivery ($)
- **Facility Cost**: Cost per patient per month for facility-based care ($)
- **Discount Rate**: Annual discount rate for future costs and effects (%)
- **Willingness to Pay**: Maximum cost per QALY ($)

### Analysis Parameters
- **Time Horizon**: Analysis time period (years)
- **Number of Simulations**: Monte Carlo simulations for PSA

## Results Interpretation

### Cost-Effectiveness Metrics

1. **Incremental Cost-Effectiveness Ratio (ICER)**: Cost per QALY gained
   - ICER < $500/QALY: Highly cost-effective
   - ICER < $1,000/QALY: Cost-effective
   - ICER > $1,000/QALY: Not cost-effective

2. **Net Monetary Benefit (NMB)**: Monetary value of health gains minus costs
   - Positive NMB: Intervention is cost-effective
   - Negative NMB: Intervention is not cost-effective

3. **Cost-Effectiveness Plane**: Visual representation of costs vs. effects

### Sensitivity Analysis

- **Tornado Diagram**: Shows parameter sensitivity
- **Probabilistic Sensitivity Analysis**: Monte Carlo simulation results
- **Scenario Analysis**: Different parameter combinations

## File Structure

```
art-delivery-cost/
├── app.R                    # Shiny application
├── api.R                    # Plumber API
├── model_functions.R        # Core model functions
├── Dockerfile              # Docker configuration
├── docker-compose.yml      # Docker Compose configuration
├── README.md               # This file
├── .gitignore              # Git ignore file
├── .github/
│   └── workflows/
│       └── ci.yml          # GitHub Actions CI/CD
├── tests/                  # Test files
│   ├── test_model_functions.R
│   ├── test_api.R
│   └── test_integration.R
├── data/                   # Data directory
└── output/                 # Output directory
```

## Testing

Run tests using Docker:

```bash
# Run all tests
docker-compose run --rm art-delivery-cost R -e "library(testthat); testthat::test_dir('tests/')"

# Run specific test
docker-compose run --rm art-delivery-cost R -e "library(testthat); testthat::test_file('tests/test_model_functions.R')"
```

## Development

### Adding New Features

1. Create feature branch
2. Implement changes
3. Add tests
4. Run CI pipeline
5. Submit pull request

### Code Quality

- Follow R style guidelines
- Add unit tests for new functions
- Update documentation
- Ensure Docker build succeeds

## Troubleshooting

### Common Issues

1. **Docker build fails**: Check R package installation in Dockerfile
2. **API not responding**: Verify port 8000 is available
3. **Shiny app not loading**: Check port 3838 is available
4. **Model errors**: Verify parameter ranges and data types

### Logs

View application logs:
```bash
docker-compose logs -f
```

### Reset Environment

```bash
docker-compose down -v
docker-compose up --build
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes
4. Add tests
5. Submit pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Citation

If you use this tool in your research, please cite:

```
ART Delivery Cost-Effectiveness Analysis Tool
Version 1.0.0
https://github.com/your-org/art-delivery-cost
```

## Support

For issues and questions:
- Create an issue in the GitHub repository
- Check the troubleshooting section
- Review the API documentation at http://localhost:8000/docs