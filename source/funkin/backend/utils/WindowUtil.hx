package funkin.backend.utils;

import openfl.Lib;
import lime.app.Application;
import funkin.backend.utils.helpers.CppBackend;
import funkin.backend.utils.helpers.FunkinRatioScaleMode;
import lime.ui.Window;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.StageScaleMode;
import openfl.events.Event;

using StringTools;

enum abstract MessageBoxIcon(Int) {
	var MB_ICONWARNING = 0x00000030;
	var MB_ICONINFORMATION = 0x00000040;
	var MB_ICONQUESTION = 0x00000020;
	var MB_ICONERROR = 0x00000010;
	var MB_NONE = 0x00;
}

enum abstract MessageBoxType(Int) {
	var MB_ABORTRETRYIGNORE = 0x00000002;
	var MB_CANCELTRYCONTINUE = 0x00000006;
	var MB_HELP = 0x00004000;
	var MB_OKCANCEL = 0x00000001;
	var MB_RETRYCANCEL = 0x00000005;
	var MB_YESNO = 0x00000004;
	var MB_YESNOCANCEL = 0x00000003;
	var MB_OK = 0x00000000;
}

class WindowUtil {
	public static var monitorResolutionWidth(get, never):Float;
	public static var monitorResolutionHeight(get, never):Float;

	public static var onClosing:Void->Void;
	public static var onEditorClosing:Void->Void;
	public static var preventClose:Bool = false;

	public static var defaultAppTitle(get, never):String;

	public static function get_monitorResolutionWidth():Float 
		return openfl.system.Capabilities.screenResolutionX;
	
	public static function get_monitorResolutionHeight():Float 
		return openfl.system.Capabilities.screenResolutionY;
	
	public static function get_defaultAppTitle():String 
		return Application.current.meta['name'];

	public static inline function init() {
		Lib.application.window.onClose.add(function () {
			if(onClosing != null) onClosing();
			if(onEditorClosing != null) onEditorClosing();
			if(preventClose) Lib.application.window.onClose.cancel();
		});
	}

	public static function getCenterMonitorPoint():FlxPoint
		return FlxPoint.get(monitorResolutionWidth/2, monitorResolutionHeight/2);
	
	public static function getWindow(?win:Window):Window
		return win != null ? win : Application.current.window;
	
	public static function setTitle(?arg:String, append:Bool = false, ?win:Window){
		if (arg == null) arg = defaultAppTitle;
		
		var w = getWindow(win);
		if (append) w.title += arg;
		else w.title = arg;
	}
	
	public static function setGameDimensions(width:Int, height:Int, cameras:Array<FlxCamera>){
    	var newWidth:Int = width;
    	var newHeight:Int = height;

    	for (camera in cameras){
        	camera.width = newWidth;
        	camera.height = newHeight;
    	}

    	if (!FlxG.fullscreen){
        	FlxG.resizeWindow(newWidth, newHeight);
        	var win = getWindow();
        	win.x = Std.int((monitorResolutionWidth - newWidth) / 2);
       		win.y = Std.int((monitorResolutionHeight - newHeight) / 2);
    	}

    	var s = new FunkinRatioScaleMode();
    	s.width = newWidth;
    	s.height = newHeight;
    	FlxG.scaleMode = s;
	}
	
	public static function centerWindowOnPoint(?point:FlxPoint, ?win:Window){
		var w = getWindow(win);
		w.x = Std.int(point.x - (w.width / 2));
		w.y = Std.int(point.y - (w.height / 2));
	}
	
	public static function getCenterWindowPoint(?win:Window):FlxPoint {
		var w = getWindow(win);
		return FlxPoint.get(w.x + (w.width / 2), w.y + (w.height / 2));
	}

	public static function redrawWindowHeader(?win:Window){
		var w = getWindow(win);
		w.borderless = true;
		w.borderless = false;
    }

	public static function createWindow(title:String = "Window", width:Int = 480, height:Int = 270, background:Int = 0x000000):Window {
		var win = Application.current.createWindow({
			title: title,
			width: width,
			height: height,
			resizable: true,
			context: { background: background }
		});
		if(win == null) return null;

		var stage:Stage = (cast win:openfl.display.Window).stage;
		if(stage != null) stage.scaleMode = StageScaleMode.NO_SCALE;

		return win;
	}

