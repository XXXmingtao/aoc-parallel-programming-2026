#include <cmath>
#include <cstddef>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

int main() {
    std::ifstream file("day08/input.txt");
    std::string line;
    std::string seed = "";
    std::string initSeed = "";
    long long passwordStart = 0;
    int passwordLength = 0;
    while (std::getline(file, line)) {
        std::istringstream iss(line);
        std::string name;
        std::string value;

        // process input
        while (std::getline(iss, name, ':') && std::getline(iss, value)) {
            if (name == "Seed") {
                seed = value.substr(1);
                initSeed = value.substr(1);
            } else if (name == "Password start") {
                passwordStart = std::stoll(value.substr(1));
            } else if (name == "Password length") {
                passwordLength = std::stoi(value.substr(1));
            }
        }
    }

    std::cout << "Seed:" << seed << "\n";
    std::cout << "passwordStart:" << passwordStart << "\n";
    std::cout << "passwordLength:" << passwordLength << "\n";

    std::vector<char> generatedPassword;
    // init seed into password
    // for (char ch : seed)
    //     generatedPassword.push_back(ch);
    // // decide password total size
    long totalLength = passwordStart + 1 + passwordLength;

    // std::cout << "total size:" << totalLength << "\n";
    // for (int i = passwordStart - 1; i < passwordStart + passwordLength - 1; ++i){
    //     std::cout << generatedPassword[i];
    // }
    // std::cout << "\n";
    // std::cout << (11 * (11 + 1) / 2) << "\n";
    // Due to pattern of the password sizes: 5 + (1 + 2 + 3 + 4 + 5 + 6 + ... + n)
    // total size = 5 +  arithmetic sequence (n * (n + 1) / 2)

    // figuring out size 71 = 5 + (n*2 + n)/2, 142 = 10 + n^2 + n, n^2 + n - 132 = 0
    std::cout << "work out the n:" << "\n";
    int a = 1;
    int b = 1;
    long c = -((totalLength - initSeed.size()) * 2);
    long delta = b * b - 4 * a * c;
    long x1 = 0L;
    long x2 = 0L;
    // std::cout << delta;
    if (delta > 0) {
        x1 = (-b + std::sqrt(delta)) / (2 * a);
        x2 = (-b - std::sqrt(delta)) / (2 * a);
    }
    std::cout << x1 << ':' << x2 << "\n";
    int firstReverseKey = std::fabs(x1);
    int secondRevrseKey = std::fabs(x2);

    // part2 -  arithmetic sequence
    int steps = 1;
    while (seed.size() <= std::fabs(x2) * 2) {
        int start = steps - 1;
        int cutSize = steps;

        std::string letters = seed.substr(start, cutSize);
        std::string rletters(letters.rbegin(), letters.rend());
        for (char ch : rletters) {
            seed.push_back(ch);
        }
        ++steps;
    }

    // for (char ch : seed){
    //     std::cout << ch;
    // }
    std::cout << "\n";

    std::string x1Letters = seed.substr(firstReverseKey - 1, firstReverseKey);
    std::string rx1Letters(x1Letters.rbegin(), x1Letters.rend());

        std::string x2Letters = seed.substr(firstReverseKey, secondRevrseKey);
    std::string rx2Letters(x2Letters.rbegin(), x2Letters.rend());

    // std::cout << rx1Letters  << "\n";
    // std::cout << rx2Letters  << "\n";

    long finalSizeForX1 = firstReverseKey * (firstReverseKey+1) / 2 + initSeed.size();
    std::cout << finalSizeForX1 << "\n";
    int backCount = finalSizeForX1 - passwordStart;
    std::cout << backCount << "\n";
    if(backCount == 0){
        backCount = 1;
    } else if (backCount < 0){
    std::cout << rx2Letters.substr((std::fabs(backCount)) - 1, passwordLength) << "\n";

    } else {
    std::cout << rx1Letters.substr(rx1Letters.size() - backCount, backCount) << rx2Letters.substr(0, passwordLength - backCount);

    }
    std::cout << "\n";
    
}