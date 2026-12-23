#include "trace.h"
#include <cstddef>
#include <fstream>
#include <iostream>
#include <string>
#include <utility>
#include <vector>

// trace
bool mainboard::trace::isOutOfBound(const board& b) const {
    return x < 0 || x >= b.cols || y < 0 || y >= b.rows;
}

bool isMatch(const std::pair<mainboard::trace*, mainboard::trace*> a,
             std::pair<mainboard::trace*, mainboard::trace*> b) {
    return a == b || (a.first == b.second && a.second == b.first); // unordered
}

void mainboard::board::solve(trace& trace) {
    if (trace.connectedTraces.first == nullptr || trace.connectedTraces.second == nullptr) {
        return;
    }

    auto* up = neighbor(trace, -1, 0);
    auto* down = neighbor(trace, 1, 0);
    auto* left = neighbor(trace, 0, -1);
    auto* right = neighbor(trace, 0, 1);

    auto connects = [&](mainboard::trace* traceA, mainboard::trace* traceB) {
        return isMatch(trace.connectedTraces,
                       std::pair<mainboard::trace*, mainboard::trace*>{traceA, traceB});
    };

    if (connects(down, right))
        trace.tile = 'F';
    else if (connects(down, left))
        trace.tile = '7';
    else if (connects(up, right))
        trace.tile = 'L';
    else if (connects(up, left))
        trace.tile = 'J';
    else if (connects(up, down))
        trace.tile = '|';
    else if (connects(left, right))
        trace.tile = '-';
}

// board method
void mainboard::board::setTraceTile(trace& t, char tile) {
    t.tile = tile;
}

mainboard::trace* mainboard::board::neighbor(const trace& t, int dx, int dy) {
    int nx = t.x + dx;
    int ny = t.y + dy;
    if (nx < 0 || nx >= rows || ny < 0 || ny >= cols)
        return nullptr;
    return &boardView(nx, ny);
}

std::string toString(cuda::std::mdspan<mainboard::trace, cuda::std::dextents<int, 2>> m) {
    std::string s;
    for (int i = 0; i < m.extent(0); ++i) {
        for (int j = 0; j < m.extent(1); ++j)
            s += m(i, j).tile;
        s += '\n';
    }
    return s;
}

void mainboard::trace::findNeighbours(const board& board) {
    neighbours.clear();
    // add top/left/bottom/right
    if (x > 0) {
        this->neighbours.push_back(&board.boardView(x - 1, y));
    }

    if (y > 0) {
        this->neighbours.push_back(&board.boardView(x, y - 1));
    }

    if (x + 1 < board.rows) {
        this->neighbours.push_back(&board.boardView(x + 1, y));
    }

    if (y + 1 < board.cols) {
        this->neighbours.push_back(&board.boardView(x, y + 1));
    }
}

int main() {
    std::ifstream file("day09/input.txt");
    std::string line;
    std::vector<mainboard::trace> traces;
    int rows = 0;
    int cols = 0;
    // take input
    while (std::getline(file, line)) {
        cols = line.size();
        for (size_t colIndex = 0; colIndex < line.size(); ++colIndex) {
            mainboard::trace trace;
            trace.y = colIndex;
            trace.x = rows;
            trace.tile = line[colIndex];
            traces.push_back(trace);
        }
        ++rows;
    }

    // initialized board
    mainboard::board board(rows, cols, traces);

    // generating all neighbours and init connected traces
    for (mainboard::trace& t : board.traces) {
        t.findNeighbours(board);
        // std::cout << "neighbours: " << t.neighbours.size() << "\n";
        // for (mainboard::trace* ptr : t.neighbours) {
        //     std::cout << ptr->x << ',' << ptr->y << ' ';
        // }
        // std::cout << "\n";
        if (t.neighbours.size() == 2) {
            t.connectedTraces.first = t.neighbours[0];
            t.connectedTraces.second = t.neighbours[1];
        }
    }

    for (mainboard::trace& t : board.traces) {
        board.solve(t);
    }
    std::cout << toString(board.boardView) << "\n";
}