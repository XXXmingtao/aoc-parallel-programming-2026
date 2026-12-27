#pragma once

#include <cuda/std/mdspan>
#include <unordered_map>
#include <vector>

namespace maze {

class coordinate {
  public:
    int x;
    int y;
    char tile;

    coordinate(int x, int y, char tile) : x(x), y(y), tile(tile) {};
};

class maze {
  public:
    int rows;
    int cols;
    std::vector<coordinate> coordinates;
    cuda::std::mdspan<coordinate, cuda::std::dextents<int, 2>> mazeView;

    maze(int rows, int cols, std::vector<coordinate> input)
        : rows(rows), cols(cols), coordinates(std::move(input)),
          mazeView(coordinates.data(), rows, cols) {};

    const coordinate*
    bfs_shortest(int x, int y, std::unordered_map<const coordinate*, const coordinate*>& parents);
    std::vector<const coordinate*> neighbours(const coordinate* current) const;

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