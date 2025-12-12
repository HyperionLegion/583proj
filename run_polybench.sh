#!/bin/bash

# Run Polybench benchmarks with selective vectorization

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

POLYBENCH_DIR="polybench-c-3.2"
PASS_LIB="./build/SelectiveVectorizationPass/SelectiveVectorizationPass.so"
RESULTS_FILE="polybench_results.txt"

echo -e "${GREEN}=== Polybench Performance Comparison ===${NC}"
echo ""

# Check if Polybench exists
if [ ! -d "$POLYBENCH_DIR" ]; then
    echo -e "${RED}Error: $POLYBENCH_DIR not found${NC}"
    exit 1
fi

# Check if pass is built
if [ ! -f "$PASS_LIB" ]; then
    echo -e "${RED}Error: Pass not built. Run ./build.sh first${NC}"
    exit 1
fi

# Find all benchmarks (excluding utilities)
echo "Finding benchmarks in $POLYBENCH_DIR..."
benchmarks=$(find $POLYBENCH_DIR -name "*.c" -type f | grep -v utilities | sort)

if [ -z "$benchmarks" ]; then
    echo -e "${RED}No benchmarks found${NC}"
    exit 1
fi

echo "Found $(echo "$benchmarks" | wc -l) benchmarks"
echo ""

# Clear results file
> $RESULTS_FILE
echo "Benchmark,Baseline_Time,Selective_Time,Speedup" >> $RESULTS_FILE

# Process each benchmark
for bench_path in $benchmarks; do
    bench_name=$(basename $bench_path .c)
    bench_dir=$(dirname $bench_path)
    
    echo -e "${BLUE}Testing: $bench_name${NC}"
    
    # Find utilities directory
    UTIL_DIR="$POLYBENCH_DIR/utilities"
    if [ ! -d "$UTIL_DIR" ]; then
        UTIL_DIR=$(find $POLYBENCH_DIR -type d -name "utilities" | head -1)
    fi
    
    if [ ! -f "$UTIL_DIR/polybench.c" ]; then
        echo -e "${YELLOW}  Skipping (polybench.c not found)${NC}"
        continue
    fi
    
    # Compile baseline (default LLVM vectorization)
    echo -n "  Compiling baseline... "
    clang -O3 -march=native \
        -I$UTIL_DIR -I$bench_dir \
        -DPOLYBENCH_TIME \
        $UTIL_DIR/polybench.c $bench_path \
        -o /tmp/${bench_name}_baseline -lm 2>/dev/null
    
    if [ $? -ne 0 ]; then
        echo -e "${YELLOW}failed${NC}"
        continue
    fi
    echo -e "${GREEN}done${NC}"
    
    # Compile with selective vectorization
    echo -n "  Compiling selective... "
    
    # Generate IR
    clang -emit-llvm -S -O1 \
        -I$UTIL_DIR -I$bench_dir \
        -DPOLYBENCH_TIME \
        $bench_path -o /tmp/${bench_name}.ll 2>/dev/null
    
    if [ $? -ne 0 ]; then
        echo -e "${YELLOW}failed (IR generation)${NC}"
        continue
    fi
    
    # Apply canonicalization
    opt -S -passes='mem2reg,loop-simplify,lcssa,indvars' \
        /tmp/${bench_name}.ll -o /tmp/${bench_name}_canon.ll 2>/dev/null
    
    # Apply selective vectorization
    opt -S -load-pass-plugin=$PASS_LIB \
        -passes='selective-vectorization,loop-vectorize' \
        /tmp/${bench_name}_canon.ll -o /tmp/${bench_name}_opt.ll 2>/dev/null
    
    if [ $? -ne 0 ]; then
        echo -e "${YELLOW}failed (optimization)${NC}"
        continue
    fi
    
    # Compile optimized version
    clang -O3 -march=native \
        -I$UTIL_DIR -I$bench_dir \
        -DPOLYBENCH_TIME \
        $UTIL_DIR/polybench.c /tmp/${bench_name}_opt.ll \
        -o /tmp/${bench_name}_selective -lm 2>/dev/null
    
    if [ $? -ne 0 ]; then
        echo -e "${YELLOW}failed (linking)${NC}"
        continue
    fi
    echo -e "${GREEN}done${NC}"
    
    # Run baseline
    echo -n "  Running baseline... "
    baseline_out=$(/tmp/${bench_name}_baseline 2>&1)
    baseline_time=$(echo "$baseline_out" | grep -oP '\d+\.\d+' | head -1)
    
    if [ -z "$baseline_time" ]; then
        echo -e "${YELLOW}no timing output${NC}"
        continue
    fi
    echo "${baseline_time}s"
    
    # Run selective
    echo -n "  Running selective... "
    selective_out=$(/tmp/${bench_name}_selective 2>&1)
    selective_time=$(echo "$selective_out" | grep -oP '\d+\.\d+' | head -1)
    
    if [ -z "$selective_time" ]; then
        echo -e "${YELLOW}no timing output${NC}"
        continue
    fi
    echo "${selective_time}s"
    
    # Calculate speedup
    speedup=$(python3 -c "print(f'{$baseline_time / $selective_time:.4f}')" 2>/dev/null || echo "N/A")
    
    if [ "$speedup" != "N/A" ]; then
        echo "$bench_name,$baseline_time,$selective_time,$speedup" >> $RESULTS_FILE
        
        # Show result
        if (( $(echo "$speedup > 1.02" | bc -l 2>/dev/null || echo 0) )); then
            echo -e "  ${GREEN}✓ Speedup: ${speedup}x (FASTER)${NC}"
        elif (( $(echo "$speedup < 0.98" | bc -l 2>/dev/null || echo 0) )); then
            echo -e "  ${RED}✗ Slowdown: ${speedup}x (SLOWER)${NC}"
        else
            echo -e "  ${YELLOW}≈ Similar: ${speedup}x${NC}"
        fi
    fi
    
    echo ""
