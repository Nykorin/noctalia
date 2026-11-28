#pragma once

#include "render/core/renderer.h"

#include <cstdint>
#include <functional>
#include <string>
#include <variant>
#include <vector>

struct TooltipRow {
  std::string key;
  std::string value;
  TextEllipsize valueEllipsize = TextEllipsize::End;
};

enum class TooltipPlacement : std::uint8_t {
  Default,
  Above,
  Below,
  Left,
  Right,
};

struct TooltipAnchorInsets {
  float top = 0.0F;
  float right = 0.0F;
  float bottom = 0.0F;
  float left = 0.0F;
};

// One clickable row of a TooltipList.
struct TooltipListItem {
  std::string label;
  // Drawn in the primary color, e.g. the focused window.
  bool active = false;
  // Drawn faded, e.g. a minimised window.
  bool dimmed = false;
  // Runs on the next main-loop tick with the button that clicked the row (BTN_LEFT or BTN_MIDDLE);
  // the tooltip closes right after.
  std::function<void(std::uint32_t button)> onClick;
};

// A tooltip the pointer can move onto: it stays open while hovered, and its rows can be clicked.
struct TooltipList {
  std::vector<TooltipListItem> items;
};

using TooltipContent = std::variant<std::monostate, std::string, std::vector<TooltipRow>, TooltipList>;
