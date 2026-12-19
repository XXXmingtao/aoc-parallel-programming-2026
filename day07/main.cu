#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <map>
#include <ostream>
#include <regex>
#include <sstream>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

struct item {
    std::string itemName;
    int x = -1;
    int y = -1;

    item() = default;
    __host__ item(std::string itemName, int x, int y) : itemName(itemName), x(x), y(y) {}
};

struct linearExpression {
    // c1*x1 + c2*x2 + ... + constant
    std::map<std::string, double> coefficients;
    double constant = 0.0;

    // taking another linear to add
    linearExpression& operator+=(const linearExpression& target) {
        for (const auto& [variable, coef] : target.coefficients) {
            coefficients[variable] += coef;
        }

        constant += target.constant;
        clean();
        return *this;
    }

    // taking another linear to multiply
    linearExpression& operator*=(double val) {
        for (auto& [variable, coef] : coefficients) {
            coef *= val;
        }

        constant *= val;
        clean();
        return *this;
    }

    linearExpression& operator-=(const linearExpression& target) {
        for (const auto& [variable, coef] : target.coefficients) {
            coefficients[variable] -= coef;
        }

        constant -= target.constant;
        clean();
        return *this;
    }

    double evaluate(const std::map<std::string, double>& vals) const {
        double result = constant;
        for (const auto& [variable, coef] : coefficients) {
            result += coef * vals.at(variable);
        }

        return result;
    }

    linearExpression substitute(const std::string& name,
                                const linearExpression& replaceable) const {
        // didn't find name in coefficients, return itself with no replacement
        auto it = coefficients.find(name);
        if (it == coefficients.end()) {
            return *this;
        }
        // copy of self
        linearExpression replaced = *this;
        double varConstant = it->second;
        replaced.coefficients.erase(name);
        replaced += replaceable * varConstant;
        return replaced;
    }

    void clean() {
        for (auto it = coefficients.begin(); it != coefficients.end();) {
            if (std::fabs(it->second) < 1e-12) {
                it = coefficients.erase(it);
            } else {
                ++it;
            }
        }
    }

    friend linearExpression operator+(linearExpression a, const linearExpression& b) {
        a += b;
        return a;
    }

    friend linearExpression operator-(linearExpression a, const linearExpression& b) {
        a -= b;
        return a;
    }

    friend linearExpression operator*(linearExpression a, double val) {
        a *= val;
        return a;
    }
};

struct action {
    std::string actionName;
    item* mainItem;
    int stepX;
    int stepY;
    std::vector<item*> referenceItems;
    int unknowAddress = 123;
    int success = 888;

    // constructor
    action(std::string actionName, item* mainItem, int stepX, int stepY,
           std::vector<item*> referenceItems)
        : actionName(actionName), mainItem(mainItem), stepX(stepX), stepY(stepY) {
        for (item* ptr : referenceItems) {
            this->referenceItems.push_back(ptr);
        }
    }

    linearExpression getLinearExprOf(char xOry) {
        linearExpression Linear{};
        int val = xOry == 'x' ? stepX : stepY;

        if (actionName.find("at") != std::string::npos) {
            Linear.constant = val;
        } else if (actionName.find("from") != std::string::npos) {
            Linear.coefficients[referenceItems[0]->itemName + xOry] = 1;
            Linear.constant += val;
        } else if (actionName.find("between") != std::string::npos) {
            Linear.coefficients[referenceItems[0]->itemName + xOry] = 0.5;
            Linear.coefficients[referenceItems[1]->itemName + xOry] = 0.5;
        }
        return Linear;
    }

    linearExpression getEquationof(char xOry) {
        linearExpression left;
        left.coefficients[mainItem->itemName + xOry] = 1;
        return left - getLinearExprOf(xOry);
    }

    int process() {

        // process isAt
        if (actionName.find("at") != std::string::npos) {
            mainItem->x = stepX;
            mainItem->y = stepY;
            return success;
        }

        // process isFrom
        if (actionName.find("from") != std::string::npos) {
            if (referenceItems[0]->x == -1 || referenceItems[0]->y == -1) {
                return unknowAddress; // unknow reference address, push to the queue
            }
            isFrom(*mainItem, *referenceItems[0], stepX, stepY);
            return success;
        }

        // process isBetween
        if (actionName.find("between") != std::string::npos) {
            if (referenceItems[0]->x == -1 || referenceItems[0]->y == -1 ||
                referenceItems[1]->x == -1 || referenceItems[1]->y == -1) {
                return unknowAddress; // unknow reference address, push to the queue
            }
            isBetween(*mainItem, *referenceItems[0], *referenceItems[1]);
            return success;
        }

        return -1; // not found any actions
    }

