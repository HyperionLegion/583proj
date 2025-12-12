#include <stdio.h>
#include <stdlib.h>

// Test case 1: Small trip count loop (should NOT be vectorized)
void small_loop(int *a, int *b, int *c) {
    for (int i = 0; i < 8; i++) {
        c[i] = a[i] + b[i];
    }
}

// Test case 2: Large trip count loop with unit stride (SHOULD be vectorized)
void large_loop_unit_stride(int *a, int *b, int *c, int n) {
    for (int i = 0; i < n; i++) {
        c[i] = a[i] + b[i];
    }
}

// Test case 3: Loop with irregular stride (should NOT be vectorized)
void irregular_stride_loop(int *a, int *c, int n) {
    for (int i = 0; i < n; i++) {
        c[i] = a[i * 7 + 3];
    }
}

// Test case 4: Nested loops (inner loop SHOULD be vectorized with bonus)
void nested_loops(int **a, int **b, int **c, int n, int m) {
    for (int i = 0; i < n; i++) {
        for (int j = 0; j < m; j++) {
            c[i][j] = a[i][j] * b[i][j];
        }
    }
}

// Test case 5: Memory-bound loop with many operations (should NOT be vectorized)
void memory_heavy_loop(int *a, int *b, int *c, int *d, int *e, int *f, int *g, int *h, int *result, int n) {
    for (int i = 0; i < n; i++) {
        result[i] = a[i] + b[i] + c[i] + d[i] + e[i] + f[i] + g[i] + h[i];
    }
}

// Test case 6: Compute-intensive loop (SHOULD be vectorized)
void compute_intensive_loop(float *a, float *result, int n) {
    for (int i = 0; i < n; i++) {
        float x = a[i];
        x = x * x;
        x = x + 2.0f * x;
        x = x - 0.5f * x * x;
        x = x + 3.0f;
        result[i] = x;
    }
}

// Test case 7: Loop with potential aliasing (should NOT be vectorized)
void aliasing_loop(int *a, int *b, int n) {
    for (int i = 0; i < n; i++) {
        a[i] = a[i] + b[i];
    }
}

// Test case 8: Fixed large trip count (SHOULD be vectorized)
void fixed_large_trip(double *a, double *b, double *c) {
    for (int i = 0; i < 1024; i++) {
        c[i] = a[i] * b[i] + a[i];
    }
}

// Test case 9: Medium trip count with good compute/memory ratio (SHOULD be vectorized)
void balanced_loop(float *a, float *b, float *c, int n) {
    for (int i = 0; i < n; i++) {
        float temp = a[i] * b[i];
        temp = temp * temp;
        c[i] = temp + a[i];
    }
}

// Test case 10: Very small fixed trip count (should NOT be vectorized)
void tiny_loop(int *a) {
    for (int i = 0; i < 4; i++) {
        a[i] = a[i] * 2;
    }
}

int main() {
    int n = 1000;
    int *a = (int*)malloc(n * sizeof(int));
    int *b = (int*)malloc(n * sizeof(int));
    int *c = (int*)malloc(n * sizeof(int));
    
    // Initialize arrays
    for (int i = 0; i < n; i++) {
        a[i] = i;
        b[i] = i * 2;
    }
    
    // Test small loop
    small_loop(a, b, c);
    
    // Test large loop
    large_loop_unit_stride(a, b, c, n);
    
    // Test compute intensive
    float *fa = (float*)malloc(n * sizeof(float));
    float *fc = (float*)malloc(n * sizeof(float));
    for (int i = 0; i < n; i++) fa[i] = (float)i;
    compute_intensive_loop(fa, fc, n);
    
    printf("Tests completed\n");
    
    free(a);
    free(b);
    free(c);
    free(fa);
    free(fc);
    
    return 0;
}
