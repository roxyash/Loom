import QtQuick
import Baseline

Flickable {
    id: view

    contentWidth: width
    contentHeight: grid.height
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    PreciseWheel {
        view: view
    }

    FadingScrollBar {
        view: view
    }

    ZoomGrid {
        id: grid

        width: view.width
        model: runner.scene.items
        viewHeight: view.height
        viewTop: view.contentY
        columns: runner.scene.columns
        onAnchored: top => view.contentY = top
        badge: VideoBadge {}
    }
}
