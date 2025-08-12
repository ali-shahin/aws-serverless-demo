#!/bin/bash
set -e  # Exit immediately if a command exits with a non-zero status

LAYERS=(
  "00-network"
  "10-security"
  "20-data"
  "30-compute"
  "40-integrations"
  # add more layers here as needed
)

for layer in "${LAYERS[@]}"; do
  echo "======================================"
  echo "Processing layer: $layer"
  echo "======================================"

  cd "$layer" || { echo "Failed to enter directory $layer"; exit 1; }

  echo "Running terraform init..."
  terraform init -input=false

  echo "Running terraform validate..."
  terraform validate

  echo "Running terraform apply..."
  terraform apply -auto-approve

  echo "Layer $layer applied successfully."
  cd - > /dev/null
done

echo "All layers applied successfully."
