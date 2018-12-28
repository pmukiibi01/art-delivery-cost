FROM rocker/r-ver:4.3.2

# Install system dependencies
RUN apt-get update && apt-get install -y \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    libmariadb-dev \
    libpq-dev \
    libsqlite3-dev \
    libhdf5-dev \
    libnetcdf-dev \
    libgeos-dev \
    libproj-dev \
    libgdal-dev \
    libudunits2-dev \
    libv8-dev \
    libjq-dev \
    libprotobuf-dev \
    protobuf-compiler \
    libcairo2-dev \
    libxt-dev \
    libharfbuzz-dev \
    libfribidi-dev \
    libfreetype6-dev \
    libpng-dev \
    libtiff5-dev \
    libjpeg-dev \
    && rm -rf /var/lib/apt/lists/*

# Install R packages
RUN R -e "install.packages(c('heemod', 'dampack', 'shiny', 'DT', 'plotly', 'ggplot2', 'dplyr', 'tidyr', 'readr', 'jsonlite', 'httr', 'plumber'), repos='https://cran.r-project.org/')"

# Set working directory
WORKDIR /app

# Copy application files
COPY . /app/

# Expose port for Shiny app
EXPOSE 3838

# Expose port for Plumber API
EXPOSE 8000

# Default command to run Shiny app
CMD ["R", "-e", "shiny::runApp(host='0.0.0.0', port=3838)"]