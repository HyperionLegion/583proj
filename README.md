 # Selective Vectorization Pass

A sophisticated LLVM pass that implements selective vectorization using advanced heuristics to improve runtime performance and compile-time efficiency.

## Overview

This pass analyzes loops and makes intelligent decisions about which loops should be vectorized based on multiple heuristics:

- **Trip Count Analysis**: Avoids vectorizing loops with small trip counts
- **Memory Access Patterns**: Analyzes stride patterns (unit stride vs. irregular)
- **Memory Operation Count**: Penalizes memory-bound loops
- **Loop Nest Depth**: Favors inner loops in nested structures
- **Aliasing Analysis**: Detects potential aliasing issues
- **Computational Intensity**: Measures compute-to-memory ratio

## Project Structure

```
583proj/
├── CMakeLists.txt                      # Root CMake configuration
├── test.c                              # Test cases with various loop patterns
├── SelectiveVectorizationPass/
│   ├── CMakeLists.txt                  # Pass CMake configuration
│   └── Pass.cpp                        # Main pass implementation
├── test_pass.sh                        # Testing script
└── tune_heuristics.py                  # Tune script
```

## Building

### Prerequisites

- LLVM (version 14 or later)
- CMake (version 3.20 or later)
- Clang compiler
- Python 3 (for tuning the heuristics)

### Build Instructions
 **Manual Build**:
   ```bash
   mkdir build && cd build
   cmake ..
   make -j4
   ```

The pass library will be generated at:
```
build/SelectiveVectorizationPass/SelectiveVectorizationPass.so
```

## Usage

### Testing with test.c

The provided `test.c` contains 10 different loop patterns to evaluate the pass:

```bash
chmod +x test_pass.sh
./test_pass.sh
```

This script will:
1. Generate LLVM IR from test.c
2. Run the selective vectorization analysis
3. Compare against baseline LLVM vectorization
4. Compile and run all versions

### Manual Testing

```bash
# Generate LLVM IR
clang -emit-llvm -S test.c -Xclang -disable-O0-optnone -o test.ll

# Run analysis only (view decisions)
opt -disable-output -load-pass-plugin=./build/SelectiveVectorizationPass/SelectiveVectorizationPass.so \
    -passes='selective-vectorization' test.ll

# Generate optimized IR with selective vectorization
opt -S -load-pass-plugin=./build/SelectiveVectorizationPass/SelectiveVectorizationPass.so \
    -passes='selective-vectorization,loop-vectorize' test.ll -o test_optimized.ll

# Compile to executable
clang test_optimized.ll -o test_optimized
./test_optimized
```

### Understanding the Output

The pass outputs detailed analysis for each loop:

```
=== Analyzing function: large_loop_unit_stride ===

--- Analyzing Loop at depth 1 ---
  Trip Count Analysis: unknown (runtime-dependent)
  Memory Access Pattern: contains unit stride accesses
  Memory Operations: 3 operations
  Loop Nest Depth: 1
  Aliasing Analysis: 1 potential aliasing pairs
  Computational Intensity: 1 arithmetic ops, 3 memory ops (ratio: 0.333333)
Final Score: 5 (threshold: 0)
Decision: ENABLE vectorization
```

## Heuristics Configuration

Edit `Pass.cpp` to tune the heuristics thresholds:

```cpp
struct VectorizationHeuristics {
  static constexpr unsigned MIN_TRIP_COUNT = 16;
  static constexpr unsigned MAX_MEMORY_OPS_PER_ITER = 8;
  static constexpr unsigned BENEFICIAL_NEST_DEPTH = 2;
  static constexpr int64_t MAX_BENEFICIAL_STRIDE = 2;
  static constexpr int VECTORIZATION_SCORE_THRESHOLD = 0;
};
```

### Scoring System

Each heuristic contributes to a total score:

- **Trip Count**:
  - Small (<16): -50 points
  - Medium (16-64): 0 points
  - Large (>64): +20 points
  - Unknown: -10 points

- **Memory Stride**:
  - Unit stride: +10 points
  - Small stride (≤8): 0 points
  - Large stride: -15 points
  - Non-constant: -20 points

- **Memory Operations**:
  - Too many (>8): -25 points
  - Balanced (1-4): +10 points
  - Other: 0 points

- **Loop Depth**:
  - Depth ≥2: +15 + 5 per extra level
  - Depth 1: 0 points

- **Aliasing**:
  - High (>5 pairs): -30 points
  - Some: -10 points
  - None: +5 points

- **Computational Intensity**:
  - Ratio >4: +20 points
  - Ratio >2: +10 points
  - Ratio <0.5: -15 points

Loops with **score ≥ 0** are vectorized.

## Tuning Heuristics
tune_heuristics does basic grid search to fine-tune the thresholds above. The best one we found is the conservative approach. It is applied and we used this for the final results.

## Evaluating Against Benchmark
run_polybench.sh evaluates this selective loop vectorization against the default LLVM vectorizer as a baseline on the Polybench/C 3.2 benchmark
