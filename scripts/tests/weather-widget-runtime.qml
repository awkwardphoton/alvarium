import QtQuick
import QtTest
import Quickshell
import "modules/desktop" as Desktop
ShellRoot {
 // Sample reading with a forecast, set after the startup fetch has finished.
 readonly property var sample: ({ok:true,location:"Borehamwood, United Kingdom",description:"Mostly clear",code:113,symbol:"sunny",temperature:24,feelsLike:25,unit:"°C",isDay:true,high:27,low:16,
  hourly:[{time:"Now",temperature:24,code:113,isDay:true,symbol:"sunny"},{time:"15:00",temperature:26,code:116,isDay:true,symbol:"partly_cloudy_day"},{time:"18:00",temperature:23,code:116,isDay:true,symbol:"partly_cloudy_day"},
   {time:"21:00",temperature:19,code:113,isDay:false,symbol:"partly_cloudy_night"},{time:"00:00",temperature:17,code:116,isDay:false,symbol:"partly_cloudy_night"},{time:"03:00",temperature:16,code:302,isDay:false,symbol:"rainy"},{time:"06:00",temperature:16,code:389,isDay:true,symbol:"thunderstorm"}],
  daily:[{date:"2026-11-08",high:27,low:16,code:113,symbol:"sunny"},{date:"2026-11-09",high:22,low:14,code:302,symbol:"rainy"},{date:"2026-11-10",high:20,low:12,code:119,symbol:"cloud"}]})
 // Cell sizes to render, as on the desktop grid.
 readonly property var sizes: [[1,1],[2,1],[4,1],[2,2],[3,2],[4,2],[2,4],[3,3],[4,4]]
 function span(cells){return cells*Units.dp(80)+(cells-1)*Units.dp(32);}
 FloatingWindow {id:window;implicitWidth:1500;implicitHeight:980;color:"#5d6b73"
  Flow {id:sheet;anchors.fill:parent;anchors.margins:16;spacing:24
   Repeater {model:sizes
    Desktop.WeatherWidget {required property var modelData;columns:modelData[0];rows:modelData[1];width:span(columns);height:span(rows)}
   }
  }
 }
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const r=find(child,name);if(r)return r;}return null;}
 TestCase {id:test;when:false
  function check(){
   // Each condition maps to its FrameWeather letter; a clear night is a bare moon.
   for(const [symbol,code,isDay,letter] of [["sunny",113,true,"a"],["partly_cloudy_night",113,false,"f"],["partly_cloudy_night",116,false,"n"],["rainy",302,true,"c"],["thunderstorm",389,true,"i"],["severe_cold",113,true,""]])
    compare(Weather.glyph(symbol,code,isDay),letter);
   Weather.current=sample;wait(300);
   const widgets=sheet.children.filter(child=>child.mode!==undefined);
   compare(widgets.map(widget=>widget.mode),["tiny","pill","pill","square","largePill","card","tall","full","full"]);
   console.log("WEATHER_FONT",Weather.frameFontReady,Weather.frameFontFamily);
   widgets.forEach((widget,index)=>widget.grabToImage(result=>result.saveToFile("/tmp/alvarium-weather-widget-"+widget.columns+"x"+widget.rows+".png")));wait(600);
   console.log("WEATHER_WIDGET_RUNTIME_PASS");
  }
 }
 Timer {running:true;interval:5000;onTriggered:{try{test.check();}catch(error){console.log("WEATHER_WIDGET_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
 Component.onCompleted:Colors.exportSystemTheme=false
}
