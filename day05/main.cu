#include <algorithm>
#include <fstream>
#include <iostream>
#include <regex>
#include <stdexcept>
#include <string>
#include <vector>

enum class Operation { Divide, Multiply, Append, ReplaceAll, removeRightMost, Octal };

struct fancy_microwave_core {
    Operation operation;
    int replacable;
    int factor;

    __host__ __device__ fancy_microwave_core(Operation operation, int replacable, int factor)
        : operation(operation), replacable(replacable), factor(factor) {}

    __host__ __device__ int operator*(int input) const { return input * factor; }

    // override all relative operators and assign it GPU method
    __host__ __device__ int append(int input) const {
        if (input == 0) {
            return factor;
        } else {
            return input * 10 + factor;
        }
    }

    __host__ __device__ int replaceAll(int input) const {
        if (input == 0) {
            return factor;
        } else {
            int number = input;
            int place = 1;
            int result = 0;
            // pure math way to convert all selected number to target
            while (number > 0) {
                int digit = number % 10; // Get the last digit
                if (digit == replacable) {
                    digit = factor; // switch to target
                }
                result += digit * place; // adding this digit to its own place
                place *= 10;             // increment the place number
                number /= 10;            // move to next place
            }
            return result;
        }
    }

    __host__ __device__ int Octal(int input) const {
        int number = input;
        int octal = 0;
        int place = 1;
        while (number > 0) {
            int reminder = number % 8;

            octal += reminder * place;
            place *= 10;

            number /= 8;
        }

        return octal;
    }

    __host__ __device__ int removeRightMost(int input) const {
        if (input == 0) {
            return 0;
        } else {
            return input / 10;
        }
    }

    __host__ __device__ int operator()(int input) const {
        switch (operation) {
        case Operation::Multiply:
            return input * factor;
        case Operation::Divide:
            return input / factor;
        case Operation::Append:
            return append(input);
        case Operation::ReplaceAll:
            return replaceAll(input);
        case Operation::removeRightMost:
            return removeRightMost(input);
        case Operation::Octal:
            return Octal(input);
        }

        return 0;
    }
};

fancy_microwave_core parseOperation(std::string& command) {
    // regex constant
    std::regex alpha_regex{R"(^\[([a-zA-Z]+)\]$)"};
    std::regex number_regex{R"(^\[\d+\]$)"};
    std::regex operation_regex{R"(\*|/|->)"};
    std::smatch matches;

    if (std::regex_search(command, operation_regex)) {

        if (command[1] == '*') {
            return fancy_microwave_core(Operation::Multiply, 0, command[2] - '0');
        } else if (command[1] == '/') {
            return fancy_microwave_core(Operation::Divide, 0, command[2] - '0');
        } else {
            return fancy_microwave_core(Operation::ReplaceAll, command[1] - '0', command[4] - '0');
        }
    }

    if (std::regex_match(command, matches, number_regex)) {
        // std::cout << command[1] << '\n';
        return fancy_microwave_core(Operation::Append, 0, command[1] - '0');
    }

    if (std::regex_match(command, matches, alpha_regex)) {
        if (matches[1] == "oct") {
            return fancy_microwave_core(Operation::Octal, 0, 0);
        } else {
            return fancy_microwave_core(Operation::removeRightMost, 0, 0);
        }
    }

    throw std::invalid_argument("operation not added: " + command);
}

void find3combination(std::vector<std::vector<std::string>>& listToAdd,
                      std::vector<std::string> buttons, std::vector<std::string> currentCombo,
                      unsigned int max_length) {
    if (currentCombo.size() == max_length) {
        listToAdd.push_back(currentCombo);
        return;
    } // end case

    for (unsigned int i = 0; i < buttons.size(); i++) {
        currentCombo.push_back(buttons[i]);
        find3combination(listToAdd, buttons, currentCombo, max_length);
        // backtrack
        currentCombo.pop_back();
    }
}

int main() {
    std::ifstream file("day05/input.txt");
    std::string line;
    std::vector<std::string> buttons;
    while (std::getline(file, line, ' ')) {
        buttons.push_back(line);
    }

    std::vector<std::string> combo;
    std::vector<std::vector<std::string>> combinations{};
    std::vector<std::vector<std::string>>* combinations_ptr = &combinations;

    // for (unsigned int i = 1; i <= buttons.size(); i++) {
    //     find3combination(*combinations_ptr, buttons, combo, i);
    // }

    std::vector<int> numberHaveSeen;
    int totalResult = 0;
    for (auto it = combinations_ptr->begin(); it < combinations_ptr->end(); it++) {
        int number = 0;
        for (unsigned int i = 0; i < it->size(); i++) {
            // std::cout << it->at(i) << ' ';
            auto op = parseOperation(it->at(i));
            // int last_step = number;
            if (std::abs(op(number)) / 10000 == 0) {
                number = op(number);
            }
        }
        if (std::find(numberHaveSeen.begin(), numberHaveSeen.end(), number) ==
            numberHaveSeen.end()) {
            totalResult += number;
            numberHaveSeen.push_back(number);
        }
        // std::cout << number;
        // std::cout << '\n';
    }

    // int number = 101;
    // auto op = parseOperation(buttons[8]);
    std::cout << "results: " << totalResult << '\n';
}