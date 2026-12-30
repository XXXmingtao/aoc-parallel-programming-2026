
#include <fstream>
#include <iostream>
#include <regex>
#include <string>

long operate(std::string op, long a, long b) {
    if (op == "+") {
        return a + b;
    }
    if (op == "-") {
        return a - b;
    }

    return 0;
}

int main() {
    std::ifstream file("day11/input.txt");
    std::string line;

    std::regex line_regex(
        R"((\w+)\s*=\s*([+-]?\w+)\s*([+\-*/])\s*([+-]?\w+)(?:\s+if\s+(\w+)\s*([<>])\s*([+-]?\w+))?)");
    long acc = 2026;
    while (std::getline(file, line)) {
        std::smatch m;
        if (std::regex_match(line, m, line_regex)) {
            if (m[5].matched) {
                // std::cout << m[2] << "\n";
                // std::cout << m[3] << "\n";
                // std::cout << m[4] << "\n";
                if (m[6] == '<') {
                    if (acc < std::stol(m[7])) {
                        long var;
                        if (m[2] != "acc") {
                            var = std::stol(m[2]);
                            acc = operate(m[3], var, acc);
                        } else if (m[4] != "acc") {
                            var = std::stol(m[4]);
                            acc = operate(m[3], acc, var);
                        }
                    }
                }

                if (m[6] == '>') {
                    if (acc > std::stol(m[7])) {
                        // get number + acc
                        long var;
                        if (m[2] != "acc") {
                            var = std::stol(m[2]);
                            acc = operate(m[3], var, acc);
                        } else if (m[4] != "acc") {
                            var = std::stol(m[4]);
                            acc = operate(m[3], acc, var);
                        }
                    }
                }

                // std::cout << m[5] << "\n";
                // std::cout << m[6] << "\n";
                // std::cout << m[7] << "\n";
            } else {
                long var;
                if (m[2] != "acc") {
                    var = std::stol(m[2]);
                    acc = operate(m[3], var, acc);
                } else if (m[4] != "acc") {
                    var = std::stol(m[4]);
                    acc = operate(m[3], acc, var);
                }
                // std::cout << m[2] << "\n";
                // std::cout << m[3] << "\n";
                // std::cout << m[4] << "\n";
            }
        }
    }

    std::cout << "result: " << acc << "\n";
}