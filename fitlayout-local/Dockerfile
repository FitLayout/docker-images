FROM node:lts-alpine AS build-stage
WORKDIR /app
COPY app/package*.json ./
RUN npm install
COPY app/ .
RUN npm run build

FROM fitlayout/fitlayout-core
LABEL maintainer="Radek Burget, burgetr@fit.vutbr.cz" description="FitLayout local server image."

ENV PORT=8401

# Install nginx
RUN apt-get update \
&& DEBIAN_FRONTEND=noninteractive apt-get -y install nginx \
&& rm -rf /var/lib/apt/lists/*

COPY ./nginx.conf /etc/nginx/sites-available/default

# Copy the browser app
COPY --from=build-stage /app/dist /var/www/html/browser
# No identity provider in the local mode: disable the login in the browser app
RUN echo '{ "auth": null }' > /var/www/html/browser/auth-config.json

# FitLayout config used for CLI
COPY ./config-local.properties ${DEPLOYMENT_DIR}

# Entry point
COPY ./local-entrypoint.sh /
ENTRYPOINT ["/local-entrypoint.sh"]
WORKDIR ${DEPLOYMENT_DIR}
EXPOSE 80
