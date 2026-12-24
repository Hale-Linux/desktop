#!/bin/bash
# run.sh SERVICE TESTS... : run the tests while the stand-in session service is there
set -uo pipefail
"$1" -scene empty >/dev/null &
service=$!
shift
"$@"
result=$?
kill $service
exit $result
