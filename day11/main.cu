#include <algorithm>
#include <climits>
#include <cstddef>
#include <fstream>
#include <iostream>
#include <regex>
#include <stdexcept>
#include <string>
#include <vector>

long operate(std::string op, long a, long b) {
    if (op == "+") {
        return a + b;
    }
    if (op == "-") {
        return a - b;
    }

    return 0;
}

struct Row {
    long a;
    long b;
    long highLimit;
    long lowLimit;
};

enum class Update { AddK, KMinus };
enum class Cmp { None, Less, Greater };

struct Instruction {
    Update update;
    long k;
    Cmp cmp = Cmp::None;
    long c = 0; // used when comparator is not none;
};

struct Range {
    long lowLimit = 1;
    long highLimit = 0;
};

Instruction processToInstruction(const std::smatch& message) {
    Instruction instruction;
    long k;
    // find K
    if (message[2] == "acc") {
        k = std::stol(message[4]);
    } else {
        k = std::stol(message[2]);
    }

    instruction.k = k;

    // work out comparator
    if (message[5].matched) {
        if (message[6] == ">") {
            instruction.cmp = Cmp::Greater;
        }

        if (message[6] == "<") {
            instruction.cmp = Cmp::Less;
        }
        instruction.c = std::stol(message[7]);
    }

    // workout if acc + k, acc - k, or k - acc
    if (message[3] == "+") {
        instruction.update = Update::AddK;
    } else {
        instruction.update = Update::KMinus;
    }

    return instruction;
}

bool holds(const Instruction& ins, long acc) {
    switch (ins.cmp) {
    case Cmp::Greater:
        return acc > ins.c;
    case Cmp::Less:
        return acc < ins.c;
    case Cmp::None:
        return true;
    }
    throw std::logic_error("cannot define hold");
}

long update(const Instruction& ins, long acc) {
    switch (ins.update) {
    case Update::AddK:
        return acc + ins.k;
    case Update::KMinus:
        return ins.k - acc;
    }
    throw std::logic_error("unknow update");
}

Range undo(const Instruction& ins, Range r) {
    switch (ins.update) {
    case Update::AddK:
        return Range{r.lowLimit - ins.k, r.highLimit - ins.k};
    case Update::KMinus:
        return Range{ins.k - r.highLimit, ins.k - r.lowLimit};
    }
    throw std::logic_error("unknow undo");
}

Range trueParts(const Instruction& ins, Range r) {
    switch (ins.cmp) {
    case Cmp::Less:
        return Range{r.lowLimit, std::min(r.highLimit, ins.c - 1)};
    case Cmp::Greater:
        return Range{std::max(r.lowLimit, ins.c + 1), r.highLimit};
    case Cmp::None:
        return r;
    }
    throw std::logic_error("unknown cmp");
}

Range falseParts(const Instruction& ins, Range r) {
    switch (ins.cmp) {
    case Cmp::Less:
        return Range{std::max(r.lowLimit, ins.c), r.highLimit};
    case Cmp::Greater:
        return Range{r.lowLimit, std::min(r.highLimit, ins.c)};
    case Cmp::None:
        return Range{1, 0};
    }
    throw std::logic_error("unknown cmp");
}

std::vector<Range> merge(std::vector<Range> ranges) {
    if (ranges.empty()) {
        return ranges;
    }
    std::vector<Range> results;
    std::sort(ranges.begin(), ranges.end(),
              [](const Range& a, const Range& b) { return a.lowLimit < b.lowLimit; });

    results.push_back(ranges[0]);
    for (size_t index = 1; index < ranges.size(); ++index) {
        auto& last = results.back();

        if (ranges[index].lowLimit > last.highLimit + 1) {
            results.push_back(ranges[index]);
        } else if (ranges[index].highLimit > last.highLimit) {
            // touches and overlaps just to extend
            last.highLimit = ranges[index].highLimit;
        }
    }
    return results;
}

long run(const std::vector<Instruction>& program, long acc) {
    long result = acc;
    for (auto& ins : program) {
        if (holds(ins, result)) {
            result = update(ins, result);
        }
    }

    return result;
}

bool isRangeValid(const Range& row) {
    if (row.highLimit < row.lowLimit) {
        return false;
    }
    return true;
}

Row changeAandB(Row row, const std::smatch& m) {
    long k;
    // find K
    if (m[2] == "acc") {
        k = std::stol(m[4]);
    } else {
        k = std::stol(m[2]);
    }

    if (m[3] == "+") {
        row.b += k;
        return row;
    } else {
        if (m[2] == "acc") { // if acc is in-front
            row.b -= k;
        } else {
            row.a = row.a * -1;
            row.b = k - row.b;
        }

        return row;
    }
}

Row processRow(Row row, long c, const std::string& condition) {
    long a = row.a;
    long b = row.b;
    if (condition == "<") {
        if (a == 1) {
            // entry.bound = Row::boundary::high;
            row.highLimit = std::min(row.highLimit, c - b - 1);
        } else if (a == -1) {
            // entry.bound = Row::boundary::low;
            row.lowLimit = std::max(row.lowLimit, b - c + 1);
        }
    }

    if (condition == ">") {
        if (a == 1) {
            // entry.bound = Row::boundary::low;
            row.lowLimit = std::max(row.lowLimit, c - b + 1);
        } else if (a == -1) {
            // entry.bound = Row::boundary::high;
            row.highLimit = std::min(row.highLimit, b - c - 1);
        }
    }
    return row;
}

