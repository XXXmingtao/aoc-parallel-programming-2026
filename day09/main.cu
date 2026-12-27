#include "trace.h"
#include <algorithm>
#include <cstddef>
#include <fstream>
#include <iostream>
#include <map>
#include <string>
#include <utility>
#include <vector>

bool isMatch(const std::pair<mainboard::trace*, mainboard::trace*> a,
             std::pair<mainboard::trace*, mainboard::trace*> b) {
    return a == b || (a.first == b.second && a.second == b.first); // unordered
}

bool mainboard::trace::isConnectedTo(const trace* other) const {
    return connectedTraces.first == other || connectedTraces.second == other;
}

bool mainboard::trace::addConnections(trace* other) {
    if (isConnectedTo(other)) {
        return true;
    }

    // put into vacant spot
    if (connectedTraces.first == nullptr) {
        connectedTraces.first = other;
        return true;
    }

    if (connectedTraces.second == nullptr) {
        connectedTraces.second = other;
        return true;
    }
    return false;
}

bool mainboard::trace::connect(trace& other) {
    if (isConnectedTo(&other)) {
        return true;
    }

    if (connectedTraces.second != nullptr || other.connectedTraces.second != nullptr) {
        return false;
    }

    addConnections(&other);
    other.addConnections(this);
    return true;
}

