#!/bin/sh

# Run the image
# stop the server properly (rm -f would kill it before it closes the repositories)
docker stop -t 60 fitlayout-server
docker rm fitlayout-server
# the logs are kept in /opt/fitlayout-logs (created by docker when missing)
docker run -d -p 8400:8400 \
  -e LOG_DIR=/var/log/liberty \
  -v /opt/fitlayout-logs:/var/log/liberty \
  --mount 'source=flstorage,target=/opt/storage' \
  --name fitlayout-server --restart unless-stopped fitlayout/fitlayout-server 
