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
    bool connect(trace& other);
    void disconnect(trace& other);
    bool isConnectedTo(const trace* other) const;
    bool addConnections(trace* trace);
    std::vector<trace*> findConnectableNeighbours() const;
    int connectionCount() const;
};

class board {
  public:
    int rows;
    int cols;
    std::vector<trace> traces;
    std::vector<std::pair<trace*, trace*>> history;
    size_t totalPipes = 0;
    cuda::std::mdspan<trace, cuda::std::dextents<int, 2>> boardView;
    // const std::vector<std::string> tiles{"|", "-", "F", "7", "L", "J"};
    board(int rows, int cols, std::vector<trace> input)
        : rows(rows), cols(cols), traces(std::move(input)), boardView(traces.data(), rows, cols) {
        if (traces.size() != static_cast<std::size_t>(rows) * cols) {
            throw std::invalid_argument("traces is not fit with the board");
        }
    }

    trace* neighbor(const trace& t, int dx, int dy);
    void solve(trace& trace);
    bool dfs(trace& trace);
    bool link(trace& a, trace& b);
    void undoTill(size_t size);
    bool contradiction() const;
    void propogate();
    bool search();
    bool isSingleLoop();
    bool closesSmallLoop(const trace& a, const trace& b) const;
    std::vector<trace*> openNeighbours(const trace& t) const;
    void travel(trace& t, std::vector<trace*>& visited);
};

} // namespace mainboard