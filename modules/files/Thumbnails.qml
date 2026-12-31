import QtQuick
import Quickshell
import Quickshell.Io
Scope {
    id:root
    property var results:({})
    property var waiting:[]
    property var pending:({})
    property int inFlight:0
    readonly property var extensions:["jpg","jpeg","png","webp","gif","bmp","tif","tiff","avif","heic","heif","ico","mp4","mkv","webm","mov","avi","m4v","mpeg","mpg","wmv","flv","3gp","ogv","mp3","flac","m4a","ogg","opus","aac","wma","aiff","aif","pdf"]
    function supported(url){return extensions.includes(url.toString().split(".").pop().toLowerCase());}
    function request(url,key){
        if(!supported(url) || pending[key] || results[key]!==undefined)return;
        const next=Object.assign({},pending);next[key]=true;pending=next;
        waiting=waiting.concat([{id:key,url:url.toString()}]);
        if(!worker.running)worker.running=true;
        pump();
    }
    function pump(){
        if(!worker.ready)return;
        while(inFlight<2 && waiting.length){
            const job=waiting[0];waiting=waiting.slice(1);inFlight++;
            worker.write(JSON.stringify(job)+"\n");
        }
    }
    function reset(){
        const next=Object.assign({},pending);
        for(const job of waiting)delete next[job.id];
        pending=next;waiting=[];
    }
    Process {
        id:worker
        property bool ready:false
        command:["python3",Qt.resolvedUrl("../../scripts/file-thumbnails").toString().replace("file://","")]
        stdinEnabled:true
        onStarted:{ready=true;root.pump();}
        stdout:SplitParser {onRead:line=>{
            try{
                const result=JSON.parse(line);
                const next=Object.assign({},root.results);next[result.id]=result.image;
                const keys=Object.keys(next);if(keys.length>512)delete next[keys[0]];
                root.results=next;
                const pending=Object.assign({},root.pending);delete pending[result.id];root.pending=pending;
                root.inFlight=Math.max(0,root.inFlight-1);root.pump();
            }catch(error){console.warn("Thumbnail worker: invalid response");}
        }}
        onExited:{ready=false;root.inFlight=0;root.pending=({});root.waiting=[];}
    }
}
