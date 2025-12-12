#!/usr/bin/env python3
"""
Heuristics Tuning Tool for Selective Vectorization Pass

This tool helps you experiment with different heuristic configurations
without manually editing the C++ code.
"""

import re
import subprocess
import sys
from pathlib import Path

# Heuristic configurations to test
CONFIGS = {
    "conservative": {
        "MIN_TRIP_COUNT": 32,
        "MAX_MEMORY_OPS_PER_ITER": 6,
        "BENEFICIAL_NEST_DEPTH": 2,
        "MAX_BENEFICIAL_STRIDE": 1,
        "VECTORIZATION_SCORE_THRESHOLD": 10,
    },
    "default": {
        "MIN_TRIP_COUNT": 16,
        "MAX_MEMORY_OPS_PER_ITER": 8,
        "BENEFICIAL_NEST_DEPTH": 2,
        "MAX_BENEFICIAL_STRIDE": 2,
        "VECTORIZATION_SCORE_THRESHOLD": 0,
    },
    "aggressive": {
        "MIN_TRIP_COUNT": 8,
        "MAX_MEMORY_OPS_PER_ITER": 12,
        "BENEFICIAL_NEST_DEPTH": 1,
        "MAX_BENEFICIAL_STRIDE": 4,
        "VECTORIZATION_SCORE_THRESHOLD": -10,
    },
}

def read_pass_file(filepath):
    """Read the Pass.cpp file"""
    with open(filepath, 'r') as f:
        return f.read()

def write_pass_file(filepath, content):
    """Write the Pass.cpp file"""
    with open(filepath, 'w') as f:
        f.write(content)

def update_heuristics(content, config):
    """Update heuristic values in the Pass.cpp content"""
    
    for key, value in config.items():
        # Find and replace the heuristic value
        pattern = rf'static constexpr \w+ {key} = \d+;'
        if "THRESHOLD" in key:
            replacement = f'static constexpr int {key} = {value};'
        else:
            replacement = f'static constexpr unsigned {key} = {value};'
        
        content = re.sub(pattern, replacement, content)
    
    return content

def rebuild():
    """Rebuild the pass"""
    print("Rebuilding pass...")
    result = subprocess.run(['./build.sh'], capture_output=True, text=True)
    if result.returncode != 0:
        print("Build failed!")
        print(result.stderr)
        return False
    print("Build successful!")
    return True

def run_test():
    """Run test and capture results"""
    print("Running test...")
    result = subprocess.run(['./test_pass.sh'], capture_output=True, text=True)
    
    # Extract vectorization counts from output
    output = result.stdout + result.stderr
    
    baseline_match = re.search(r'Baseline vectorized loops:\s+(\d+)', output)
    selective_match = re.search(r'Selective vectorized loops:\s+(\d+)', output)
    
    baseline = int(baseline_match.group(1)) if baseline_match else 0
    selective = int(selective_match.group(1)) if selective_match else 0
    
    return baseline, selective

def main():
    if len(sys.argv) > 1 and sys.argv[1] == "list":
        print("Available configurations:")
        for name, config in CONFIGS.items():
            print(f"\n{name}:")
            for key, value in config.items():
                print(f"  {key}: {value}")
        return
    
    if len(sys.argv) > 2 and sys.argv[1] == "apply":
        config_name = sys.argv[2]
        if config_name not in CONFIGS:
            print(f"Error: Unknown configuration '{config_name}'")
            print(f"Available: {', '.join(CONFIGS.keys())}")
            return
        
        pass_file = Path("SelectiveVectorizationPass/Pass.cpp")
        if not pass_file.exists():
            print("Error: Pass.cpp not found. Make sure you're in the project root.")
            return
        
        print(f"Applying configuration: {config_name}")
        print("-" * 40)
        config = CONFIGS[config_name]
        for key, value in config.items():
            print(f"  {key}: {value}")
        print()
        
        # Update Pass.cpp
        original_content = read_pass_file(pass_file)
        updated_content = update_heuristics(original_content, config)
        write_pass_file(pass_file, updated_content)
        
        # Rebuild
        if rebuild():
            print("\nConfiguration applied successfully!")
            print("You can now run ./test_pass.sh to test with these settings.")
        else:
            print("\nFailed to apply configuration (build error)")
            # Restore original on failure
            write_pass_file(pass_file, original_content)
        return
    
    pass_file = Path("SelectiveVectorizationPass/Pass.cpp")
    
    if not pass_file.exists():
        print("Error: Pass.cpp not found. Make sure you're in the project root.")
        return
    
    # Backup original
    original_content = read_pass_file(pass_file)
    
    print("=" * 80)
    print("Selective Vectorization Heuristics Tuning Tool")
    print("=" * 80)
    print()
    
    results = {}
    
    for config_name, config in CONFIGS.items():
        print(f"\nTesting configuration: {config_name}")
        print("-" * 40)
        for key, value in config.items():
            print(f"  {key}: {value}")
        print()
        
        # Update Pass.cpp with new config
        updated_content = update_heuristics(original_content, config)
        write_pass_file(pass_file, updated_content)
        
        # Rebuild
        if not rebuild():
            print(f"Failed to build with {config_name} configuration")
            continue
        
        # Run test
        baseline, selective = run_test()
        results[config_name] = (baseline, selective)
        
        print(f"Results: Baseline={baseline}, Selective={selective}")
        if selective < baseline:
            improvement = baseline - selective
            print(f"  → {improvement} fewer vectorizations (more selective)")
        elif selective > baseline:
            print(f"  → More vectorizations than baseline (unexpected)")
        else:
            print(f"  → Same as baseline")
    
    # Restore original
    write_pass_file(pass_file, original_content)
    rebuild()
    
    # Summary
    print("\n" + "=" * 80)
    print("Summary")
    print("=" * 80)
    print(f"{'Configuration':<15} {'Baseline':<10} {'Selective':<10} {'Difference':<12} {'Selectivity'}")
    print("-" * 80)
    
    for config_name, (baseline, selective) in results.items():
        diff = baseline - selective
        if baseline > 0:
            selectivity = f"{(diff/baseline)*100:.1f}%"
        else:
            selectivity = "N/A"
        print(f"{config_name:<15} {baseline:<10} {selective:<10} {diff:<12} {selectivity}")
    
    print("\nRecommendation:")
    if results:
        best_config = max(results.items(), key=lambda x: x[1][0] - x[1][1])
        print(f"  Most selective: {best_config[0]}")
        print(f"  To use this configuration, run:")
        print(f"    python3 tune_heuristics.py apply {best_config[0]}")

if __name__ == "__main__":
    main()
