#include <algorithm>
#include <chrono>
#include <fstream>
#include <iostream>
#include <map>
#include <string>

void travel(int steps, char whereAmI, std::string inputLine, std::map<char, int> manuals) {
    auto startTime = std::chrono::steady_clock::now();
    for (auto it = inputLine.begin(); it != inputLine.end(); it++) {
        char manualKey = *it;
        // do a round
        if (manualKey == whereAmI) {
            steps += manuals.size();
        } else {
            if (manuals[manualKey] < manuals[whereAmI]) {
                steps += manuals.size() - manuals[whereAmI] + manuals[manualKey];
            } else {
                steps += manuals[manualKey] - manuals[whereAmI];
            }
            whereAmI = manualKey;
        }
    }
    auto endTime = std::chrono::steady_clock::now();
    std::cout << steps << '\n';
    auto us = std::chrono::duration_cast<std::chrono::microseconds>(endTime - startTime).count();
    std::cout << "took " << us << " us\n";
}

int main() {
    std::ifstream file("day02/input.txt");
    std::string line;
    std::string commands;
    std::map<char, int> manuals{{'r', 6}, {'o', 1}, {'y', 2}, {'g', 3}, {'b', 4}, {'v', 5}};

    while (std::getline(file, line)) {
        char whereAmI = 'r';
        int steps = 0;
        // part1
        travel(steps, whereAmI, line, manuals);

        // part2
        std::sort(line.begin(), line.end(),
                  [&manuals](auto& a, auto& b) { return manuals[a] > manuals[b]; });

        char whereAmI_p2 = 'r';
        int steps_p2 = 0;
        travel(steps_p2, whereAmI_p2, line, manuals);
    }
}