	@:access(flixel.FlxCamera)
	public static function sendCameraToWindow(cam:FlxCamera, win:Window, matchMainView:Bool = true):Void {
		if (cam == null || win == null) return;

		var stage:Stage = (cast win : openfl.display.Window).stage;
		if (stage == null) return;

		var oldParent = cam.flashSprite.parent;
		var oldIndex = oldParent != null ? oldParent.getChildIndex(cam.flashSprite) : -1;

		var lefa = new Sprite();
		lefa.addChild(cam.flashSprite);
		stage.addChild(lefa);

		var layout = function(?_:Dynamic) {
			var sw = stage.stageWidth > 0 ? stage.stageWidth : win.width;
			var sh = stage.stageHeight > 0 ? stage.stageHeight : win.height;
			var camW = cam._scrollRect.scrollRect.width * cam.flashSprite.scaleX;
			var camH = cam._scrollRect.scrollRect.height * cam.flashSprite.scaleY;
			if (camW <= 0 || camH <= 0) return;

			var vx = cam.flashSprite.x - camW / 2;
			var vy = cam.flashSprite.y - camH / 2;
			var vw = camW;
			var vh = camH;

			if (matchMainView) {
				var x0 = Math.max(vx, -FlxG.game.x);
				var y0 = Math.max(vy, -FlxG.game.y);
				var x1 = Math.min(vx + camW, FlxG.stage.stageWidth - FlxG.game.x);
				var y1 = Math.min(vy + camH, FlxG.stage.stageHeight - FlxG.game.y);
				if (x1 - x0 <= 0 || y1 - y0 <= 0) return;
				vx = x0;
				vy = y0;
				vw = x1 - x0;
				vh = y1 - y0;
			}

			var s = Math.min(sw / vw, sh / vh);
			lefa.scrollRect = new openfl.geom.Rectangle(vx, vy, vw, vh);
			lefa.scaleX = lefa.scaleY = s;
			lefa.x = (sw - vw * s) / 2;
			lefa.y = (sh - vh * s) / 2;
		};
		layout();
		stage.addEventListener(Event.RESIZE, layout);
		stage.addEventListener(Event.ENTER_FRAME, layout);

		win.onClose.add(function() {
			stage.removeEventListener(Event.RESIZE, layout);
			stage.removeEventListener(Event.ENTER_FRAME, layout);
			lefa.scrollRect = null;
			if (cam.flashSprite.parent == lefa) lefa.removeChild(cam.flashSprite);
			if (oldParent != null) {
				var i = oldIndex < 0 ? oldParent.numChildren : Std.int(Math.min(oldIndex, oldParent.numChildren));
				oldParent.addChildAt(cam.flashSprite, i);
			}
		});
	}

	public static function createWindowWithCamera(cam:FlxCamera, title:String = "Camera", width:Int = 480, height:Int = 270):Window {
		var win = createWindow(title, width, height);
		sendCameraToWindow(cam, win);
		return win;
	}

	#if (cpp && windows)
	static inline function handleOf(?win:Window):Float {
		var w = getWindow(win);
		return w != null ? w.nativeHandle : 0;
	}

	public static function obtainRAM():Int
		return CppBackend.obtainRAM();

	public static function setColorTransparent(col:Int, ?win:Window)
		CppBackend.setWindowColorKey(col, handleOf(win));

	public static function resetWindowColorTransparency(?win:Window)
		CppBackend.resetWindowColorKey(handleOf(win));

	public static function setWindowTransparent(?win:Window)
		CppBackend.setWindowTransparency(handleOf(win));

	public static function resetWindowTransparency(?win:Window)
		CppBackend.resetWindowTransparency(handleOf(win));
	
	//Detects if you are currently using a certain version of windows
	public static function hasWindowsVersion(vers:String = "10"){
		if(lime.system.System.platformLabel.contains(vers)) return true;
		return false;
	}

	public static function setAlwaysOnTop(bool:Bool, ?win:Window):Bool
		return CppBackend.setWindowTopmost(bool, handleOf(win));