    void isFrom(item& mainObject, item& referenceObject, int stepX, int stepY) {
        mainObject.x = 0;
        mainObject.y = 0;
        mainObject.x += referenceObject.x + stepX;
        mainObject.y += referenceObject.y + stepY;
    }

    void isBetween(item& mainObject, item& referenceObject, item& referenceObject2) {
        mainObject.x = 0;
        mainObject.y = 0;
        mainObject.x += referenceObject.x + (referenceObject2.x - referenceObject.x) / 2;
        mainObject.y += referenceObject.y + (referenceObject2.y - referenceObject.y) / 2;
    }
};

std::vector<std::string> extractInfo(std::string input) {
    std::vector<std::string> tokens;
    std::string token;
    std::stringstream split(input);

    while (std::getline(split, token, ' ')) {
        tokens.push_back(token);
    }

    // for (std::string token : tokens) {
    //     std::cout << token << '|';
    // }

    return tokens;
}

std::vector<std::vector<double>> buildMatrix(const std::vector<linearExpression>& eqs,
                                             const std::vector<std::string>& variables,
                                             const std::map<std::string, int>& columnOf) {
    std::vector<std::vector<double>> matrix(eqs.size(),
                                            std::vector<double>(variables.size() + 1, 0.0));

    for (size_t i = 0; i < eqs.size(); ++i) {
        for (const auto& [var, coef] : eqs[i].coefficients) {
            matrix[i][columnOf.at(var)] = coef;
        }
        matrix[i][variables.size()] = -eqs[i].constant;
    }

    return matrix;
}

struct LinearSystem {
    std::vector<std::vector<double>> matrix;
    std::vector<std::string> variables;
    std::map<std::string, int> columnOf;
};

LinearSystem buildSystem(const std::vector<linearExpression>& eqs) {
    LinearSystem linearSys;

    for (const auto& equation : eqs) {
        for (const auto& [var, coef] : equation.coefficients) {
            if (linearSys.columnOf.find(var) == linearSys.columnOf.end()) {
                linearSys.columnOf[var] = linearSys.variables.size();
                linearSys.variables.push_back(var);
            }
        }
    }

    linearSys.matrix = buildMatrix(eqs, linearSys.variables, linearSys.columnOf);
    return linearSys;
}

std::vector<int> eliminate(std::vector<std::vector<double>>& matrixA) {
    const double EPS = 1e-9;
    int rowCount = matrixA.size();
    int variableSize = matrixA[0].size() - 1;
    std::vector<int> pivotCols;
    int equationIndex = 0;

    for (int variableIndex = 0; variableIndex < variableSize && equationIndex < rowCount;
         ++variableIndex) {

        int bestEqIndex = equationIndex;
        // find the best coef for current row
        for (int i = equationIndex; i < rowCount; ++i) {
            if (std::fabs(matrixA[i][variableIndex]) >
                std::fabs(matrixA[bestEqIndex][variableIndex])) {
                bestEqIndex = i;
            }
        }

        if (std::fabs(matrixA[bestEqIndex][variableIndex]) < EPS) {
            continue;
        }

        // O(1) - changes where the inner vector pointer point to
        std::swap(matrixA[equationIndex], matrixA[bestEqIndex]);

        double currentMaxCoef = matrixA[equationIndex][variableIndex];
        // make best coef variable down to coef = 1
        for (int k = 0; k <= variableSize; ++k) {
            matrixA[equationIndex][k] /= currentMaxCoef;
        }

        for (int i = 0; i < rowCount; ++i) {
            if (i == equationIndex) {
                continue; // don't operate itself
            }
            // find the factor of row i for this variable
            double factor = matrixA[i][variableIndex];
            if (std::fabs(factor) < EPS)
                continue;
            for (int k = 0; k <= variableSize; ++k) {
                matrixA[i][k] -= factor * matrixA[equationIndex][k];
            }
        }

        pivotCols.push_back(variableIndex);
        ++equationIndex;
    }

    return pivotCols;
}

struct Solution {
    enum class Status { Unique, Partial, NoSolution };
    Status status;
    std::map<std::string, double> values;
    std::vector<std::string> freeVars;

    friend std::ostream& operator<<(std::ostream& os, Status flag){
        switch (flag) {
            case Solution::Status::Unique: return os << "Unique";
            case Solution::Status::Partial: return os << "Patrial";
            default: return os << "NoSolution";
        }
    }
};

