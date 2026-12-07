pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// The workspaces worth showing (the peek, the dashboard): the configured set
// (monitors.workspaces) always, plus any other non-special workspace that
// currently exists.
Singleton {
    readonly property var ids: {
        const set = new Set(Theme.persistentWorkspaces);
        for (const ws of Hyprland.workspaces.values)
            if (ws.id > 0) set.add(ws.id);
        return Array.from(set).sort((a, b) => a - b);
    }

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