	public static function setDarkMode(?win:Window)
		CppBackend.setWindowColorMode(true, handleOf(win));
	
	public static function setLightMode(?win:Window)
		CppBackend.setWindowColorMode(false, handleOf(win));
	
	public static function setWindowColorMode(isDarkMode:Bool = false, redrawHeader:Bool = false, ?win:Window){
		CppBackend.setWindowColorMode(isDarkMode, handleOf(win));
		
		if(redrawHeader) redrawWindowHeader(win);
	}

	public static function setWindowBorderColor(color:Array<Int>, setHeader:Bool = true, setBorder:Bool = false, ?win:Window){
		if(color != null)
			CppBackend.setWindowBorderColor([color[0], color[1], color[2], color[3]], setHeader, setBorder, handleOf(win));
		else
			CppBackend.setWindowBorderColor([-1, -1, -1, -1], setHeader, setBorder, handleOf(win));
	}
	
	public static function setWindowTitleColor(color:Array<Int>, ?win:Window){
		if(color != null)
			CppBackend.setWindowTitleColor([color[0], color[1], color[2], color[3]], handleOf(win));
		else
			CppBackend.setWindowTitleColor([-1, -1, -1, -1], handleOf(win));
	}
	
	public static function makeMessageBox(title:String, text:String, ?icon:MessageBoxIcon = MB_ICONINFORMATION, ?msgType:MessageBoxType = MB_OK, ?win:Window) {
		if(title != null && text != null) return CppBackend.makeMessageBox(title, text, icon, msgType, handleOf(win));
		else {
			trace('Error: "title" or "text" parameter is null.');
			return 0;
		}
	}

	public static function showConsole(){
		CppBackend.allocConsole();
	}

	public static function isWine():Bool {
		return CppBackend.detectWine();
	}

	public static function isAdmin():Bool {
		return CppBackend.isRunningAsAdmin();
	}

	public static function screenShot(path:String) {
		return CppBackend.windowsScreenShot(path);
	}

	public static function beep(freq:Int, duration:Int) 
		CppBackend.beep(freq, duration);

	public static function setWindowVisibility(visible:Bool, ?win:Window)
		CppBackend.setWindowVisible(visible, handleOf(win));

	public static function setTaskbarVisibility(visible:Bool)
		CppBackend.hideTaskbar(visible);

	public static function setWallpaper(path:String)
		sys.thread.Thread.create(() -> CppBackend.setWallpaper(path));  // Does this fix the massive lag spike? Maybe

	public static function getWallpaper():String
		return CppBackend.getWallpaper();

	public static function setDesktopIconsVisibility(visible:Bool)
		CppBackend.hideDesktopIcons(visible);

	#else

	public static function obtainRAM():Int {return 0;}
	public static function setColorTransparent(col:Int, ?win:Window){}
	public static function resetWindowTransparency(?win:Window){}
	public static function setWindowTransparent(?win:Window){}
	public static function resetWindowColorTransparency(?win:Window){}
	public static function hasWindowsVersion(vers:String = "10"){return false;}
	public static function setDarkMode(?win:Window){}
	public static function setLightMode(?win:Window){}
	public static function setWindowColorMode(isDarkMode:Bool = false, redrawHeader:Bool = false, ?win:Window){}
	public static function setWindowBorderColor(color:Array<Int>, setHeader:Bool = true, setBorder:Bool = false, ?win:Window){}
	public static function setWindowTitleColor(color:Array<Int>, ?win:Window){}
	public static function makeMessageBox(title:String, text:String, ?icon:MessageBoxIcon = MB_ICONINFORMATION, ?msgType:MessageBoxType = MB_OK, ?win:Window){return 0;}
	public static function showConsole(){}
	public static function isWine():Bool {return false;}
	public static function isAdmin():Bool {return false;}
	public static function screenShot(path:String){return "";}
	public static function beep(freq:Int, duration:Int){}
	public static function setWindowVisibility(visible:Bool, ?win:Window){}
	public static function setTaskbarVisibility(visible:Bool){}
	public static function setWallpaper(path:String){}
	public static function getWallpaper():String {return "";}
	public static function setDesktopIconsVisibility(visible:Bool){}
	#end
}