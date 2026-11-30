#include <thrust/iterator/counting_iterator.h>
#include <cstdio>

template <typename Iter>
__global__ void print_kernel(Iter iter, int n) {
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    if (idx < n) {
        printf("Index %d: %d\n", idx, iter[idx]);
    }
}

int main() {
    thrust::counting_iterator<int> iter(100); // Starts at 100
    int n = 5;

    print_kernel<<<1, n>>>(iter, n);
    cudaDeviceSynchronize(); // Required to flush device printf buffer

    return 0;
}