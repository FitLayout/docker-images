#! /bin/bash

# Default config file contained in the image
DEF_CONF="${DEPLOYMENT_DIR}/config.properties"
# Optional user properties mounted from outside
OPT_CONF="/opt/config/config.properties"
# Final properties used for the server
RUN_CONF="${DEPLOYMENT_DIR}/config-run.properties"

if [ -f $OPT_CONF ]; then
    cat $DEF_CONF $OPT_CONF >$RUN_CONF
else
    cat $DEF_CONF >$RUN_CONF
fi

# Pass the properties to the JVM as system properties (-Dkey=value),
# later occurrences of the same key override the earlier ones.
JAVA_PROPS=()
while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    line="${line#"${line%%[![:space:]]*}"}"
    case "$line" in ''|'#'*|'!'*) continue ;; esac
    [[ "$line" == *=* ]] || continue
    key="${line%%=*}"
    key="${key%"${key##*[![:space:]]}"}"
    val="${line#*=}"
    val="${val#"${val%%[![:space:]]*}"}"
    JAVA_PROPS+=("-D${key}=${val}")
done < "$RUN_CONF"

# The runnable jar refuses to start when the runtime has already been extracted
# (e.g. on a container restart), so always start with a fresh extraction.
if [ -n "${WLP_JAR_EXTRACT_DIR}" ]; then
    rm -rf "${WLP_JAR_EXTRACT_DIR}/wlp"
fi

# Liberty listens on localhost only by default, listen on all interfaces instead (http.host is a variable in server.xml)
exec java "${JAVA_PROPS[@]}" -Dhttp.port=${PORT} -Dhttp.host='*' -jar ${BUNDLE}
