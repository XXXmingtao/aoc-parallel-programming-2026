#include "maze.h"
#include <algorithm>
#include <climits>
#include <cstddef>
#include <deque>
#include <fstream>
#include <functional>
#include <iostream>
#include <map>
#include <queue>
#include <string>
#include <tuple>
#include <utility>
#include <vector>

const maze::coordinate* maze::coordinate::move(
    std::pair<int, int> direction,
    const cuda::std::mdspan<coordinate, cuda::std::dextents<int, 2>>& mazeView) const {

    const coordinate* next = &mazeView(this->x + direction.first, this->y + direction.second);

    if (next->tile == '#' || this->tile == 'S') {
        return this;
    }

    return next;
}

std::vector<const maze::coordinate*>
maze::maze::move_all(const std::vector<const coordinate*>& starts,
                     const std::pair<int, int>& direction) {
    std::vector<const coordinate*> nextState;
    for (const coordinate* start : starts) {
        nextState.push_back(start->move(direction, mazeView));
    }

    return nextState;
}

int heuristic(const std::vector<const maze::coordinate*>& robotState,
              const std::vector<std::map<const maze::coordinate*, int>>& distances) {
    int h = 0;
    for (size_t i = 0; i < robotState.size(); ++i) {
        if (distances[i].at(robotState[i]) > h) {
            h = distances[i].at(robotState[i]); // find current distance h
        }
    }
    return h;
}

using State = std::vector<const maze::coordinate*>;
using Entry = std::tuple<int, int, State>; // (f, g, state)

Entry maze::maze::astar(State start, std::map<State, State>& parents,
                        const std::vector<std::map<const coordinate*, int>>& distances) {
    // min-heap
    std::priority_queue<Entry, std::vector<Entry>, std::greater<Entry>> queue;
    std::map<State, int> bestG;
    Entry goalState;

    // push start position
    bestG[start] = 0;
    queue.push({heuristic(start, distances), 0, start});
    parents[start] = State{};

    while (!queue.empty()) {
        auto [f, g, currentState] = queue.top();
        queue.pop();

        // found a cheaper G
        if (g > bestG.at(currentState)) {
            continue;
        }

        // found goal return it.
        if (heuristic(currentState, distances) == 0) {
            return {f, g, currentState};
        }

        for (auto dir : directions) {
            State next = move_all(currentState, dir);
            int next_g = g + 1;
            bool notInBestG = bestG.find(next) == bestG.end();
            if (notInBestG || next_g < bestG.at(next)) {
                bestG[next] = next_g;
                parents[next] = currentState;
                queue.push({next_g + heuristic(next, distances), next_g, next});
            }
        }
    }

    return goalState;
}