void mainboard::trace::disconnect(trace& other) {
    // remove a->b
    if (connectedTraces.first == &other) {
        connectedTraces.first = nullptr;
    }
    if (connectedTraces.second == &other) {
        connectedTraces.second = nullptr;
    }

    // remove b->a
    if (other.connectedTraces.first == this) {
        other.connectedTraces.first = nullptr;
    }
    if (other.connectedTraces.second == this) {
        other.connectedTraces.second = nullptr;
    }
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

int mainboard::trace::connectionCount() const {
    return (connectedTraces.first != nullptr) + (connectedTraces.second != nullptr);
}

std::vector<mainboard::trace*> mainboard::trace::findConnectableNeighbours() const {
    std::vector<mainboard::trace*> connectable;
    for (mainboard::trace* t : neighbours) {
        if (t->connectionCount() < 2 && !isConnectedTo(t) && t->tile != '#') {
            connectable.push_back(t);
        }
    }

    return connectable;
}

// board method
mainboard::trace* mainboard::board::neighbor(const trace& t, int dx, int dy) {
    int nx = t.x + dx;
    int ny = t.y + dy;
    if (nx < 0 || nx >= rows || ny < 0 || ny >= cols)
        return nullptr;
    return &boardView(nx, ny);
}

bool mainboard::board::link(trace& a, trace& b) {
    // push this pair to history
    if (a.isConnectedTo(&b))
        return true;
    if (a.connectionCount() == 2 || b.connectionCount() == 2)
        return false;
    if (closesSmallLoop(a, b))
        return false;

    a.connect(b);
    history.push_back(std::make_pair(&a, &b));
    return true;
}

void mainboard::board::undoTill(size_t size) {
    while (history.size() > size) {
        history.back().first->disconnect(*history.back().second);
        history.pop_back();
    }
}

bool mainboard::board::contradiction() const {
    for (const mainboard::trace& t : traces) {
        size_t missing = 2 - t.connectionCount();
        if (t.tile != '#' && openNeighbours(t).size() < missing) {
            return true;
        }
    }

    return false;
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

bool mainboard::board::dfs(trace& trace) {
    // base case
    size_t missingConnects = 2 - trace.connectionCount();
    if (missingConnects == 0)
        return false;

    if (trace.tile == '#')
        return false;

    auto options = openNeighbours(trace);
    if (options.size() != missingConnects)
        return false;

    for (mainboard::trace* t : options) {
        link(trace, *t);
    }

    if (trace.connectedTraces.first) {
        dfs(*trace.connectedTraces.first);
    }
    if (trace.connectedTraces.second) {
        dfs(*trace.connectedTraces.second);
    }
    return true;
}

void mainboard::board::propogate() {
    bool changed = true;
    while (changed) {
        changed = false;
        for (mainboard::trace& t : traces) {
            if (dfs(t)) {
                changed = true;
            }
        }
    }
}

bool mainboard::board::isSingleLoop() {
    // std::vector<trace*> visited;
    // size_t total = 0;
    // for (trace& t : traces) {
    //     if (t.tile != '#') {
    //         total += 1;
    //     }
    // }

    // travel(boardView(0, 0), visited);

    // return visited.size() == total;
    trace* start = nullptr;
    size_t total = 0;
    for (trace& t : traces) {
        if (t.tile == '#')
            continue;
        if (start == nullptr)
            start = &t;
        total++;
    }

    if (start == nullptr)
        return false;

    trace* prev = nullptr;
    trace* current = start;
    size_t count = 0;

    do {
        auto [a, b] = current->connectedTraces;
        trace* next = a != prev ? a : b;
        prev = current;
        current = next;
        count++;
    } while (current != start);

    return count == total;
}

void mainboard::board::travel(trace& t, std::vector<trace*>& visited) {
    visited.push_back(&t);
    if (std::find(visited.begin(), visited.end(), t.connectedTraces.first) == visited.end()) {
        travel(*t.connectedTraces.first, visited);
    }
    if (std::find(visited.begin(), visited.end(), t.connectedTraces.second) == visited.end()) {
        travel(*t.connectedTraces.second, visited);
    }
}

bool mainboard::board::search() {

    propogate();
    if (contradiction()) {
        return false;
    }

    trace* target = nullptr;
    for (trace& trace : traces) {
        if (trace.connectionCount() < 2 && trace.tile != '#') {
            target = &trace;
            break;
        }
    }

    if (target == nullptr) {
        bool ok = isSingleLoop();
        return ok;
    }

    int historySize = history.size();
    for (trace* neighbour : openNeighbours(*target)) {
        link(*neighbour, *target);
        if (search()) {
            return true;
        }
        undoTill(historySize);
    }
    return false;
}

// Claude suggested method (find closed small loop when find available neighbours and initial
// connects)
bool mainboard::board::closesSmallLoop(const trace& a, const trace& b) const {
    const trace* prev = nullptr;
    const trace* cur = &a;
    size_t count = 1;
    while (true) {
        auto [f, s] = cur->connectedTraces;
        const trace* next = nullptr;
        if (f != nullptr && f != prev)
            next = f;
        else if (s != nullptr && s != prev)
            next = s;
        if (next == nullptr)
            break;
        prev = cur;
        cur = next;
        count++;
    }
    return cur == &b && count < totalPipes;
}

std::vector<mainboard::trace*> mainboard::board::openNeighbours(const trace& t) const {
    std::vector<trace*> result;
    if (t.connectionCount() == 2)
        return result;
    for (trace* n : t.findConnectableNeighbours())
        if (!closesSmallLoop(t, *n))
            result.push_back(n);
    return result;
}

std::map<char, int> computeLookup{{'|', 2}, {'-', 3}, {'F', 5}, {'7', 7}, {'L', 11}, {'J', 13}};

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
        if (t.tile == 'F') {
            t.connect(board.boardView(t.x + 1, t.y));
            t.connect(board.boardView(t.x, t.y + 1));
        } else if (t.tile == '7') {
            t.connect(board.boardView(t.x, t.y - 1));
            t.connect(board.boardView(t.x + 1, t.y));
        } else if (t.tile == 'L') {
            t.connect(board.boardView(t.x - 1, t.y));
            t.connect(board.boardView(t.x, t.y + 1));
        } else if (t.tile == 'J') {
            t.connect(board.boardView(t.x - 1, t.y));
            t.connect(board.boardView(t.x, t.y - 1));
        } else if (t.tile == '|') {
            t.connect(board.boardView(t.x + 1, t.y));
            t.connect(board.boardView(t.x - 1, t.y));
        } else if (t.tile == '-') {
            t.connect(board.boardView(t.x, t.y - 1));
            t.connect(board.boardView(t.x, t.y + 1));
        }

        // find damanged '.', other character would be connected afterwards.
        t.findNeighbours(board);
        // std::cout << "neighbours: " << t.neighbours.size() << "\n";
        // for (mainboard::trace* ptr : t.neighbours) {
        //     std::cout << ptr->x << ',' << ptr->y << ' ';
        // }
        // std::cout << "\n";

        // constructing initial graph
        // if (t.neighbours.size() == 2) {
        //     t.connect(*(t.neighbours[0]));
        //     t.connect(*(t.neighbours[1]));
        // }
    }

    for (const mainboard::trace& t : board.traces)
        if (t.tile != '#')
            board.totalPipes++;

    board.search();

    long total = 0;
    for (mainboard::trace& t : board.traces) {
        board.solve(t);

        if (std::string_view{"F7LJ|-"}.find(t.tile) != std::string::npos) {
            long computeTime = 1 + t.x + (t.y * 1000);
            if (computeTime < 0) {
                std::cout << t.x << ',' << t.y << "\n";
            }
            total += computeLookup[t.tile] * computeTime;
        }
    }

    std::cout << toString(board.boardView) << "\n";
    std::cout << "compute time: " << total << "\n";
}