long part1Eval(long acc, std::string m2, std::string m3, std::string m4) {
    long var;
    if (m2 != "acc") {
        var = std::stol(m2);
        acc = operate(m3, var, acc);
    } else if (m4 != "acc") {
        var = std::stol(m4);
        acc = operate(m3, acc, var);
    }

    return acc;
}

int main() {
    std::ifstream file("day11/input.txt");
    std::string line;

    std::regex line_regex(
        R"((\w+)\s*=\s*([+-]?\w+)\s*([+\-*/])\s*([+-]?\w+)(?:\s+if\s+(\w+)\s*([<>])\s*([+-]?\w+))?)");
    long acc = 415;
    // std::vector<Row> paths;
    std::vector<Instruction> instructions;
    // paths.push_back(Row{1, 0, LONG_MAX, LONG_MIN});
    while (std::getline(file, line)) {
        // std::cout << line << "\n";
        std::smatch m;
        if (std::regex_match(line, m, line_regex)) {
            instructions.push_back(processToInstruction(m));
            // ---------------------------------------------------------------- part 2 first
            // attempt; std::vector<Row> newPath; if (m[5].matched) { // if is existed
            //     for (auto row : paths) {
            //         std::string symbol = m[6];
            //         std::string reversedSymbol = m[6] == ">" ? "<" : ">";
            //         Row curRow = processRow(row, std::stol(m[7]), symbol);
            //         curRow = changeAandB(curRow, m);
            //         if (isRowValid(curRow)) {
            //             newPath.push_back(curRow);
            //         }

            //         Row skipped;
            //         if (reversedSymbol == ">") {
            //             skipped = processRow(row, std::stol(m[7]) - 1, reversedSymbol);
            //         } else if (reversedSymbol == "<") {
            //             skipped = processRow(row, std::stol(m[7]) + 1, reversedSymbol);
            //         }
            //         if (isRowValid(skipped)) {
            //             newPath.push_back(skipped);
            //         }
            //     }
            // } else {
            //     for (auto row : paths) {
            //         newPath.push_back(changeAandB(row, m));
            //     }
            // }
            // paths = newPath;
            // -------------------------------------------------- part 1
            // if (m[5].matched) {
            //     // std::cout << m[2] << "\n";
            //     // std::cout << m[3] << "\n";
            //     // std::cout << m[4] << "\n";
            //     if (m[6] == '<') {
            //         if (acc < std::stol(m[7])) {
            //             acc = part1Eval(acc, m[2], m[3], m[4]);
            //         }
            //     }

            //     if (m[6] == '>') {
            //         if (acc > std::stol(m[7])) {
            //             // get number + acc
            //             acc = part1Eval(acc, m[2], m[3], m[4]);
            //         }
            //     }
            //     // std::cout << m[5] << "\n";
            //     // std::cout << m[6] << "\n";
            //     // std::cout << m[7] << "\n";
            // } else {
            //     acc = part1Eval(acc, m[2], m[3], m[4]);
            //     // std::cout << m[2] << "\n";
            //     // std::cout << m[3] << "\n";
            //     // std::cout << m[4] << "\n";
            // }
        }
    }

    // ---------------------------------------------------------------- part 2 second
    std::vector<Range> candidates{Range{2026, 2026}};
    for (auto it = instructions.rbegin(); it != instructions.rend(); ++it) {
        std::vector<Range> updated;
        for (auto range : candidates) {
            Range ran = trueParts(*it, undo(*it, range));
            Range skipped = falseParts(*it, range);
            if (isRangeValid(ran)) {
                updated.push_back(ran);
            }
            if (isRangeValid(skipped)) {
                updated.push_back(skipped);
            }
        }
        candidates = merge(updated);
        // std::cout << candidates.size() << "\n";
    }

    long size = 0;
    for (auto r : candidates) {
        size += r.highLimit - r.lowLimit + 1;
        // std::cout << r.lowLimit << "->" << r.highLimit << "\n";
    }

    std::cout << "total: " << size << "\n";

    // std::cout << run(instructions, acc) << "\n";
    // std::cout << "result: " << acc << "\n";

    // Row test{1, 0, LONG_MAX, LONG_MIN};
    // test = processRow(test, 460, "<");
    // Row test1{-1, 1538, LONG_MAX, LONG_MIN};
    // test1 = processRow(test1, 1055, "<");
    // Row test2{1, 629, 434, LONG_MIN};
    // test2 = processRow(test2, 2000, ">");
    // Row test3{-1, 1538, LONG_MAX, 460};
    // test3 = processRow(test3, 1055, ">");

    // std::cout << test.highLimit << "\n";
    // std::cout << test1.lowLimit << "\n";

    // std::cout << "test2.lowLimit " << test2.lowLimit << "\n";
    // std::cout << "test2.highLimit " << test2.highLimit << "\n";

    // std::cout << "test3.lowLimit: " << test3.lowLimit << "\n";
    // std::cout << "test3.highLimit " << test3.highLimit << "\n";
    // long itemNumber = 2026;
    // std::vector<long> valids;
    // for (auto p : paths) {
    //     // std::cout << "low: " << p.lowLimit << " high: " << p.highLimit << " a: " << p.a
    //     //           << " b: " << p.b << "\n";
    //     long result;
    //     if (p.a == 1) {
    //         result = itemNumber - p.b;
    //     } else {
    //         result = p.b - itemNumber;
    //     }

    //     if (result >= p.lowLimit && result <= p.highLimit) {
    //         valids.push_back(result);
    //     }
    // }

    // for (long number : valids) {
    //     std::cout << number << "\n";
    // }
    // std::cout << "size: " << valids.size() << "\n";
}