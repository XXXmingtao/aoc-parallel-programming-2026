#pragma once

#include <cuda/std/mdspan>
#include <map>
#include <unordered_map>
#include <utility>
#include <vector>

namespace maze {

class coordinate {
  public:
    int x;
    int y;
    char tile;

    coordinate(int x, int y, char tile) : x(x), y(y), tile(tile) {};

    const coordinate*
    move(std::pair<int, int> direction,
         const cuda::std::mdspan<coordinate, cuda::std::dextents<int, 2>>& mazeView) const;
};

class maze {
    using State = std::vector<const coordinate*>;
    using Entry = std::tuple<int, int, State>; // (f, g, state)

  public:
    int rows;
    int cols;
    std::vector<coordinate> coordinates;
    cuda::std::mdspan<coordinate, cuda::std::dextents<int, 2>> mazeView;
    std::vector<std::pair<int, int>> directions{
        {-1, 0}, {1, 0}, {0, -1}, {0, 1}}; // up/down/left/right

    maze(int rows, int cols, std::vector<coordinate> input)
        : rows(rows), cols(cols), coordinates(std::move(input)),
          mazeView(coordinates.data(), rows, cols) {};

    const coordinate*
    bfs_shortest(int x, int y, std::unordered_map<const coordinate*, const coordinate*>& parents,
                 int targetX, int targetY);
    std::vector<const coordinate*> neighbours(const coordinate* current) const;
    std::vector<const coordinate*>
    bfs_big(const std::vector<const coordinate*> robots,
            std::map<std::vector<const coordinate*>, std::vector<const coordinate*>>& parents);

    std::vector<const coordinate*> move_all(const std::vector<const coordinate*>& starts,
                                            const std::pair<int, int>& direction);

    Entry astar(State start, std::map<State, State>& parents,
                const std::vector<std::map<const coordinate*, int>>& distances);

    std::string toString() {
        std::string s;
        for (int i = 0; i < mazeView.extent(0); ++i) {
            for (int j = 0; j < mazeView.extent(1); ++j)
                s += mazeView(i, j).tile;
            s += '\n';
        }
        return s;
    }
};
} // namespace maze