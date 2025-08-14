#!/bin/bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <bucket-name>"
  exit 1
fi

BUCKET="$1"

while true; do
  TIMESTAMP=$(date +%s)
  BATCH_FILE="/tmp/batch-${TIMESTAMP}.json"

  # Collect up to 1000 object versions and delete markers
  aws s3api list-object-versions --bucket "$BUCKET" \
    --output json \
    --query '{Objects: (Versions[] + DeleteMarkers[])[0:1000].{Key:Key, VersionId:VersionId}}' \
  > "$BATCH_FILE"

  # Stop if nothing left
  if [[ $(jq '.Objects | length' "$BATCH_FILE") -eq 0 ]]; then
    echo "Bucket '$BUCKET' is empty."
    rm -f "$BATCH_FILE"
    break
  fi

  # Delete them
  aws s3api delete-objects --bucket "$BUCKET" --delete file://"$BATCH_FILE"

  echo "Deleted $(jq '.Objects | length' "$BATCH_FILE") objects..."

  rm -f "$BATCH_FILE"
done
