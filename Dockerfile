FROM rocker/shiny:4.4.2

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    python3-venv \
    python3-dev \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

RUN python3 -m venv /opt/venv \
    && /opt/venv/bin/pip install --no-cache-dir --upgrade pip \
    && /opt/venv/bin/pip install --no-cache-dir numpy

ENV RETICULATE_PYTHON=/opt/venv/bin/python

RUN R -e 'install.packages("reticulate", repos="https://cloud.r-project.org")'

WORKDIR /app

COPY Python/ /app/Python/
COPY Results/ /app/Results/
COPY R/ /srv/shiny-server/

RUN sed -i 's|C:/Users/ASUS/Desktop/Projet_Set_Covering/Python|/app/Python|' /srv/shiny-server/app.R

EXPOSE 3838

CMD ["R", "-e", "shiny::runApp('/srv/shiny-server', host='0.0.0.0', port=as.integer(Sys.getenv('PORT', '3838')))"]
