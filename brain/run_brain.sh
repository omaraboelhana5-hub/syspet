#!/bin/bash
# Runs the brain forever: a new prediction every INTERVAL seconds.
INTERVAL="${INTERVAL:-30}"

echo "brain: predicting every $INTERVAL seconds (Ctrl+C to stop)"
while true; do
    date +"--- %H:%M:%S ---"
    ./brain/predict.sh "$@"
    sleep "$INTERVAL"
done
