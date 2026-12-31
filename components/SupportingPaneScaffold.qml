import QtQuick
import ".."
import "." as UI

FocusScope {
    id: root
    property Component mainPane:null
    property Component supportingPane:null
    property Component extraPane:null
    property bool supportingVisible:true
    property bool extraVisible:false
    property bool supportLeading:false
    property bool mirrored:Qt.application.layoutDirection===Qt.RightToLeft
    property real contentMargin:UI.LayoutTokens.margin(width)
    property real paneSpacing:UI.LayoutTokens.paneSpacing
    property real supportingWidth:UI.LayoutTokens.fixedPaneWidth(width)
    property real minimumMainWidth:Units.dp(360)
    property real stackedMainFraction:0.6
    default property alias mainContent:mainHost.data
    property alias supportingContent:supportHost.data
    property alias extraContent:extraHost.data
    readonly property bool sideBySide:UI.LayoutTokens.isExpanded(width) && usableWidth>=minimumMainWidth+supportingWidth+paneSpacing
    readonly property real usableWidth:Math.max(0,width-2*contentMargin)
    readonly property real usableHeight:Math.max(0,height-2*contentMargin)
    readonly property bool showExtra:extraVisible && supportingVisible && width>=UI.LayoutTokens.extraLargeWidth && usableWidth>=minimumMainWidth+2*supportingWidth+2*paneSpacing
    readonly property real mainWidth:sideBySide ? usableWidth-(supportingVisible?supportingWidth+paneSpacing:0)-(showExtra?supportingWidth+paneSpacing:0) : usableWidth
    readonly property bool supportOnLeft:supportLeading!==mirrored
    FocusScope {
        id:mainHost;objectName:"mainPaneHost"
        x:root.contentMargin+(root.sideBySide && root.supportingVisible && root.supportOnLeft?root.supportingWidth+root.paneSpacing:root.showExtra?root.supportingWidth+root.paneSpacing:0)
        y:root.contentMargin;width:root.mainWidth
        height:root.sideBySide || !root.supportingVisible ? root.usableHeight : Math.max(0,(root.usableHeight-root.paneSpacing)*root.stackedMainFraction)
        Loader { anchors.fill:parent;sourceComponent:root.mainPane }
    }
    FocusScope {
        id:supportHost;objectName:"supportingPaneHost";visible:root.supportingVisible
        x:root.sideBySide ? (root.supportOnLeft?root.contentMargin:mainHost.x+mainHost.width+root.paneSpacing) : root.contentMargin
        y:root.sideBySide ? root.contentMargin : mainHost.y+mainHost.height+root.paneSpacing
        width:root.sideBySide?root.supportingWidth:root.usableWidth
        height:root.sideBySide?root.usableHeight:Math.max(0,root.usableHeight-mainHost.height-root.paneSpacing)
        Loader { anchors.fill:parent;sourceComponent:root.supportingPane }
    }
    FocusScope {
        id:extraHost;objectName:"extraPaneHost";visible:root.showExtra
        x:root.supportOnLeft?root.width-root.contentMargin-root.supportingWidth:root.contentMargin
        y:root.contentMargin;width:root.supportingWidth;height:root.usableHeight
        Loader { anchors.fill:parent;sourceComponent:root.extraPane }
    }
}
