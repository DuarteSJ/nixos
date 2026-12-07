pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// The workspaces worth showing (the peek, the dashboard): the ones in use,
// i.e. with windows, plus each monitor's current one (`active`) even when
// empty.  Special workspaces (negative ids) never show.
Singleton {
    readonly property var ids: Hyprland.workspaces.values
        .filter(ws => ws.id > 0 && (ws.active || ws.toplevels.values.length > 0))
        .map(ws => ws.id)
        .sort((a, b) => a - b)

    function byId(id) {
        return Hyprland.workspaces.values.find(w => w.id === id) ?? null;
    }
    function occupied(id) {
        return (byId(id)?.toplevels?.values?.length ?? 0) > 0;
    }
    function goTo(id) {
        const ws = byId(id);
        if (ws) ws.activate();
        else Hyprland.dispatch(Hyprland.usingLua
            ? `hl.dsp.focus({ workspace = ${id} })`
            : `workspace ${id}`);
    }
}
