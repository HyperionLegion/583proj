#!/bin/bash

# Test script for Selective Vectorization Pass

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Testing Selective Vectorization Pass ===${NC}"
echo ""

# Check if pass is built
if [ ! -f "build/SelectiveVectorizationPass/SelectiveVectorizationPass.so" ]; then
    echo -e "${RED}Error: Pass not built. Run ./build.sh first${NC}"
    exit 1
fi

# Step 1: Generate LLVM IR
echo -e "${BLUE}Step 1: Generating LLVM IR from test.c...${NC}"
clang -emit-llvm -S test.c -Xclang -disable-O0-optnone -o test_raw.ll
echo -e "${GREEN}✓ Generated test_raw.ll${NC}"
echo ""

# Step 1.5: Canonicalize the IR for better analysis
echo -e "${BLUE}Step 1.5: Running canonicalization passes...${NC}"
opt -S -passes='mem2reg,loop-simplify,loop-rotate,lcssa,indvars' test_raw.ll -o test.ll
echo -e "${GREEN}✓ Canonicalized to test.ll${NC}"
echo ""

# Step 2: Run selective vectorization pass (analysis only)
echo -e "${BLUE}Step 2: Running selective vectorization analysis...${NC}"
echo ""
opt -disable-output -load-pass-plugin=./build/SelectiveVectorizationPass/SelectiveVectorizationPass.so -passes='selective-vectorization' test.ll 2>&1 | tee analysis_output.txt
echo ""
echo -e "${GREEN}✓ Analysis complete (saved to analysis_output.txt)${NC}"
echo ""

# Step 3: Apply selective vectorization and generate optimized IR
echo -e "${BLUE}Step 3: Generating optimized IR with selective vectorization...${NC}"
opt -S -load-pass-plugin=./build/SelectiveVectorizationPass/SelectiveVectorizationPass.so -passes='selective-vectorization,loop-vectorize' test.ll -o test_selective.ll
echo -e "${GREEN}✓ Generated test_selective.ll${NC}"
echo ""

# Step 4: Generate baseline IR (default LLVM vectorization)
echo -e "${BLUE}Step 4: Generating baseline IR with default vectorization...${NC}"
opt -S -passes='loop-vectorize' test.ll -o test_baseline.ll
echo -e "${GREEN}✓ Generated test_baseline.ll${NC}"
echo ""

# Step 5: Count vectorized loops
echo -e "${BLUE}Step 5: Comparing vectorization results...${NC}"
selective_vec=$(grep -c "vector.body" test_selective.ll || echo "0")
baseline_vec=$(grep -c "vector.body" test_baseline.ll || echo "0")

echo ""
echo "Results:"
echo "  Baseline vectorized loops:  $baseline_vec"
echo "  Selective vectorized loops: $selective_vec"
echo ""

if [ "$selective_vec" -lt "$baseline_vec" ]; then
    echo -e "${GREEN}✓ Selective vectorization is more conservative (as expected)${NC}"
    echo -e "  Prevented $(($baseline_vec - $selective_vec)) potentially unprofitable vectorizations"
elif [ "$selective_vec" -eq "$baseline_vec" ]; then
    echo -e "${YELLOW}⚠ Same number of vectorizations (check thresholds)${NC}"
else
    echo -e "${YELLOW}⚠ More vectorizations than baseline (unexpected)${NC}"
fi

echo ""

# Step 6: Compile and run
echo -e "${BLUE}Step 6: Compiling and testing executables...${NC}"

# Compile original
clang test.c -o test_original -O0
echo -e "${GREEN}✓ Compiled test_original${NC}"

# Compile baseline
clang test_baseline.ll -o test_baseline
echo -e "${GREEN}✓ Compiled test_baseline${NC}"

# Compile selective
clang test_selective.ll -o test_selective
echo -e "${GREEN}✓ Compiled test_selective${NC}"

echo ""
echo -e "${BLUE}Running executables...${NC}"
echo ""

echo "Original:"
./test_original
echo ""

echo "Baseline (default vectorization):"
./test_baseline
echo ""

echo "Selective vectorization:"
./test_selective
echo ""

echo -e "${GREEN}=== Test Complete ===${NC}"
echo ""
echo "Generated files:"
echo "  test.ll              - Unoptimized LLVM IR"
echo "  test_baseline.ll     - Baseline vectorization"
echo "  test_selective.ll    - Selective vectorization"
echo "  analysis_output.txt  - Detailed analysis output"
echo ""
echo "To view analysis details:"
echo "  cat analysis_output.txt"
echo ""
echo "To compare IR:"
echo "  diff test_baseline.ll test_selective.ll"
