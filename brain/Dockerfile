# The brain only needs bash + awk. debian-slim ships both (mawk, same as Ubuntu).
FROM debian:stable-slim

WORKDIR /app
COPY brain/ ./brain/

# Run as a normal user, not root (guard-dog rule)
RUN useradd --create-home pet && chmod +x brain/*.sh
USER pet

# Reads  /app/collector/metrics.csv   (shared with the collector)
# Writes /app/brain/out/prediction.json (shared with the web page)
CMD ["./brain/run_brain.sh", "collector/metrics.csv", "brain/out/prediction.json"]
