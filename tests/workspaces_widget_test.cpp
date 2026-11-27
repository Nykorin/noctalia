#include "shell/bar/widgets/workspaces_widget.h"
#include "tests/test_check.h"

#include <cstdint>
#include <string>
#include <utility>
#include <vector>

class WorkspacesWidgetTestAccess {
public:
  static std::string tooltip(std::string name, const std::string& label, bool showLabel) {
    return WorkspacesWidget::workspaceTooltipText(Workspace{.name = std::move(name)}, label, showLabel);
  }

  // Grid cells as "column,row" pairs, in list order.
  static std::vector<std::pair<int, int>> cells(const std::vector<Workspace>& workspaces) {
    std::vector<std::pair<int, int>> result;
    for (const auto& cell : WorkspacesWidget::gridCells(workspaces)) {
      result.emplace_back(cell.column, cell.row);
    }
    return result;
  }
};

namespace {
  Workspace at(std::uint32_t first, std::uint32_t second, std::string name = {}) {
    return Workspace{.name = std::move(name), .coordinates = {first, second}};
  }

  using Cells = std::vector<std::pair<int, int>>;
} // namespace

int main() {
  // A name cut short by max_label_chars is recoverable on hover.
  TEST_CHECK(WorkspacesWidgetTestAccess::tooltip("client portal", "cli", true) == "client portal");
  // A pill that already spells out the whole name has nothing to add.
  TEST_CHECK(WorkspacesWidgetTestAccess::tooltip("web", "web", true).empty());
  // label_source = "id" labels a named workspace by number, so the name is only reachable on hover.
  TEST_CHECK(WorkspacesWidgetTestAccess::tooltip("client portal", "3", true) == "client portal");
  // A hidden label shows nothing, even when its text would have matched the name.
  TEST_CHECK(WorkspacesWidgetTestAccess::tooltip("web", "web", false) == "web");
  // Unnamed workspaces have no tooltip, never an empty one.
  TEST_CHECK(WorkspacesWidgetTestAccess::tooltip("", "3", true).empty());
  TEST_CHECK(WorkspacesWidgetTestAccess::tooltip("", "", false).empty());

  // Grid: 2D coordinates are (row, column), so the list order reads the grid row by row.
  TEST_CHECK(
      WorkspacesWidgetTestAccess::cells({at(0, 0), at(0, 1), at(1, 0), at(1, 1)})
      == Cells{{0, 0}, {1, 0}, {0, 1}, {1, 1}}
  );
  // Wayfire's own plugin: the name gives (column, row) and overrides the coordinates.
  TEST_CHECK(
      WorkspacesWidgetTestAccess::cells({at(0, 1, "WL-1:workspace-0-1"), at(1, 0, "WL-1:workspace-1-0")})
      == Cells{{0, 1}, {1, 0}}
  );
  // A grid that doesn't start at 0 is shifted to the corner.
  TEST_CHECK(WorkspacesWidgetTestAccess::cells({at(1, 1), at(1, 2)}) == Cells{{0, 0}, {1, 0}});
  // No coordinates: a near-square grid in list order.
  const std::vector<Workspace> five(5);
  TEST_CHECK(WorkspacesWidgetTestAccess::cells(five) == Cells{{0, 0}, {1, 0}, {2, 0}, {0, 1}, {1, 1}});
  // Shared or far-flung coordinates aren't a grid either.
  TEST_CHECK(WorkspacesWidgetTestAccess::cells({at(0, 0), at(0, 0)}) == Cells{{0, 0}, {1, 0}});
  TEST_CHECK(WorkspacesWidgetTestAccess::cells({at(0, 0), at(50, 50)}) == Cells{{0, 0}, {1, 0}});
  TEST_CHECK(WorkspacesWidgetTestAccess::cells({}).empty());

  return 0;
}
