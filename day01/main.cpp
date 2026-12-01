#include <algorithm>
#include <fstream>
#include <functional>
#include <iostream>
#include <numeric>
#include <string>
#include <map>
#include <utility>
#include <vector>

int main() {
    std::ifstream file("day01/input.txt");

    std::string line;
    std::map<int, int> inputs;
    while (std::getline(file, line)) {
        int value = std::stoi(line);
        inputs[value] += 1;
    }
    file.close();

    std::vector<std::pair<int, int>> sortedInputsByValue(inputs.begin(), inputs.end());

    std::sort(
        sortedInputsByValue.begin(), 
        sortedInputsByValue.end(), 
        [](auto& a, auto& b) {return a.second > b.second; });

    int mostOften = std::transform_reduce(
        sortedInputsByValue.begin(), 
        sortedInputsByValue.begin()+3, 
        1, 
        std::multiplies<>(), 
        [](auto& p) { return p.first;});

    int leastOften = std::transform_reduce(
        sortedInputsByValue.rbegin(), 
        sortedInputsByValue.rbegin()+3, 
        1, 
        std::multiplies<>(), 
        [](auto& p) { return p.first;});

    std::cout << mostOften << '\n';
    std::cout << leastOften << '\n';

    
    return 0;
}