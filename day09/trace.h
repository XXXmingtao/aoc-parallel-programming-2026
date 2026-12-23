#pragma once

#include <cstddef>
#include <cuda/std/mdspan>
#include <stdexcept>
#include <utility>
#include <vector>

namespace mainboard {

class board;

class trace {
  public:
    int x;
    int y;
    char tile;
    // constructing bidirectional graph
    // for loop for all traces
    // if there is only two available neighbours, add it.
    // if there is connected trace, do DFS with the connected trace,
    // find how many available neighbours it has, if its only one, connect to it,
    // top,down,left,right, if not goto next trace change only . trace (damanged one)
    //
    std::pair<trace*, trace*> connectedTraces{nullptr, nullptr};
    std::vector<trace*> neighbours;
    void findNeighbours(const board& board);
    bool isOutOfBound(const board& b) const;
};

class board {
  public:
    int rows;
    int cols;
    std::vector<trace> traces;
    cuda::std::mdspan<trace, cuda::std::dextents<int, 2>> boardView;
    // const std::vector<std::string> tiles{"|", "-", "F", "7", "L", "J"};
    board(int rows, int cols, std::vector<trace> input)
        : rows(rows), cols(cols), traces(std::move(input)), boardView(traces.data(), rows, cols) {
        if (traces.size() != static_cast<std::size_t>(rows) * cols) {
            throw std::invalid_argument("traces is not fit with the board");
        }
    }

    void setTraceTile(trace& trace, char tile);
    trace* neighbor(const trace& t, int dx, int dy);
    void solve(trace& trace);
};

} // namespace mainboard