#include <algorithm>
#include <cuda/std/mdspan>
#include <fstream>
#include <iostream>
#include <string>
#include <thrust/device_vector.h>
#include <thrust/execution_policy.h>
#include <thrust/host_vector.h>
#include <thrust/iterator/counting_iterator.h>
#include <thrust/iterator/transform_iterator.h>
#include <thrust/reduce.h>

int main() {
    std::ifstream file("day04/input.txt");
    std::string line;
    std::string fullCode;
    int result = 0;
    while (std::getline(file, line)) {
        fullCode.append(line);
    };

    std::cout << fullCode << '\n';

    // create instruction size from 1 to barcode.size()
    auto scan = [=] __host__(int i) -> int {
        // workout 2d array view rows/column
        int total_rows;
        if (fullCode.size() % i != 0) {
            total_rows = fullCode.size() / i + 1;
        } else {
            total_rows = fullCode.size() / i;
        }
        int total_size = total_rows * i;
        int filling = total_size - fullCode.size();
        thrust::host_vector<char> inputs(fullCode.begin(), fullCode.end());
        for (int i = 0; i < filling; i++) {
            inputs.push_back('?');
        }

        // for(auto it = inputs.begin(); it != inputs.end(); it++){
        //     std::cout << *it;
        // }

        // barcodes 2d view i * i with extra '?'
        cuda::std::mdspan barcodes(thrust::raw_pointer_cast(inputs.data()), total_rows, i);
        // std::cout << "rows " << total_rows << " column " << i << '\n';
        int width = 0;

        thrust::host_vector<char> instruction;
        while (width < i) {
            thrust::host_vector<char> initals;
            for (int height = 0; height < total_rows; height++) {
                // std::cout << barcodes(height, width);
                if (barcodes(height, width) != '?') {
                    initals.push_back(barcodes(height, width));
                }
            }

            // check if th
            char first_key;
            if (!initals.empty()) {
                first_key = initals[0];
            } else {
                first_key = '?';
            }
            for (auto it = initals.begin(); it != initals.end(); it++) {
                if (*it != first_key)
                    return 0;
            }

            instruction.push_back(first_key);
            width++;
        }
        // std::cout << instruction.size() <<  '\n';
        return instruction.size();
    };

    auto first = thrust::make_transform_iterator(thrust::counting_iterator<size_t>(1), scan);
    auto last = thrust::make_transform_iterator(
        thrust::counting_iterator<size_t>(fullCode.size() + 1), scan);

    auto stop = std::find_if(first, last, [](int val) {
        if (val > 0) {
            std::cout << "key size " << val << '\n';
        }
        return val > 0;
    });

    if (stop != last) {
        result += *stop.base();
    }
}