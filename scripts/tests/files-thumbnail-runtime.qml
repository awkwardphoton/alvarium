import QtQuick
import Quickshell
import "modules/files" as Files
ShellRoot {
    Files.FileExplorer {id:files;location:"file:///tmp/alvarium-thumbnail-runtime";grid:true}
    function find(item,suffix){if(item.objectName.endsWith(suffix))return item;for(const child of item.children ?? []){const result=find(child,suffix);if(result)return result;}return null;}
    Timer {interval:4000;running:true;onTriggered:{
        const image=find(files.fileWindow.contentItem,"/preview.png");
        const pdf=find(files.fileWindow.contentItem,"/document.pdf");
        const text=find(files.fileWindow.contentItem,"/notes.txt");
        console.log(image?.ready && pdf?.ready && text && !text.ready ? "FILES_THUMBNAILS_RUNTIME_PASS" : "FILES_THUMBNAILS_RUNTIME_FAIL",!!image,image?.ready,!!pdf,pdf?.ready);
        Qt.quit();
    }}
}
