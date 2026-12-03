#include <cstdio>
#include <cuda/std/mdspan>
#include <fstream>
#include <iostream>
#include <string>
#include <thrust/device_vector.h>
#include <thrust/host_vector.h>
#include <thrust/iterator/counting_iterator.h>
#include <thrust/transform_reduce.h>
#include <thrust/universal_vector.h>
#include <vector>

template <class M> void print2d(const M& m) {
    for (size_t r = 0; r < m.extent(0); ++r) {
        for (size_t c = 0; c < m.extent(1); ++c)
            std::cout << m(r, c) << ' ';
        std::cout << '\n';
    }
}

int main() {
    std::ifstream file("day03/input.txt");
    std::string line;
    std::vector<int> inputs;
    int width = 0;
    int height = 0;

    // read from CPU
    while (std::getline(file, line)) {
        width = line.size();
        for (auto it = line.begin(); it != line.end(); it++) {
            char ch = *it;
            if (ch == '.')
                inputs.push_back(0);
            if (ch == '#')
                inputs.push_back(1);
        }
        height++;
    }

    // copy to GPU
    thrust::device_vector<int> inputs_gpu(inputs.begin(), inputs.end());
    thrust::host_vector<int> display = inputs_gpu;
    print2d(cuda::std::mdspan(display.data(), width, height));
    // 2d size view / no memory copy
    cuda::std::mdspan forest(thrust::raw_pointer_cast(inputs_gpu.data()), height, width);

    auto count_block = [forest] __host__ __device__(int i) -> int {
        int column = i % forest.extent(1), row = i / forest.extent(1);
        int max_square_width = forest.extent(1) - column;
        int max_square_height = forest.extent(0) - row;
        int w = 1;
        int h = 1; 
        int total = 0;
        while (w != max_square_width && h != max_square_height) {
            if (i == 5) {
                printf("(%d, %d)", row, column);
                printf("(%d, %d) \n", row, column + w);
                printf("(%d, %d)", row + h, column);
                printf("(%d, %d) \n", row + h, column + w);
            }
            if (forest(row, column) == 1 && forest(row + h, column + w) == 1 &&
                forest(row + h, column) == 1 && forest(row, column + w) == 1) {
                total++;
            } 

            // int rotate = 1;
            // while (rotate != max_square_width && currentH + rotate < max_square_height &&
            //        currentW + rotate < max_square_height && currentH + h - rotate >= 0 &&
            //        currentW + w - rotate >= 0 && w > 0) {
            //     if (i == 2) {
            //         printf("(%d, %d)", currentW, currentH + rotate);
            //         printf("(%d, %d) \n", currentW + rotate, currentH + h);
            //         printf("(%d, %d)", currentW + w, currentH + h - rotate);
            //         printf("(%d, %d) \n", currentW + w - rotate, currentH);
            //         printf("\n");
            //     }

            //     if (forest(currentW, currentH + rotate) == 1 &&
            //         forest(currentW + rotate, currentH + h) == 1 &&
            //         forest(currentW + w, currentH + h - rotate) == 1 &&
            //         forest(currentW + w - rotate, currentH) == 1) {
            //             printf("(checking %d, %d)", currentW, currentH);
            //         printf("start\n");
            //         printf("(%d, %d)", currentW, currentH + rotate);
            //         printf("(%d, %d) \n", currentW + rotate, currentH + h);
            //         printf("(%d, %d)", currentW + w, currentH + h - rotate);
            //         printf("(%d, %d) \n", currentW + w - rotate, currentH);
            //         printf("\n");
            //         printf("end\n");
            //         if(currentW + w != currentW && currentH + h - rotate != currentH)
            //         total++;
            //     }
            //     rotate++;
            // }

            // current_check_size++;
            if (w < max_square_width)
                w++;
            if (h < max_square_height)
                h++;
        }
        return total;
    };

    int totalSquares = thrust::transform_reduce(thrust::counting_iterator<int>(0),
                                                thrust::counting_iterator<int>(width * height),
                                                count_block, 0, thrust::plus<int>());

    std::cout << totalSquares << '\n';
}