#include <fstream>
#include <iostream>
#include <regex>
#include <stdexcept>
#include <string>
#include <vector>

enum class Operation { Divide, Multiply, Append, ReplaceAll, removeRightMost, Octal };

Operation parseOperation(std::string& command) {
    // regex constant
    std::regex alpha_regex{R"(^[a-zA-Z]+$)"};
    std::regex number_regex{R"(^\d+$)"};
    std::regex operation_regex{R"(\*|/|->)"};
    std::smatch match;

    if (std::regex_search(command, operation_regex)) {

        if (command[1] == '*') {
            return Operation::Multiply;
        } else if (command[1] == '/') {
            return Operation::Divide;
        } else {
            return Operation::ReplaceAll;
        }
    }

    if (std::regex_search(command, match, number_regex)) {
        return Operation::Append;
    }

    throw std::invalid_argument("operation not added: " + command);
}

struct fancy_microwave_core {
    Operation operation;
    int replacable;
    int factor;

    __host__ __device__ fancy_microwave_core(Operation operation, int replacable, int factor)
        : operation(operation), replacable(replacable), factor(factor) {}

    __host__ __device__ int operator*(int input) const { return input * factor; }

    // override all relative operators and assign it GPU method
    __host__ __device__ int operator+(int input) const {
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
        return 0;
    }

    __host__ __device__ int Octal(int input) const {
        // convert the number into binary first
        int number = input;
        int result = 0;
        // convert to binary number
        while (number > 0) {
            int n = number / 2;
            int reminder = number % n;
            result = (result << 1) | reminder;
            number = n;
        }

        // do Octal step
        return 0;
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
            return input + factor;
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

int main() {
    std::ifstream file("day05/input.txt");
    std::string line;
    std::vector<std::string> buttons;
    while (std::getline(file, line, ' ')) {
        buttons.push_back(line);
    }

    // for (auto& button : buttons) {
    //     if(parseOperation(button) == Operation::Multiply){

    //     }
    // }

    auto op = parseOperation(buttons[0]);
    int number = 12;
    fancy_microwave_core actOp(op, 1, 9);

    std::cout << "results: " << actOp(number) << '\n';
}