done

# Generate summary
echo -e "${GREEN}=== Summary ===${NC}"
echo ""

python3 << 'PYEOF'
import csv
import sys
from math import exp, log

try:
    with open('polybench_results.txt', 'r') as f:
        reader = csv.DictReader(f)
        data = list(reader)
    
    if not data:
        print("No results to summarize")
        sys.exit(0)
    
    print(f"{'Benchmark':<20} {'Baseline':<12} {'Selective':<12} {'Speedup':<10} {'Status'}")
    print("-" * 70)
    
    speedups = []
    improvements = 0
    regressions = 0
    
    for row in data:
        name = row['Benchmark']
        baseline = float(row['Baseline_Time'])
        selective = float(row['Selective_Time'])
        speedup = float(row['Speedup'])
        speedups.append(speedup)
        
        if speedup > 1.02:
            status = "✓ FASTER"
            improvements += 1
        elif speedup < 0.98:
            status = "✗ SLOWER"
            regressions += 1
        else:
            status = "≈ SAME"
        
        print(f"{name:<20} {baseline:>11.6f}s {selective:>11.6f}s {speedup:>9.4f}x  {status}")
    
    print("-" * 70)
    print(f"\nTotal benchmarks: {len(data)}")
    print(f"Improvements:     {improvements}")
    print(f"Regressions:      {regressions}")
    print(f"Neutral:          {len(data) - improvements - regressions}")
    
    if speedups:
        # Geometric mean
        geomean = exp(sum(log(s) for s in speedups) / len(speedups))
        # Arithmetic mean
        arithmean = sum(speedups) / len(speedups)
        
        print(f"\nGeometric Mean Speedup: {geomean:.4f}x")
        print(f"Arithmetic Mean:        {arithmean:.4f}x")
        
        if geomean > 1.02:
            print(f"✓ Overall: Selective vectorization is {((geomean-1)*100):.2f}% FASTER")
        elif geomean < 0.98:
            print(f"✗ Overall: Selective vectorization is {((1-geomean)*100):.2f}% SLOWER")
        else:
            print(f"≈ Overall: Performance is roughly equivalent")

except FileNotFoundError:
    print("No results file found")
except Exception as e:
    print(f"Error analyzing results: {e}")
PYEOF

echo ""
echo -e "${GREEN}Results saved to: $RESULTS_FILE${NC}"
