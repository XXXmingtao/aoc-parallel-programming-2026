#include <fstream>
#include <iostream>
#include <regex>
#include <sstream>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

struct item {
    std::string itemName;
    int x = -1;
    int y = -1;

    item() = default;
    __host__ item(std::string itemName, int x, int y) : itemName(itemName), x(x), y(y) {}
};

struct action {
    std::string actionName;
    item* mainItem;
    int stepX;
    int stepY;
    std::vector<item*> referenceItems;
    int unknowAddress = 123;
    int success = 888;

    // constructor
    action(std::string actionName, item* mainItem, int stepX, int stepY,
           std::vector<item*> referenceItems)
        : actionName(actionName), mainItem(mainItem), stepX(stepX), stepY(stepY) {
        for (item* ptr : referenceItems) {
            this->referenceItems.push_back(ptr);
        }
    }

    int process() {

        // process isAt
        if (actionName.find("at") != std::string::npos) {
            mainItem->x = stepX;
            mainItem->y = stepY;
            return success;
        }

        // process isFrom
        if (actionName.find("from") != std::string::npos) {
            if (referenceItems[0]->x == -1 || referenceItems[0]->y == -1) {
                return unknowAddress; // unknow reference address, push to the queue
            }
            isFrom(*mainItem, *referenceItems[0], stepX, stepY);
            return success;
        }

        // process isBetween
        if (actionName.find("between") != std::string::npos) {
            if (referenceItems[0]->x == -1 || referenceItems[0]->y == -1 ||
                referenceItems[1]->x == -1 || referenceItems[1]->y == -1) {
                return unknowAddress; // unknow reference address, push to the queue
            }
            isBetween(*mainItem, *referenceItems[0], *referenceItems[1]);
            return success;
        }

        return -1; // not found any actions
    }

    std::vector<item*> getUnknownReference() {
        std::vector<item*> unknown;
        for (item* ptr : referenceItems) {
            if (ptr->x == -1 || ptr->y == -1) {
                unknown.push_back(ptr);
            }
        }

        return unknown;
    }

    void isFrom(item& mainObject, item& referenceObject, int stepX, int stepY) {
        mainObject.x = 0;
        mainObject.y = 0;
        mainObject.x += referenceObject.x + stepX;
        mainObject.y += referenceObject.y + stepY;
    }

    void isBetween(item& mainObject, item& referenceObject, item& referenceObject2) {
        mainObject.x = 0;
        mainObject.y = 0;
        mainObject.x += referenceObject.x + (referenceObject2.x - referenceObject.x) / 2;
        mainObject.y += referenceObject.y + (referenceObject2.y - referenceObject.y) / 2;
    }
};

std::vector<std::string> extractInfo(std::string input) {
    std::vector<std::string> tokens;
    std::string token;
    std::stringstream split(input);

    while (std::getline(split, token, ' ')) {
        tokens.push_back(token);
    }

    // for (std::string token : tokens) {
    //     std::cout << token << '|';
    // }

    return tokens;
}

int main() {
    std::ifstream file("day07/input.txt");
    std::string line;
    std::regex coordinate_regex{R"(([+-]?\d+),([+-]?\d+))"};
    std::regex capital_alpha_regex{R"([A-Z]+)"};
    std::regex action_regex{R"(\b(at|from|between)\b)"};
    std::vector<std::unique_ptr<action>> unfinishedActions;
    std::unordered_map<std::string, item> itemMap;
    std::vector<item*> itemList;

    while (std::getline(file, line)) {
        std::vector<std::string> info = extractInfo(line);
        std::smatch message;
        std::pair<int, int> x_y;
        std::string actionName;
        std::vector<item*> currentItems;

        std::cout << "\n";

        for (std::string token : info) {
            if (std::regex_match(token, message, coordinate_regex)) {
                x_y.first = std::stoi(message[1]);
                x_y.second = std::stoi(message[2]);
            }

            if (std::regex_match(token, message, capital_alpha_regex)) {
                std::string itemName = message[0];
                auto [it, inserted] = itemMap.try_emplace(itemName, itemName, -1, -1);
                item* itemPtr = &it->second;
                if (inserted) {
                    itemList.push_back(itemPtr);
                }
                currentItems.push_back(itemPtr);
            }

            if (std::regex_match(token, message, action_regex)) {
                actionName = message[0];
            }
        }

        unfinishedActions.push_back(std::make_unique<action>(
            actionName, currentItems[0], x_y.first, x_y.second,
            std::vector<item*>(currentItems.begin() + 1, currentItems.end())));
        // if (currentAction.process() == 888) {
        //     item_map[currentAction.mainItem->itemName] = *currentAction.mainItem;
        //     // actionQueue.push(currentAction);

        //     // if a new item is determined, check queued action again.
        //     if(!actionQueue.empty()){
        //         action front = actionQueue.front();
        //         if(front.process() == 888){
        //             actionQueue.pop();
        //         }
        //     }

        // } else {
        //     for (item* unknown : currentAction.getUnknownReference()) {
        //         item_map[unknown->itemName] = *unknown;
        //     }
        //     actionQueue.push(currentAction);
        // }
    }

    while ((itemMap["SHOVEL"].x == -1 || itemMap["SHOVEL"].y == -1)) {
        for (auto actIt = unfinishedActions.begin(); actIt != unfinishedActions.end();) {
            // std::cout << (*actIt)->actionName << "\n";
            int result = (*actIt)->process();
            std::cout << unfinishedActions.size() << "\n";
            if (result == 888) { // success
                actIt = unfinishedActions.erase(actIt);
            } else {
                actIt++;
            }
        }
    }

    std::cout << itemMap["SHOVEL"].itemName << ':' << itemMap["SHOVEL"].x << ',' << itemMap["SHOVEL"].y << "\n";
    std::cout << itemMap["X"].itemName << ':' << itemMap["X"].x << ',' << itemMap["X"].y << "\n";
    std::cout << itemMap["QP"].itemName << ':' << itemMap["QP"].x << ',' << itemMap["QP"].y << "\n";
    std::cout << itemMap["JVCWK"].itemName << ':' << itemMap["JVCWK"].x << ',' << itemMap["JVCWK"].y << "\n";


    // for (item* itemPtr : itemList) {
    //     std::cout << itemPtr->itemName << ':' << itemPtr->x << ',' << itemPtr->y << "\n";
    // }
}