Solution processSolution(const std::vector<std::vector<double>>& matrix,
                         const std::vector<int>& pivotCols,
                         const std::vector<std::string>& variables) {
    int rowCount = matrix.size();
    int variableCount = variables.size(); // plus the constant
    int k = pivotCols.size();
    Solution solution;
    for (int row = k; row < rowCount; ++row) {
        if (std::fabs(matrix[row][variableCount]) > 1e-9) {
            solution.status = Solution::Status::NoSolution;
            return solution;
        }
    }
    std::vector<bool> isPivot(variables.size(), false);
    for (int c : pivotCols)
        isPivot[c] = true;
    for (int i = 0; i < variableCount; ++i) {
        if (!isPivot[i]) {
            solution.freeVars.push_back(variables[i]);
        }
    }

    for (int row = 0; row < k; ++row) {
        bool failed = false;
        for (int col = 0; col < variableCount; ++col) {

            if (!isPivot[col] && std::fabs(matrix[row][col]) > 1e-9) {
                failed = true;
                break;
            }
        }

        if (!failed) {
            solution.values[variables[pivotCols[row]]] = matrix[row][variableCount];
        }
    }

    if (solution.freeVars.size() > 0) {
        solution.status = Solution::Status::Partial;
    } else {
        solution.status = Solution::Status::Unique;
    }

    return solution;
}

int main() {
    std::ifstream file("day07/input.txt");
    std::string line;
    std::regex coordinate_regex{R"(([+-]?\d+),([+-]?\d+))"};
    std::regex capital_alpha_regex{R"([A-Z]+)"};
    std::regex action_regex{R"(\b(at|from|between)\b)"};
    std::vector<std::unique_ptr<action>> unfinishedActions;
    std::unordered_map<std::string, std::unique_ptr<action>> actionMap;
    std::unordered_map<std::string, item> itemMap;
    std::vector<item*> itemList;

    while (std::getline(file, line)) {
        std::vector<std::string> info = extractInfo(line);
        std::smatch message;
        std::pair<int, int> x_y;
        std::string actionName;
        std::vector<item*> currentItems;

        for (std::string token : info) {
            if (std::regex_match(token, message, coordinate_regex)) {
                x_y.first = std::stoi(message[1]);
                x_y.second = std::stoi(message[2]);
            }

            if (std::regex_match(token, message, capital_alpha_regex)) {
                std::string itemName = message[0];
                auto [it, inserted] = itemMap.try_emplace(itemName, itemName, -1, -1);
                item* itemPtr = &it->second;
                if (inserted) {
                    itemList.push_back(itemPtr);
                }
                currentItems.push_back(itemPtr);
            }

            if (std::regex_match(token, message, action_regex)) {
                actionName = message[0];
            }
        }

        unfinishedActions.push_back(std::make_unique<action>(
            actionName, currentItems[0], x_y.first, x_y.second,
            std::vector<item*>(currentItems.begin() + 1, currentItems.end())));
    }

    // part 1
    // while ((itemMap["SHOVEL"].x == -1 || itemMap["SHOVEL"].y == -1)) {
    //     for (auto actIt = unfinishedActions.begin(); actIt != unfinishedActions.end();) {
    //         // std::cout << (*actIt)->actionName << "\n";
    //         int result = (*actIt)->process();
    //         std::cout << unfinishedActions.size() << "\n";
    //         if (result == 888) { // success
    //             actIt = unfinishedActions.erase(actIt);
    //         } else {
    //             actIt++;
    //         }
    //     }
    // }

    // part 2
    std::vector<linearExpression> equations;
    for (const auto& act : unfinishedActions) {
        linearExpression a = act->getEquationof('x'); // switch to y get a y solution
        equations.push_back(a);
        // std::cout << act->mainItem->itemName+'y' << " = ";
        // for (const auto& [name, c] : a.coefficients) {
        //     std::cout << c << "*" << name << " + ";
        // }
        // std::cout << a.constant;
        // std::cout << '\n';
    }

    LinearSystem linearSys = buildSystem(equations);
    std::vector<int> pivots = eliminate(linearSys.matrix);
    // for (size_t j = 0; j < linearSys.variables.size(); ++j) {
    //     std::cout << linearSys.variables.at(j) << " ";
    // }
    // std::cout << "constant";
    // std::cout << '\n';
    // for (size_t i = 0; i < linearSys.matrix.size(); ++i) {
    //     // std::cout << "equation " << i << " : ";
    //     for (size_t j = 0; j < linearSys.matrix[i].size(); ++j) {
    //         if (j < linearSys.variables.size()) {
    //             std::cout << linearSys.matrix[i][j] << " ";
    //         } else {
    //             std::cout << linearSys.matrix[i][j] << '\n';
    //         }
    //     }
    // }

    Solution finalSolution = processSolution(linearSys.matrix, pivots, linearSys.variables);

    for (auto it = finalSolution.values.begin(); it != finalSolution.values.end(); ++it){
        std::cout << it->first << " : " << it->second << "\n";
    }

    std::cout << "Xx: "<< finalSolution.values["Xx"] << "\n";
    std::cout << finalSolution.status;
}