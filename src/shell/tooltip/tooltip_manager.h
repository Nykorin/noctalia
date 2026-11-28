#pragma once

#include "core/timer_manager.h"
#include "render/animation/animation_manager.h"
#include "render/scene/input_dispatcher.h"
#include "render/scene/tooltip_content.h"
#include "ui/signal.h"

#include <memory>
#include <string>
#include <string_view>
#include <unordered_set>

class InputArea;
class Node;
class PopupSurface;
class RenderContext;
class Renderer;
class ConfigService;
class WaylandConnection;
struct PointerEvent;
struct wl_output;
struct xdg_surface;
struct zwlr_layer_surface_v1;

class TooltipManager {
public:
  static TooltipManager& instance();

  void initialize(WaylandConnection& wayland, ConfigService* config, RenderContext* renderContext);
  void shutdown();
  // Destroy any live tooltip immediately. Required before destroying a parent
  // layer surface — xdg_popup must die before its parent (Jay enforces this).
  void forceDestroy();

  void onHoverChange(InputArea* area, zwlr_layer_surface_v1* parentLayerSurface, wl_output* output);
  void onHoverChange(InputArea* area, xdg_surface* parentXdgSurface, wl_output* output);
  void onBarHoverChange(InputArea* area, zwlr_layer_surface_v1* parentLayerSurface, wl_output* output);
  void syncAnchor(InputArea* area);
  // Pointer input for an interactive (TooltipList) tooltip; true when the event was on its surface.
  bool onPointerEvent(const PointerEvent& event);

  void suppressBarTooltipsForPanel(std::string_view panelId);
  void restoreBarTooltipsForPanel(std::string_view panelId);

private:
  TooltipManager() = default;

  enum class State { Idle, Pending, Showing, FadingOut };

  struct Size {
    std::uint32_t w = 0;
    std::uint32_t h = 0;
  };

  void showPopup();
  void handleHoverChange(InputArea* area);
  void scheduleRetargetPopup();
  void scheduleReshow();
  // Hover moved off the anchor area. An interactive tooltip stays up for a short grace period so
  // the pointer can travel onto it; `immediate` closes it now regardless.
  void dismissPopup(bool immediate = false);
  void startInteractiveHold();
  void applyInputMode();
  void releaseScene();
  void scheduleDestroyPopup();
  void destroyPopup();
  bool canRetargetPopup() const;
  void refreshFromArea(InputArea* area);
  void refreshPopupContent();
  void scheduleProviderRefresh();
  Size measureContent(Renderer& renderer, const TooltipContent& content);
  // Configured render scale of m_pendingOutput, for pre-surface measurement.
  float pendingOutputScale() const;
  void buildScene(const TooltipContent& content, float w, float h, float opacity = 0.0F);
  void prepareFrame(bool needsUpdate, bool needsLayout);

  WaylandConnection* m_wayland = nullptr;
  ConfigService* m_config = nullptr;
  RenderContext* m_renderContext = nullptr;

  State m_state = State::Idle;
  bool m_reshowQueued = false;
  bool m_retargetQueued = false;
  bool m_destroyScheduled = false;
  bool m_showAfterDestroy = false;
  Timer m_showTimer;
  Timer m_refreshTimer;
  Timer m_holdTimer;

  std::unordered_set<std::string> m_suppressedBarTooltipPanels;

  TooltipContent m_pendingContent;
  zwlr_layer_surface_v1* m_pendingLayerParent = nullptr;
  xdg_surface* m_pendingXdgParent = nullptr;
  wl_output* m_pendingOutput = nullptr;
  InputArea* m_pendingArea = nullptr;

  zwlr_layer_surface_v1* m_activeLayerParent = nullptr;
  xdg_surface* m_activeXdgParent = nullptr;
  wl_output* m_activeOutput = nullptr;

  std::unique_ptr<PopupSurface> m_surface;
  AnimationManager m_animations;
  std::unique_ptr<Node> m_sceneRoot;
  AnimationManager::Id m_fadeAnimId = 0;
  // The shown scene is a TooltipList: the surface takes pointer input and outlives the hover.
  bool m_interactive = false;
  bool m_pointerInside = false;
  InputDispatcher m_inputDispatcher;

  Signal<>::ScopedConnection m_paletteConn;
};
