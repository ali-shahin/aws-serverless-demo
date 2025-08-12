#!/bin/bash
set -e  # Exit immediately if a command exits with a non-zero status

LAYERS=(
  "40-integrations"
  "30-compute"
  "20-data"
  "10-security"
  "00-network"
  # add more layers here as needed
)

for layer in "${LAYERS[@]}"; do
  echo "======================================"
  echo "Processing layer: $layer"
  echo "======================================"

  cd "$layer" || { echo "Failed to enter directory $layer"; exit 1; }

  echo "Running terraform destroy..."
  terraform destroy -auto-approve

  echo "Layer $layer destroyed successfully."
  cd - > /dev/null
done

echo "All layers destroyed successfully."