std::vector<const maze::coordinate*> maze::maze::bfs_big(
    std::vector<const coordinate*> robots,
    std::map<std::vector<const coordinate*>, std::vector<const coordinate*>>& parents) {
    // create q
    std::deque<std::vector<const coordinate*>> queue{robots};
    // start has empty vector (no references)
    parents[robots] = std::vector<const coordinate*>{};

    while (!queue.empty()) {
        auto currentRobots = queue.front();
        queue.pop_front();

        // stop condition
        bool allRobotsAtS = true;
        for (auto robot : currentRobots) {
            if (robot->tile != 'S')
                allRobotsAtS = false;
        }

        if (allRobotsAtS) {
            return currentRobots;
        }

        // for up/down/left/right
        for (auto direction : directions) {
            std::vector<const coordinate*> nextState = move_all(currentRobots, direction);
            // if nextState is not seen in the path
            bool notSeen = parents.find(nextState) == parents.end();
            if (notSeen) {
                parents[nextState] = currentRobots;
                queue.push_back(nextState);
            }
        }
    }

    return std::vector<const coordinate*>{};
}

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
                         std::unordered_map<const coordinate*, const coordinate*>& parents,
                         int targetX, int targetY) {
    // create q
    std::deque<const coordinate*> queue({&mazeView(x, y)});
    parents[&mazeView(x, y)] = nullptr;

    while (!queue.empty()) {
        auto item = queue.front();
        queue.pop_front();

        if (item->tile == 'S' && item->x == targetX && item->y == targetY) {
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
    std::vector<maze::coordinate> targets;
    while (std::getline(file, line)) {
        cols = line.size();

        for (size_t col = 0; col < line.size(); ++col) {
            maze::coordinate coordinate(rows, col, line[col]);
            coordinates.push_back(coordinate);

            // find all robots pointers
            if (coordinate.tile == '@') {
                robots.push_back(coordinate);
            }

            if (coordinate.tile == 'S') {
                targets.push_back(coordinate);
            }
        }
        ++rows;
    }

    // initialize maze
    maze::maze maze(rows, cols, coordinates);
    int instructions = 0;
    std::vector<const maze::coordinate*> robotsPointer;
    std::vector<const maze::coordinate*> targetsPointer;
    std::vector<std::map<const maze::coordinate*, int>> distances;
    // push targets in
    for (maze::coordinate t : targets) {
        targetsPointer.push_back(&maze.mazeView(t.x, t.y));
    }
    std::cout << maze.toString() << "\n";
    int index = 0;
    for (maze::coordinate& c : robots) {
        robotsPointer.push_back(&maze.mazeView(c.x, c.y));
        std::cout << c.x << ',' << c.y << "\n";
        std::unordered_map<const maze::coordinate*, const maze::coordinate*> parents;
        std::vector<const maze::coordinate*> path;

        const maze::coordinate* current = maze.bfs_shortest(
            c.x, c.y, parents, targetsPointer[index]->x, targetsPointer[index]->y);
        // reverse the path from child-to-parent
        while (current != nullptr) {
            path.push_back(current);
            current = parents.at(current);
        }

        std::reverse(path.begin(), path.end());

        // for (const maze::coordinate* c : path) {
        //     std::cout << c->x << ',' << c->y << ',' << c->tile << "\n";
        // }
        std::map<const maze::coordinate*, int> singleS;
        singleS[targetsPointer[index]] = 0;
        singleS[&maze.mazeView(c.x, c.y)] = path.size() - 1;
        distances.push_back(singleS);

        std::cout << "map steps:" << path.size() - 1 << "\n";
        instructions += path.size() - 1;
        index++;
    }
    // std::cout << "total instructions:" << instructions << "\n";

    // part2
    int targetIndex = 0;
    for (auto& dist : distances) {
        for (int i = 0; i < maze.rows; ++i) {
            for (int j = 0; j < maze.cols; j++) {
                if (maze.mazeView(i, j).tile == '.') {
                    std::vector<const maze::coordinate*> path;
                    std::unordered_map<const maze::coordinate*, const maze::coordinate*> parents;
                    const maze::coordinate* current =
                        maze.bfs_shortest(i, j, parents, targetsPointer[targetIndex]->x,
                                          targetsPointer[targetIndex]->y);
                    while (current != nullptr) {
                        path.push_back(current);
                        current = parents.at(current);
                    }
                    std::reverse(path.begin(), path.end());
                    if (!path.empty()) {
                        dist[&maze.mazeView(i, j)] = path.size() - 1;
                    } else {
                        dist[&maze.mazeView(i, j)] = INT_MAX;
                    }
                }
            }
        }
        targetIndex++;
    }
    // printout
    // for (auto dist : distances) {
    //     // std::cout << "size: " << dist.size() << "\n";
    //     for (auto p : dist) {
    //         std::cout << p.first->tile << "(" << p.first->x << ',' << p.first->y << ")" << "->"
    //                   << p.second << ", ";
    //     }
    //     std::cout << "\n";
    // }
    std::map<std::vector<const maze::coordinate*>, std::vector<const maze::coordinate*>>
        universalDirections;
    // test h
    // std::cout << "\n";
    // std::cout << "start h: " << heuristic(robotsPointer, distances);

    // std::vector<const maze::coordinate*> end = maze.bfs_big(robotsPointer, universalDirections);
    std::tuple<int, int, std::vector<const maze::coordinate*>> astartResult =
        maze.astar(robotsPointer, universalDirections, distances);
    std::vector<const maze::coordinate*> end = std::get<2>(astartResult);

    std::vector<std::vector<const maze::coordinate*>> newPath;
    for (auto target : end) {
        std::cout << target->x << "," << target->y << " at: " << target->tile << "\n";
    }
    // while (!end.empty()) {
    //     newPath.push_back(end);
    //     end = universalDirections.at(end);
    // }
    while (!end.empty()) {
        newPath.push_back(end);
        end = universalDirections.at(end);
    }
    if (!newPath.empty()) {
        std::cout << "total universal instruction: " << newPath.size() - 1 << "\n";
    }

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
