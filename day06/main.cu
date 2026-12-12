#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdlib>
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
        distanceToAll.emplace(key, 0);
    }
    std::queue<int> q;

    distanceToAll[start] = 0;
    q.push(start);

    while (!q.empty()) {
        int front = q.front();
        q.pop();
        for (int neighbor : graph[front]) {
            if (distanceToAll[neighbor] == 0) {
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

int calcStartToDestDistance(std::unordered_map<int, std::vector<int>> graph, int start,
                            int target) {
    if (start == target) {
        return 0;
    }

    std::unordered_map<int, int> distance;
    for (auto& [key, _] : graph) {
        distance.emplace(key, 0);
    }
    std::queue<int> q;
    q.push(start);

    while (!q.empty()) {
        int front = q.front();
        q.pop();
        for (int neighbor : graph[front]) {
            if (distance[neighbor] == 0) {
                distance[neighbor] = distance[front] + 1;
                if (neighbor == target) {
                    return distance[neighbor];
                }
                q.push(neighbor);
            }
        }
    }

    return -1; // not reachable
}

std::vector<std::pair<int, int>> trilaterateManhattan(std::pair<int, int> lightCoordinate1,
                                                      std::pair<int, int> lightCoordinate2,
                                                      std::pair<int, int> lightCoordinate3,
                                                      int distance1, int distance2, int distance3) {
    // manhattan distance = |x - x_target| + |y-y_target| = distance
    std::vector<std::pair<int, int>> resultCoordinates;
    for (int stepX = -distance1; stepX <= distance1; stepX++) {
        // distance - step_x = step_y
        int reminderY = distance1 - ::abs(stepX);
        int possibleStepY[2] = {reminderY, -reminderY};
        for (int stepY : possibleStepY) {
            int targetX = lightCoordinate1.first + stepX;
            int targetY = lightCoordinate1.second + stepY;

            int distanceToLight2 = std::abs(targetX - lightCoordinate2.first) +
                                   std::abs(targetY - lightCoordinate2.second);
            int distanceToLight3 = std::abs(targetX - lightCoordinate3.first) +
                                   std::abs(targetY - lightCoordinate3.second);
            if (distance2 == distanceToLight2 && distance3 == distanceToLight3) {
                resultCoordinates.push_back(std::pair<int, int>(targetX, targetY));
            }
        }
    }

    return resultCoordinates;
}

// trilaterate with Euclian disantance (if the grid is working digonally)
std::pair<int, int> trilaterateEuclian(std::pair<int, int> lightCoordinate1,
                                       std::pair<int, int> lightCoordinate2,
                                       std::pair<int, int> lightCoordinate3, int distance1,
                                       int distance2, int distance3) {

    // using example to write all steps
    // circle 1  = (x - 11)^2 + (y - 20)^2 = 3^2
    // circle 2  = (x - 10)^2 + (y - 22)^2 = 2^2
    // circle 3  = (x - 12)^2 + (y - 20)^2 = 2^2

    // simplify circle 1 - circle 2
    //  (x - 11)^2 + (y - 20)^2 - (x - 10)^2 + (y - 22)^2 = 9 - 4  = a11 * x + a12 * y = b1
    double a11 = 2.0 * (lightCoordinate2.first - lightCoordinate1.first);
    double a12 = 2.0 * (lightCoordinate2.second - lightCoordinate1.second);
    double b1 = (std::pow(lightCoordinate2.first, 2) - std::pow(lightCoordinate1.first, 2)) +
                (std::pow(lightCoordinate2.second, 2) - std::pow(lightCoordinate1.second, 2)) +
                (std::pow(distance1, 2) - std::pow(distance2, 2));

    // do the same for circle 1 - circle 3
    // a21 * x + a22 * y = b2
    double a21 = 2.0 * (lightCoordinate3.first - lightCoordinate1.first);
    double a22 = 2.0 * (lightCoordinate3.second - lightCoordinate1.second);
    double b2 = (std::pow(lightCoordinate3.first, 2) - std::pow(lightCoordinate1.first, 2)) +
                (std::pow(lightCoordinate3.second, 2) - std::pow(lightCoordinate1.second, 2)) +
                (std::pow(distance1, 2) - std::pow(distance3, 2));

    // Sim linear equations
    // {a11 * x + a12 * y = b1}
    // {a21 * x + a22 * y = b2}

    // check if two lines are never crossed,
    double determinant = a11 * a22 - a12 * a21;
    if (std::fabs(determinant) < 1e-12) {
        // parallel
        return std::pair<int, int>(-1, -1);
    }

    double target_x = (b1 * a22 - a12 * b2) / determinant;
    double tagert_y = (a11 * b2 - b1 * a21) / determinant;

    return std::pair<int, int>(target_x, tagert_y);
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

    // part 1
    std::vector<std::pair<int, int>> every_vertex_eccentricity;
    for (const auto& [vertex, _] : graph) {
        // std::cout << vertex << '\n';
        every_vertex_eccentricity.push_back(bfsCalcDistance(graph, vertex));
    }
    std::pair<int, int> lowest_e = every_vertex_eccentricity[0];
    for (const auto& vertexE : every_vertex_eccentricity) {
        // std::cout << vertexE.first << '|' << vertexE.second << '\n';
        if (vertexE.second < lowest_e.second) {
            lowest_e = vertexE;
        }
    }
    std::cout << lowest_e.first << " | " << lowest_e.second << '\n';

    // part2

    std::cout << "2026 -> 1: " << calcStartToDestDistance(graph, 1, 2026) << '\n';
    std::cout << "2026 -> 2: " << calcStartToDestDistance(graph, 2, 2026) << '\n';
    std::cout << "2026 -> 3: " << calcStartToDestDistance(graph, 3, 2026) << '\n';
    // std::cout << "6 -> 7: " << calcStartToDestDistance(graph, 6, 7) << '\n';

    // inputs
    // std::pair<int, int> cord_1(11, 20);
    // std::pair<int, int> cord_2(10, 22);
    // std::pair<int, int> cord_3(12, 20);
    std::pair<int, int> cord_1(47, 30);
    std::pair<int, int> cord_2(29, 59);
    std::pair<int, int> cord_3(56, 35);
    

    // int distance_1 = calcStartToDestDistance(graph, 7, 1);
    // int distance_2 = calcStartToDestDistance(graph, 7, 2);
    // int distance_3 = calcStartToDestDistance(graph, 7, 3);
    int distance_1 = calcStartToDestDistance(graph, 2026, 1);
    int distance_2 = calcStartToDestDistance(graph, 2026, 2);
    int distance_3 = calcStartToDestDistance(graph, 2026, 3);
    std::vector<std::pair<int, int>> results;
    results = trilaterateManhattan(cord_1, cord_2, cord_3, distance_1, distance_2, distance_3);

    for (auto it = results.begin(); it != results.end(); it++) {
        std::cout << "target: " << it->first << ',' << it->second << '\n';
    }
}