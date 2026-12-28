#!/usr/bin/env bash
# Uploads the debug symbols of the build to Sentry. Its server sometimes answers 5xx for a moment, so a failed
# upload is tried again, five times over some eight minutes; what is already there is not sent twice.
# The workflows run it with continue-on-error: a build that is ready is not lost because Sentry is down.
#
# env: SENTRY_AUTH_TOKEN, SENTRY_ORG, SENTRY_PROJECT, SENTRY_DIST
#      SYMBOLS_RETRY_DELAY  seconds before the second try, doubled each time (default 30)
set -uo pipefail

delay="${SYMBOLS_RETRY_DELAY:-30}"
tries=5
for ((try = 1; try <= tries; try++)); do
  dart run sentry_dart_plugin && exit 0
  if ((try < tries)); then
    echo "::notice::Uploading the debug symbols failed (try $try of $tries), again in $delay s"
    sleep "$delay"
    delay=$((delay * 2))
  fi
done
echo "::warning::The debug symbols of this build are not on Sentry: its crash reports will not be readable. Run this job again."
exit 1
