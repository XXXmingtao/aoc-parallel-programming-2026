#pragma once

#include <string>
#include <vector>

namespace mainboard {

class trace {
  public:
    int x;
    int y;
    std::string tile;
    std::vector<trace> traceNeighbors;
    std::vector<trace> connectedTraces;
};

class board {
  public:
    int rowSize;
    int colSize;
    bool isTraceOutOfBound(const trace& trace);
    std::vector<char> fixableOption(trace& trace);
};

} // namespace mainboard