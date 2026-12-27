#include "maze.h"
#include <algorithm>
#include <cstddef>
#include <deque>
#include <fstream>
#include <iostream>
#include <string>
#include <vector>

std::vector<const maze::coordinate*> maze::maze::neighbours(const coordinate* current) const {
    std::vector<const coordinate*> neighbours;

    // add top/left/bottom/right
    if (current->x > 0) {
        neighbours.push_back(&mazeView(current->x - 1, current->y));
    }

    if (current->y > 0) {
        neighbours.push_back(&mazeView(current->x, current->y - 1));
    }

    if (current->x + 1 < rows) {
        neighbours.push_back(&mazeView(current->x + 1, current->y));
    }

    if (current->y + 1 < cols) {
        neighbours.push_back(&mazeView(current->x, current->y + 1));
    }

    return neighbours;
}

const maze::coordinate*
maze::maze::bfs_shortest(int x, int y,
                         std::unordered_map<const coordinate*, const coordinate*>& parents) {
    // create q
    std::deque<const coordinate*> queue({&mazeView(x, y)});
    parents[&mazeView(x, y)] = nullptr;

    while (!queue.empty()) {
        auto item = queue.front();
        queue.pop_front();

        if (item->tile == 'S') {
            return item;
        }

        for (const coordinate* coord : neighbours(item)) {
            bool notSeen = parents.find(coord) == parents.end();
            if (coord->tile != '#' && notSeen) {
                parents[coord] = item;
                queue.push_back(coord);
            }
        }
    }

    return nullptr;
}

int main() {
    std::ifstream file("day10/input.txt");
    std::string line;
    std::vector<maze::coordinate> coordinates;
    int rows = 0;
    int cols = 0;

    std::vector<maze::coordinate> robots;

    while (std::getline(file, line)) {
        cols = line.size();

        for (size_t col = 0; col < line.size(); ++col) {
            maze::coordinate coordinate(rows, col, line[col]);
            coordinates.push_back(coordinate);

            // find all robots pointers
            if (coordinate.tile == '@') {
                robots.push_back(coordinate);
            }
        }
        ++rows;
    }

    // initialize maze
    maze::maze maze(rows, cols, coordinates);
    int instructions = 0;
    // std::cout << maze.toString() << "\n";
    for (maze::coordinate& c : robots) {
        std::cout << c.x << ',' << c.y << "\n";
        std::unordered_map<const maze::coordinate*, const maze::coordinate*> parents;
        std::vector<const maze::coordinate*> path;

        const maze::coordinate* current = maze.bfs_shortest(c.x, c.y, parents);
        // reverse the path from child-to-parent
        while (current != nullptr) {
            path.push_back(current);
            current = parents.at(current);
        }

        std::reverse(path.begin(), path.end());

        // for (const maze::coordinate* c : path) {
        //     std::cout << c->x << ',' << c->y << ',' << c->tile << "\n";
        // }

        std::cout << "map steps:" << path.size() - 1 << "\n";
        instructions += path.size() - 1;
    }
        std::cout << "total instructions:" << instructions << "\n";

    // std::unordered_map<const maze::coordinate*, const maze::coordinate*> parents;
    // const maze::coordinate* current = maze.bfs_shortest(1,1, parents);

    // std::vector<const maze::coordinate*> path;

    // //reverse the path from child-to-parent
    // while(current != nullptr){
    //     path.push_back(current);
    //     current = parents.at(current);
    // }

    // std::reverse(path.begin(), path.end());

    // for(const maze::coordinate* c : path){
    //     std::cout << c->x << ',' << c->y << ',' << c->tile << "\n";
    // }
}
