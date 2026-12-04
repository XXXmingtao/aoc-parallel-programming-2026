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
    // print2d(cuda::std::mdspan(display.data(), width, height));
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
            int square_size = min(w, h);
            // if (i == 5) {
            //     printf("(%d, %d)", row, column);
            //     printf("(%d, %d) \n", row, column + w);
            //     printf("(%d, %d)", row + h, column);
            //     printf("(%d, %d) \n", row + h, column + w);
            // }
            // part 1 solution
            if (forest(row, column) == 1 && forest(row + square_size, column + square_size) == 1 &&
                forest(row + square_size, column) == 1 && forest(row, column + square_size) == 1) {
                total++;
            }

            auto possibleSquareTopleft = cuda::std::make_pair(row, column);
            auto possibleSquareTopRight = cuda::std::make_pair(row, column + square_size);
            auto possibleSquareBottomLeft = cuda::std::make_pair(row + square_size, column);
            auto possibleSquareBottomRight = cuda::std::make_pair(row + square_size, column + square_size);

            // part 2 solution
            int rotate_times = square_size - 1;
            while (rotate_times > 0) {
                    possibleSquareTopleft.second += 1;
                    possibleSquareTopRight.first += 1;
                    possibleSquareBottomLeft.first -= 1;
                    possibleSquareBottomRight.second -= 1;
                    if (forest(possibleSquareTopleft.first, possibleSquareTopleft.second) == 1 &&
                        forest(possibleSquareTopRight.first, possibleSquareTopRight.second) == 1 &&
                        forest(possibleSquareBottomRight.first, possibleSquareBottomRight.second) == 1 &&
                        forest(possibleSquareBottomLeft.first, possibleSquareBottomLeft.second) == 1) {
                        total++;
                    }
                    rotate_times--;
            }

            // RABIT HOLE I FALL INTO.................................................................
            // start rotate if current index is center of possible square from size 1, 2, 3 ,4 ,5 to
            // max square size
            // if (i == 24) {
            //     printf("possibleSquareTopLeft original (%d, %d)", row - h, column - w);
            //     printf("possibleSquareTopRight original (%d, %d)\n", row - h, column + w);
            //     printf("possibleSquareBottomleft original (%d, %d)", row + h, column - w);
            //     printf("possibleSquareBottomRight original (%d, %d)\n", row + h, column + w);
            // }
            // auto possibleSquareTopleft = cuda::std::make_pair(row - h, column - w);
            // auto possibleSquareTopRight = cuda::std::make_pair(row - h, column + w);
            // auto possibleSquareBottomLeft = cuda::std::make_pair(row + h, column - w);
            // auto possibleSquareBottomRight = cuda::std::make_pair(row + h, column + w);
            // int rotate_times = w + h;
            // int rotate = 0;
            // while (rotate < rotate_times && i == 24) {
            //     possibleSquareTopleft.second += 1;
            //     possibleSquareTopRight.first += 1;
            //     possibleSquareBottomRight.second -= 1;
            //     possibleSquareBottomLeft.first -= 1;
            //     printf("possibleSquareTopLeft (%d, %d)", possibleSquareTopleft.first,
            //     possibleSquareTopleft.second); printf("possibleSquareTopRight (%d, %d)\n",
            //     possibleSquareTopRight.first, possibleSquareTopRight.second);
            //     printf("possibleSquareBottomleft (%d, %d)", possibleSquareBottomLeft.first,
            //     possibleSquareBottomLeft.second); printf("possibleSquareBottomRight (%d, %d)\n",
            //     possibleSquareBottomRight.first, possibleSquareBottomRight.second);
            // possibleSquareTopleft = cuda::std::make_pair(row, column + rotate_step);
            // possibleSquareTopRight = cuda::std::make_pair(row + rotate_step, column);
            // possibleSquareBottomRight = cuda::std::make_pair(row, column - rotate_step);
            // possibleSquareBottomLeft = cuda::std::make_pair(row - rotate_step, column);
            // int possibleSquareTop = forest(row - h, column);
            // int possibleSquareRight = forest(row, column + w);
            // int possibleSquareBottom = forest(row - h, column);
            // int possibleSquareleft = forest(row, column - w);
            //     if (forest(possibleSquareTopleft.first, possibleSquareTopleft.second) == 1 &&
            //         forest(possibleSquareTopRight.first, possibleSquareTopRight.second) == 1 &&
            //         forest(possibleSquareBottomRight.first, possibleSquareBottomRight.second) ==
            //         1 && forest(possibleSquareBottomLeft.first, possibleSquareBottomLeft.second)
            //         == 1) { total++;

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