#!/bin/bash
# Script to verify and analyze a terragrunt directory tree
# Usage: ./verify-tree.sh [directory]

TARGET_DIR="${1:-.}"

echo "=== Terragrunt Tree Verification ==="
echo "Analyzing: $TARGET_DIR"
echo ""

# Check if directory exists
if [ ! -d "$TARGET_DIR" ]; then
  echo "Error: Directory $TARGET_DIR does not exist"
  exit 1
fi

# Find all terragrunt.hcl files
echo "Searching for terragrunt.hcl files..."
TERRAGRUNT_FILES=$(find "$TARGET_DIR" -type f -name 'terragrunt.hcl')
FILE_COUNT=$(echo "$TERRAGRUNT_FILES" | grep -c .)

if [ "$FILE_COUNT" -eq 0 ]; then
  echo "No terragrunt.hcl files found!"
  exit 1
fi

echo "Found $FILE_COUNT terragrunt.hcl files"
echo ""

# Analyze depth distribution
echo "=== Depth Analysis ==="
echo "Path | Depth"
echo "----------------"

while IFS= read -r file; do
  # Calculate depth (number of slashes)
  depth=$(echo "$file" | tr -cd '/' | wc -c)
  echo "$file | $depth"
done <<< "$TERRAGRUNT_FILES" | sort -t'|' -k2 -n | head -10

echo "..."
echo ""

# Find deepest and shallowest
DEEPEST=$(find "$TARGET_DIR" -name 'terragrunt.hcl' -printf '%d %p\n' | sort -rn | head -1)
SHALLOWEST=$(find "$TARGET_DIR" -name 'terragrunt.hcl' -printf '%d %p\n' | sort -n | head -1)

echo "Deepest path: $DEEPEST"
echo "Shallowest path: $SHALLOWEST"
echo ""

# Check for leaf directories (directories with terragrunt.hcl and no subdirectories)
echo "=== Leaf Directory Check ==="
LEAF_COUNT=0
NON_LEAF_COUNT=0

while IFS= read -r file; do
  dir=$(dirname "$file")
  subdirs=$(find "$dir" -mindepth 1 -maxdepth 1 -type d | wc -l)

  if [ "$subdirs" -eq 0 ]; then
    ((LEAF_COUNT++))
  else
    ((NON_LEAF_COUNT++))
    echo "Warning: $dir has terragrunt.hcl but also has subdirectories"
  fi
done <<< "$TERRAGRUNT_FILES"

echo "Leaf directories (correct): $LEAF_COUNT"
echo "Non-leaf directories with terragrunt.hcl: $NON_LEAF_COUNT"
echo ""

# Summary statistics
echo "=== Summary ==="
echo "Total directories: $(find "$TARGET_DIR" -type d | wc -l)"
echo "Total terragrunt.hcl files: $FILE_COUNT"
echo "Average depth: $(find "$TARGET_DIR" -name 'terragrunt.hcl' -printf '%d\n' | awk '{sum+=$1} END {printf "%.1f\n", sum/NR}')"
echo ""

# Sample some paths
echo "=== Sample Paths ==="
find "$TARGET_DIR" -name 'terragrunt.hcl' | shuf | head -5
echo ""

# Check file content validity
echo "=== Content Validation ==="
VALID_COUNT=0
INVALID_COUNT=0

while IFS= read -r file; do
  if grep -q "terraform" "$file" 2>/dev/null; then
    ((VALID_COUNT++))
  else
    ((INVALID_COUNT++))
    echo "Warning: $file may have invalid content"
  fi
done <<< "$TERRAGRUNT_FILES"

echo "Valid files: $VALID_COUNT"
echo "Invalid files: $INVALID_COUNT"
echo ""

echo "✓ Verification complete!"
