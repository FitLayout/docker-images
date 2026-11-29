#!/bin/sh

#
# This script builds the fitlayout/fitlayout-local docker image.
#

if [ ! -f ../PageView/src/rdf4j-vue-components/package.json ]; then
    echo "PageView/src/rdf4j-vue-components is missing, run: git submodule update --init --recursive" >&2
    exit 1
fi

mkdir app
cp ../PageView/*.json ../PageView/*.ts ../PageView/index.html app
cp -r ../PageView/src app
cp -r ../PageView/public app

# Create docker image
docker build -t fitlayout/fitlayout-local .
RESULT=$?

rm -rf app

exit $RESULT
