#!/bin/bash

# Build script for Selective Vectorization Pass

set -e

echo "Building Selective Vectorization Pass..."

# Create build directory
mkdir -p build
cd build

# Configure with CMake
echo "Running CMake..."
cmake ..

# Build
echo "Building..."
make -j$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)

echo ""
echo "Build complete!"
echo ""
echo "Pass library location:"
echo "  $(pwd)/SelectiveVectorizationPass/SelectiveVectorizationPass.so"
echo ""
echo "To test the pass, run:"
echo "  cd .."
echo "  clang -emit-llvm -S test.c -Xclang -disable-O0-optnone -o test.ll"
echo "  opt -disable-output -load-pass-plugin=./build/SelectiveVectorizationPass/SelectiveVectorizationPass.so -passes='selective-vectorization' test.ll"
echo ""
echo "Or use the test script:"
echo "  ./test_pass.sh"
