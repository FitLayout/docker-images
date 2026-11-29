#!/bin/bash

# RUN ME AS ROOT (sudo)

# This script initializes the configuration file structure in /opt that
# is used by different containers.

# Current structure:
# /opt
#   /config
#     /fitlayout-server
#       config.properties # server additional properties (optional)
#       extensions/ # browser extensions to be installed
#     /fitlayout-auth-server
#       microprofile-config.properties # auth server properties
#     /keycloak
#       keycloak.env # Keycloak and its database settings (passwords generated)
#   /shared
#     /fitlayout-auth-server  # for shared keys

if [ ! `whoami` = "root" ]; then
    echo "Run me with sudo!"
    exit 1
fi

WD=`dirname "$0"`
CONF="$WD/config-samples"

mkdir /opt/config
chmod a+rx /opt/config

mkdir /opt/config/fitlayout-server
chmod a+rx /opt/config/fitlayout-server
cp "$CONF/server-config.properties" /opt/config/fitlayout-server/config.properties
chmod a+r /opt/config/fitlayout-server/config.properties

mkdir /opt/config/fitlayout-server/browser-extensions
chmod a+rx /opt/config/fitlayout-server/browser-extensions

mkdir /opt/config/fitlayout-auth-server
chmod a+rx /opt/config/fitlayout-server
cp "$CONF/auth-server-config.properties" /opt/config/fitlayout-auth-server/microprofile-config.properties
chmod a+r /opt/config/fitlayout-auth-server/microprofile-config.properties

mkdir /opt/config/keycloak
chmod 700 /opt/config/keycloak
DBPASS=`openssl rand -hex 24`
ADMINPASS=`openssl rand -hex 12`
sed -e "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$DBPASS/" \
    -e "s/^KC_DB_PASSWORD=.*/KC_DB_PASSWORD=$DBPASS/" \
    -e "s/^KC_BOOTSTRAP_ADMIN_PASSWORD=.*/KC_BOOTSTRAP_ADMIN_PASSWORD=$ADMINPASS/" \
    "$CONF/keycloak.env" > /opt/config/keycloak/keycloak.env
chmod 600 /opt/config/keycloak/keycloak.env
echo "Keycloak temporary admin password: $ADMINPASS (also stored in /opt/config/keycloak/keycloak.env)"

mkdir /opt/shared
chmod a+rx /opt/shared
mkdir /opt/shared/fitlayout-auth-server
chmod a+rx /opt/shared/fitlayout-auth-server

echo "Done."
echo "Please review the configuration files in /opt/config before running the containers."
