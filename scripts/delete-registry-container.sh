#!/bin/bash

REPO="${REPO:-appss-back-admin}"
KEEP=5
DAYS=30

echo "Mapping tags for repository: $REPO"

# busca todas as tags com data em uma única chamada (ordenadas por data, mais recentes primeiro)
all_tags=$(doctl registry repository list-tags "$REPO" --format Tag,UpdatedAt --no-header 2>/dev/null | grep -v '^Tag' | sort -k2 -r)

total=$(echo "$all_tags" | wc -l)
echo "Total tags found: $total"
echo "Will keep at least $KEEP most recent tags"
echo "Will delete tags older than $DAYS days (beyond the $KEEP most recent)"
echo ""

# pula as primeiras KEEP tags (mantém sempre)
tags_to_check=$(echo "$all_tags" | tail -n +$((KEEP + 1)))

if [ -z "$tags_to_check" ]; then
  echo "✅ No tags to delete (total <= $KEEP)"
  exit 0
fi

cutoff_date=$(date -d "-$DAYS days" +%s)
deleted=0

echo "$tags_to_check" | while IFS= read -r line; do
  tag=$(echo "$line" | awk '{print $1}')
  updated=$(echo "$line" | awk '{$1=""; print $0}' | xargs)
  
  tag_date=$(date -d "$updated" +%s 2>/dev/null || echo "9999999999")

  if [ "$tag_date" -lt "$cutoff_date" ]; then
    echo "Deleting tag: $tag (updated at: $updated)"
    doctl registry repository delete-tag "$REPO" "$tag" --force
    deleted=$((deleted + 1))
  fi
done

echo ""
echo "✅ Cleanup completed"
