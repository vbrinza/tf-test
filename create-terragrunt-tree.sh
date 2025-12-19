#!/bin/bash
# Script to create a directory tree of arbitrary depth with terragrunt.hcl files in leaf directories
# Usage: ./create-terragrunt-tree.sh [base_dir] [max_depth] [branches_per_level]

set -e

# Configuration
BASE_DIR="${1:-test-tree}"
MAX_DEPTH="${2:-5}"
BRANCHES="${3:-3}"

# Terragrunt HCL template
TERRAGRUNT_TEMPLATE='include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "git::https://github.com/terraform-aws-modules/terraform-aws-vpc.git?ref=v5.0.0"
}

inputs = {
  name = "example-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["us-east-1a", "us-east-1b", "us-east-1c"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]

  enable_nat_gateway = true
  enable_vpn_gateway = true

  tags = {
    Terraform   = "true"
    Environment = "dev"
    Path        = "${path_relative_to_include()}"
  }
}
'

# Function to create directory tree recursively
create_tree() {
  local current_path="$1"
  local current_depth="$2"
  local max_depth="$3"
  local branches="$4"

  # If we've reached max depth, this is a leaf - create terragrunt.hcl
  if [ "$current_depth" -ge "$max_depth" ]; then
    echo "$TERRAGRUNT_TEMPLATE" > "$current_path/terragrunt.hcl"
    echo "Created leaf: $current_path/terragrunt.hcl"
    return
  fi

  # Create branches at this level
  for i in $(seq 1 "$branches"); do
    local dir_name

    # Generate meaningful directory names based on depth
    case $current_depth in
      0)
        dir_name="env-$i"  # environments: prod, staging, dev
        ;;
      1)
        dir_name="region-$i"  # regions: us-east-1, eu-west-1, etc
        ;;
      2)
        dir_name="account-$i"  # AWS accounts
        ;;
      3)
        dir_name="service-$i"  # services: vpc, eks, rds, etc
        ;;
      *)
        dir_name="component-$i"  # components
        ;;
    esac

    local new_path="$current_path/$dir_name"
    mkdir -p "$new_path"

    # Recursively create subdirectories
    create_tree "$new_path" $((current_depth + 1)) "$max_depth" "$branches"
  done
}

# Function to create a more realistic tree structure
create_realistic_tree() {
  local base="$1"

  echo "Creating realistic terragrunt tree structure..."

  # Environment level
  for env in prod staging dev; do
    # Region level
    for region in us-east-1 eu-west-1 ap-southeast-1; do
      # Service level
      for service in vpc eks rds s3 iam; do
        local path="$base/$env/$region/$service"
        mkdir -p "$path"
        echo "$TERRAGRUNT_TEMPLATE" > "$path/terragrunt.hcl"
        echo "Created: $path/terragrunt.hcl"
      done
    done
  done
}

# Function to create a variable depth tree (some branches deeper than others)
create_variable_tree() {
  local base="$1"

  echo "Creating variable depth tree structure..."

  # Shallow branch
  mkdir -p "$base/simple/service"
  echo "$TERRAGRUNT_TEMPLATE" > "$base/simple/service/terragrunt.hcl"

  # Medium branch
  mkdir -p "$base/medium/region/account/service"
  echo "$TERRAGRUNT_TEMPLATE" > "$base/medium/region/account/service/terragrunt.hcl"

  # Deep branch
  mkdir -p "$base/deep/env/region/account/service/component/subcomponent"
  echo "$TERRAGRUNT_TEMPLATE" > "$base/deep/env/region/account/service/component/subcomponent/terragrunt.hcl"

  # Multiple leaves at different levels
  mkdir -p "$base/mixed/branch1"
  echo "$TERRAGRUNT_TEMPLATE" > "$base/mixed/branch1/terragrunt.hcl"

  mkdir -p "$base/mixed/branch2/sub1"
  echo "$TERRAGRUNT_TEMPLATE" > "$base/mixed/branch2/sub1/terragrunt.hcl"

  mkdir -p "$base/mixed/branch2/sub2/subsub"
  echo "$TERRAGRUNT_TEMPLATE" > "$base/mixed/branch2/sub2/subsub/terragrunt.hcl"

  echo "Created variable depth tree"
}

# Function to print tree statistics
print_stats() {
  local base="$1"

  echo ""
  echo "=== Tree Statistics ==="
  echo "Base directory: $base"
  echo "Total directories: $(find "$base" -type d | wc -l)"
  echo "Total terragrunt.hcl files: $(find "$base" -name 'terragrunt.hcl' | wc -l)"
  echo "Maximum depth: $(find "$base" -type f -name 'terragrunt.hcl' -printf '%d\n' | sort -nr | head -1)"
  echo ""
  echo "Tree structure:"
  tree -L 4 "$base" 2>/dev/null || find "$base" -type d | head -20
}

# Main execution
main() {
  echo "=== Terragrunt Directory Tree Generator ==="
  echo ""

  # Clean up if base directory exists
  if [ -d "$BASE_DIR" ]; then
    echo "Directory $BASE_DIR already exists."
    read -p "Remove and recreate? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
      rm -rf "$BASE_DIR"
    else
      echo "Aborted."
      exit 1
    fi
  fi

  # Create base directory
  mkdir -p "$BASE_DIR"

  # Ask for tree type
  echo "Select tree type:"
  echo "1. Uniform tree (same depth everywhere)"
  echo "2. Realistic tree (environments/regions/services)"
  echo "3. Variable depth tree (mixed depths)"
  echo "4. All of the above"
  read -p "Choice [1-4]: " choice

  case $choice in
    1)
      echo ""
      echo "Creating uniform tree with depth=$MAX_DEPTH, branches=$BRANCHES..."
      create_tree "$BASE_DIR" 0 "$MAX_DEPTH" "$BRANCHES"
      ;;
    2)
      create_realistic_tree "$BASE_DIR"
      ;;
    3)
      create_variable_tree "$BASE_DIR"
      ;;
    4)
      create_tree "$BASE_DIR/uniform" 0 "$MAX_DEPTH" "$BRANCHES"
      create_realistic_tree "$BASE_DIR/realistic"
      create_variable_tree "$BASE_DIR/variable"
      ;;
    *)
      echo "Invalid choice. Using uniform tree..."
      create_tree "$BASE_DIR" 0 "$MAX_DEPTH" "$BRANCHES"
      ;;
  esac

  # Print statistics
  print_stats "$BASE_DIR"

  echo ""
  echo "✓ Tree creation completed!"
  echo ""
  echo "Test your utility with:"
  echo "  cd $BASE_DIR"
  echo "  your-utility-command"
}

# Run main function
main
