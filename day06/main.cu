#include <algorithm>
#include <cstddef>
#include <fstream>
#include <iostream>
#include <queue>
#include <sstream>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

int inf_int = std::numeric_limits<int>::max();

std::pair<int, int> bfsCalcDistance(std::unordered_map<int, std::vector<int>> graph, int start) {
    // if (start == target)
    //     return 0;

    std::unordered_map<int, int> distanceToAll;
    for (auto& [key, _] : graph) {
        distanceToAll.emplace(key, -1);
    }
    std::queue<int> q;

    distanceToAll[start] = 0;
    q.push(start);

    while (!q.empty()) {
        int front = q.front();
        q.pop();
        for (int neighbor : graph[front]) {
            if (distanceToAll[neighbor] == -1) {
                distanceToAll[neighbor] = distanceToAll[front] + 1;
                // if (neighbor == target) {
                //     return distance[neighbor];
                // }
                q.push(neighbor);
            }
        }
    }

    auto max_it =
        std::max_element(distanceToAll.begin(), distanceToAll.end(),
                         [](const auto& a, const auto& b) { return a.second < b.second; });
    for (auto& [vertex, distance] : distanceToAll) {
        if (distanceToAll[vertex] == -1) {
            distanceToAll[vertex] = inf_int;
        }
    }

    return std::pair<int, int>(start, max_it->second);
}

int main() {
    std::ifstream file("day06/input.txt");
    std::string line;
    std::unordered_map<int, std::vector<int>> graph;

    while (std::getline(file, line)) {
        size_t pos = line.find('-');
        std::stringstream adj(line.substr(pos + 1));
        int vertex = std::stoi(line.substr(0, pos));
        std::string adjNumberStr;
        std::vector<int> adjNumber;
        while (std::getline(adj, adjNumberStr, ',')) {
            // push adj number to vertex
            int neighbor = std::stoi(adjNumberStr);
            if (std::find(graph[vertex].begin(), graph[vertex].end(), neighbor) ==
                graph[vertex].end()) {
                graph[vertex].push_back(neighbor);
            }

            // push vertex number to adj_as_vertex
            if (std::find(graph[neighbor].begin(), graph[neighbor].end(), vertex) ==
                graph[neighbor].end()) {
                graph[neighbor].push_back(vertex);
            }
        }
    }

    // for (size_t i = 0; i < graph.size(); i++) {
    //     std::cout << i << "->";
    //     for (int number : graph[i]) {
    //         std::cout << number << ',';
    //     }
    //     std::cout << '\n';
    // }

    // std::vector<int> keys;
    // keys.reserve(graph.size());
    // for (const auto& [vertex, neighbors] : graph) {
    //     keys.push_back(vertex);
    // }

    // std::unordered_map<int, std::vector<int>> distanceMap;
    // std::unordered_map<int, int> vertex_eccentricity;
    std::vector<std::pair<int, int>> every_vertex_eccentricity;
    // std::pair<int, int> vertexE = bfsCalcDistance(graph, 9);

    for (const auto& [vertex, _] : graph) {
        std::cout << vertex << '\n';
        every_vertex_eccentricity.push_back(bfsCalcDistance(graph, vertex));
    }

    // for (size_t i = 0; i < graph.size() + 1; i++) {
    //     for (size_t j = 0; j < graph.size() + 1; j++) {

    //         distanceMap[i].push_back(bfsCalcDistance(graph, i, j));
    //     }
    // }

    // for (const auto& [vertex, distrance ] : vertex_eccentricity) {
    //     std::cout << '9' << "->" << vertex;
    //     // std::sort(distanceMap[i].begin(), distanceMap[i].end());
    //     // for (int number : neighbors) {
    //         std::cout << '|' << distrance;
    //     // }
    //     std::cout << '\n';
    // }
    std::pair<int, int> lowest_e = every_vertex_eccentricity[0];
    for (const auto& vertexE : every_vertex_eccentricity) {
        std::cout << vertexE.first << '|' << vertexE.second << '\n';
        if(vertexE.second < lowest_e.second){
            lowest_e = vertexE;
        }
    }

    std::cout << lowest_e.first << " | " << lowest_e.second << '\n';

}