package funkin.objects.ui;

import flixel.math.FlxRect;
import funkin.objects.ui.UIDropDownMenu.UIDropDownItem;

typedef UIStyleData =
{
	var bgColor:FlxColor;
	var textColor:FlxColor;
	var bgAlpha:Float;
}

class UIBox extends FlxSpriteGroup
{
	public static final CLICK_EVENT = "uibox_click";
	public static final MINIMIZE_EVENT = "uibox_minimize"; // called on both minimizing and maximizing
	public static final DRAG_EVENT = "uibox_drag";
	public static final DROP_EVENT = "uibox_drop";

	public var tabs(default, null):Array<UITab> = [];

	public var selectedTab(default, set):UITab = null;
	public var selectedIndex(default, set):Int = -1;
	public var selectedName(default, set):String = null;

	public var bg:UIRect;

	public var selectedStyle:UIStyleData = {
		bgColor: 0xFF8000FF,
		textColor: 0xFFF1F1F5,
		bgAlpha: 1
	};
	public var hoverStyle:UIStyleData = {
		bgColor: 0xFF3A3F4F,
		textColor: 0xFFFFFFFF,
		bgAlpha: 0.85
	};
	public var unselectedStyle:UIStyleData = {
		bgColor: 0xFF2A2E39,
		textColor: 0xFFF1F1F5,
		bgAlpha: 0
	};

	public var canMove:Bool = true;
	public var canMinimize(default, set):Bool = true;
	public var isMinimized(default, set):Bool = false;
	public var minimizeOnFocusLost:Bool = false;

	public var border:UIRect;
	public var borderThickness:Int = 1;

	public var shadow:UIRect;
	public var shadowOffset:Int = 3;

	public var headerLine:FlxSprite;

	public var activeTabColor:FlxColor = 0xFF3A3F4F;
	public var inactiveTextColor:FlxColor = 0xFF9CA1B3;

	public var animate:Bool = true;
	public var tabSlideAmount:Float = 8;

	var _openT:Float = 1;
	var _closing:Bool = false;
	var _ready:Bool = false;

	public var scrollable:Bool = true;
	public var wheelStep:Float = 40;
	public var scrollbar:UIRect;

	var _scrollMax:Float = 0;
	var _scrollTrack:Float = 0;
	var _scrollThumb:Float = 0;
	var _thumbDrag:Bool = false;
	var _thumbGrabY:Float = 0;
	var _thumbStartScroll:Float = 0;
	var _clip:FlxRect = new FlxRect();
	var _clipped:Bool = false;

	public var tabIndicator:FlxSprite;

	var _indicatorLeft:Float = 0;
	var _indicatorRight:Float = 0;
	var _indicatorOffsetY:Float = 0;

	public var indicatorHeight:Int = 3;
	public var indicatorLerpSpeed:Float = 0.2;
	public var indicatorInset:Int = 6;

	public var openCloseAnimDuration:Float = 0.12;
	public var tabSwitchPunchAmount:Float = 5;
	public var tabSwitchPunchDecay:Float = 14;

	var _indicatorPunch:Float = 0;

	public function new(x:Float, y:Float, width:Int, height:Int, tabs:Array<String> = null)
	{
		super(x, y);

		shadow = new UIRect(width, height, UIDraw.radius + 2);
		shadow.setPosition(shadowOffset, shadowOffset);
		shadow.color = FlxColor.BLACK;
		shadow.alpha = 0.3;
		add(shadow);

		bg = new UIRect(width, height, UIDraw.radius);
		bg.color = 0xFF1C1F27;
		bg.alpha = 0.94;
		add(bg);

		border = new UIRect(width, height, UIDraw.radius, borderThickness);
		border.color = 0xFF3C3F4D;
		add(border);

		headerLine = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		headerLine.color = 0xFF3C3F4D;
		headerLine.alpha = 0.8;
		add(headerLine);

		scrollbar = new UIRect(4, 24, 2);
		scrollbar.color = UIDraw.border2;
		scrollbar.alpha = 0.85;
		scrollbar.visible = false;

		if (tabs != null)
		{
			for (tab in tabs)
			{
				var createdTab:UITab = new UITab(tab);
				this.tabs.push(createdTab);
				add(createdTab);
			}
		}

		tabIndicator = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		tabIndicator.color = UIDraw.accent;
		tabIndicator.alpha = 1;
		tabIndicator.visible = true;

		resize(width, height);
		selectedIndex = 0;
		forceCheckNext = true;
		snapIndicatorToSelected();
	}

	var _draggingPos:FlxPoint;
	var _draggingPoint:FlxPoint;
	var _pressedBox:Bool = false;
	var _draggingBox:Bool = false;
	var _lastTab:UITab;
	var _lastClick:Float = 0;
	private var isPointer:Bool = false;
	private var isMove:Bool = false;

	public var forceCheckNext:Bool = false;
	public var broadcastBoxEvents:Bool = true;

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (_openT < 1)
		{
			_openT = Math.min(1, _openT + elapsed / openCloseAnimDuration);
			var eased:Float = 1 - (1 - _openT) * (1 - _openT);
			var minimizedH:Float = tabHeight + 20;
			applyBoxHeight(_closing ? FlxMath.lerp(_originalHeight, minimizedH, eased) : FlxMath.lerp(minimizedH, _originalHeight, eased));
			if (_openT >= 1 && _closing)
			{
				_closing = false;
				selectedTab = null;
			}
		}

		if (selectedTab != null && selectedTab.slide != 0)
			selectedTab.slide = (Math.abs(selectedTab.slide) < 0.3) ? 0 : CoolUtil.fpsLerp(selectedTab.slide, 0, 0.25);

		_lastClick += elapsed;
		if (!FlxG.mouse.released && _draggingBox && canMove)
		{
			var newPoint:FlxPoint = FlxG.mouse.getPositionInCameraView(camera);
			setPosition(_draggingPos.x - (_draggingPoint.x - newPoint.x), _draggingPos.y - (_draggingPoint.y - newPoint.y));
		}
		else
		{
			_draggingPos = null;
			_draggingPoint = null;
			_draggingBox = false;
			if (FlxG.mouse.released)
			{
				if (_pressedBox)
					forceCheckNext = true;
				_pressedBox = false;
			}
		}

		for (tab in tabs)
		{
			tab.scrollFactor.set(scrollFactor.x, scrollFactor.y);
			tab.text.scrollFactor.set(scrollFactor.x, scrollFactor.y);
		}
		tabIndicator.scrollFactor.set(scrollFactor.x, scrollFactor.y);
		scrollbar.scrollFactor.set(scrollFactor.x, scrollFactor.y);

		var _ignoreTabUpdate:Bool = false;
		if (forceCheckNext || FlxG.mouse.justMoved || FlxG.mouse.justPressed || FlxG.mouse.justReleased)
		{
			forceCheckNext = false;
			var hasPanel:Bool = bg.visible;
			for (tab in tabs)
			{
				if (UIDraw.mouseOverlaps(tab, camera))
				{
					if (!isMove)
						Mouse.cursor = MouseCursor.POINTER;
					isPointer = true;
					tab.color = hoverStyle.bgColor;
					tab.alpha = (selectedTab == tab) ? 1 : (hasPanel ? hoverStyle.bgAlpha : 0.95);
					tab.text.color = hoverStyle.textColor;

					if (FlxG.mouse.justPressed)
						_pressedBox = true;

					if (visible
						&& !_draggingBox
						&& canMove
						&& _pressedBox
						&& FlxG.mouse.pressed
						&& (Math.abs(FlxG.mouse.deltaScreenX) > 1 || Math.abs(FlxG.mouse.deltaScreenY) > 1))
					{
						_draggingPos = FlxPoint.weak(x, y);
						_draggingPoint = FlxG.mouse.getPositionInCameraView(camera);
						_draggingBox = true;
						if (broadcastBoxEvents)
							UIEventHandler.event(DRAG_EVENT, this);
					}
					if (_draggingBox)
					{
						isMove = true;
						Mouse.cursor = MouseCursor.MOVE;
					}
					else if (isMove)
					{
						isMove = false;
					}

					if (FlxG.mouse.justReleased && canMinimize && _lastClick < 0.15 && selectedTab == tab && _lastTab == selectedTab)
					{
						_ignoreTabUpdate = true;
						isMinimized = !isMinimized;
						_lastClick = 0;
					}

					if (FlxG.mouse.justPressed)
					{
						if (selectedTab != tab)
						{
							isMinimized = false;
							_ignoreTabUpdate = true;
						}
						_lastTab = selectedTab;
						selectedTab = tab;
						_lastClick = 0;
						if (broadcastBoxEvents)
							UIEventHandler.event(CLICK_EVENT, this);
					}
					continue;
				}
				else if (isPointer)
				{
					Mouse.cursor = MouseCursor.DEFAULT;
					isPointer = false;
				}

				var isSelected:Bool = (selectedTab == tab);
				tab.color = isSelected ? activeTabColor : unselectedStyle.bgColor;
				tab.alpha = isSelected ? 1 : (hasPanel ? unselectedStyle.bgAlpha : 0.95);
				tab.text.color = isSelected ? selectedStyle.textColor : inactiveTextColor;
			}
		}

		updateTabIndicator(elapsed);

		if (_ignoreTabUpdate)
		{
			if (broadcastBoxEvents)
				UIEventHandler.event(MINIMIZE_EVENT, this);
		}
		else if (selectedTab != null && !isMinimized)
		{
			updateScroll(selectedTab);
			selectedTab.updateMenu(this, elapsed);
		}

		if (minimizeOnFocusLost && FlxG.mouse.justPressed && !isMinimized && !FlxG.mouse.overlaps(bg, camera) && !UIDraw.mouseOverOverlay())
		{
			isMinimized = true;
			if (broadcastBoxEvents)
				UIEventHandler.event(MINIMIZE_EVENT, this);
		}

		_ready = true;
	}

	inline function viewHeight():Float
		return _originalHeight - tabHeight - 4;

	function updateScroll(tab:UITab):Void
	{
		if (!scrollable || _scrollMax <= 0)
		{
			_thumbDrag = false;
			tab.scrollTarget = tab.scrollY;
			return;
		}

		var mouse:FlxPoint = FlxG.mouse.getPositionInCameraView(camera);
		var overBox:Bool = UIDraw.overlaps(bg, camera);
		var typingInList:Bool = Std.isOfType(UIInputText.focusOn, UIDropDownMenu);

		if (overBox && !typingInList && FlxG.mouse.wheel != 0)
			tab.scrollTarget = FlxMath.bound(tab.scrollTarget - FlxG.mouse.wheel * wheelStep, 0, _scrollMax);

		var barX:Float = bg.x + bg.width - 10 - camera.scroll.x * scrollFactor.x;
		var viewTop:Float = bg.y + tabHeight - camera.scroll.y * scrollFactor.y;
		if (FlxG.mouse.justPressed && overBox && mouse.x >= barX && mouse.y >= viewTop && mouse.y < viewTop + viewHeight())
		{
			_thumbDrag = true;
			_thumbGrabY = mouse.y;
			_thumbStartScroll = tab.scrollY;
			tab.scrollTarget = tab.scrollY;
		}

		if (_thumbDrag)
		{
			if (FlxG.mouse.pressed && _scrollTrack > _scrollThumb)
				tab.scrollTarget = FlxMath.bound(_thumbStartScroll + (mouse.y - _thumbGrabY) * (_scrollMax / (_scrollTrack - _scrollThumb)), 0, _scrollMax);
			else
				_thumbDrag = false;
		}

		var diff:Float = tab.scrollTarget - tab.scrollY;
		if (_thumbDrag || Math.abs(diff) < 0.4)
			tab.scrollY = tab.scrollTarget;
		else
			tab.scrollY = CoolUtil.fpsLerp(tab.scrollY, tab.scrollTarget, 0.3);
	}

	public function applyMenuClip(tab:UITab):Void
	{
		var menu:FlxSpriteGroup = tab.menu;
		var viewH:Float = viewHeight();
		var content:Float = 0;
		for (member in menu.members)
		{
			if (member == null || !member.exists || !member.visible)
				continue;
			content = Math.max(content, bottomOf(member) - menu.y);
		}

		var overflow:Bool = scrollable && viewH > 24 && content > viewH + 2;
		_scrollMax = overflow ? (content - viewH + 6) : 0;
		tab.scrollY = FlxMath.bound(tab.scrollY, 0, _scrollMax);
		tab.scrollTarget = FlxMath.bound(tab.scrollTarget, 0, _scrollMax);
		menu.y = y + tabHeight - tab.scrollY;

		var animating:Bool = (_openT < 1 || tab.slide != 0);
		var clipH:Float = Math.max(0, Math.min(viewH, bg.height - tabHeight - 4));
		menu.y += tab.slide;

		if (overflow || animating)
		{
			_clip.set(0, tab.scrollY - tab.slide, bg.width, clipH);
			menu.clipRect = _clip;
			_clipped = true;
		}
		else if (_clipped)
		{
			menu.clipRect = null;
			_clipped = false;
		}

		scrollbar.visible = overflow && _openT >= 1;
		if (scrollbar.visible)
		{
			_scrollTrack = viewH - 4;
			_scrollThumb = Math.max(24, _scrollTrack * (viewH / content));
			scrollbar.resizeRect(4, Std.int(_scrollThumb));
			scrollbar.x = bg.x + bg.width - 8;
			scrollbar.y = bg.y + tabHeight + 2 + (_scrollTrack - _scrollThumb) * (tab.scrollY / _scrollMax);
			scrollbar.color = _thumbDrag ? UIDraw.accent : UIDraw.border2;
		}
	}

	static function bottomOf(object:FlxSprite):Float
	{
		if (Std.isOfType(object, UIDropDownItem))
			return 0;
		if (Std.isOfType(object, UIDropDownMenu))
			return object.y + 20;

		var picker:UIHSVPicker = Std.downcast(object, UIHSVPicker);
		if (picker != null)
			return picker.y + picker.headerHeight;

		var group:FlxSpriteGroup = Std.downcast(object, FlxSpriteGroup);
		if (group == null)
			return object.y + object.height;

		var bottom:Float = group.y;
		for (member in group.members)
		{
			if (member == null || !member.exists || !member.visible)
				continue;
			bottom = Math.max(bottom, bottomOf(member));
		}
		return bottom;
	}

	function updateTabIndicator(elapsed:Float)
	{
		tabIndicator.visible = true;

		var targetLeft:Float;
		var targetRight:Float;
		var targetY:Float;

		if (selectedTab == null)
		{
			targetLeft = 0;
			targetRight = bg.width;
			targetY = tabHeight - indicatorHeight;
		}
		else
		{
			targetLeft = selectedTab.x - x + indicatorInset;
			targetRight = selectedTab.x - x + selectedTab.width - indicatorInset;
			targetY = (selectedTab.y - y) + selectedTab.height - indicatorHeight;
		}

		_indicatorLeft = CoolUtil.fpsLerp(_indicatorLeft, targetLeft, indicatorLerpSpeed);
		_indicatorRight = CoolUtil.fpsLerp(_indicatorRight, targetRight, indicatorLerpSpeed);
		_indicatorOffsetY = CoolUtil.fpsLerp(_indicatorOffsetY, targetY, indicatorLerpSpeed);

		if (_indicatorPunch > 0.01)
			_indicatorPunch -= _indicatorPunch * tabSwitchPunchDecay * elapsed;
		else
			_indicatorPunch = 0;

		var newWidth:Float = Math.max(1, _indicatorRight - _indicatorLeft);
		var punchedHeight:Float = indicatorHeight + _indicatorPunch;

		tabIndicator.setGraphicSize(Std.int(newWidth), Std.int(punchedHeight));
		tabIndicator.updateHitbox();
		tabIndicator.x = x + _indicatorLeft;
		tabIndicator.y = y + _indicatorOffsetY - _indicatorPunch;
	}

	function snapIndicatorToSelected()
	{
		if (selectedTab == null)
		{
			_indicatorLeft = 0;
			_indicatorRight = bg.width;
			_indicatorOffsetY = tabHeight - indicatorHeight;
		}
		else
		{
			_indicatorLeft = selectedTab.x - x + indicatorInset;
			_indicatorRight = selectedTab.x - x + selectedTab.width - indicatorInset;
			_indicatorOffsetY = (selectedTab.y - y) + selectedTab.height - indicatorHeight;
		}

		tabIndicator.setGraphicSize(Std.int(Math.max(1, _indicatorRight - _indicatorLeft)), indicatorHeight);
		tabIndicator.updateHitbox();
		tabIndicator.x = x + _indicatorLeft;
		tabIndicator.y = y + _indicatorOffsetY;
	}

	override function set_cameras(v:Array<FlxCamera>)
	{
		for (tab in tabs)
			tab.cameras = v;
		if (tabIndicator != null)
			tabIndicator.cameras = v;
		if (scrollbar != null)
			scrollbar.cameras = v;
		return super.set_cameras(v);
	}

	override function set_camera(v:FlxCamera)
	{
		for (tab in tabs)
			tab.camera = v;
		if (tabIndicator != null)
			tabIndicator.camera = v;
		if (scrollbar != null)
			scrollbar.camera = v;
		return super.set_camera(v);
	}

	override function draw()
	{
		super.draw();

		if (tabIndicator != null && tabIndicator.visible)
			tabIndicator.draw();

		if (selectedTab != null && (!isMinimized || _openT < 1))
		{
			selectedTab.drawMenu(this);
			if (scrollbar.visible)
				scrollbar.draw();
		}
	}

	override function destroy()
	{
		tabs = null;
		selectedTab = null;
		if (tabIndicator != null)
		{
			tabIndicator.destroy();
			tabIndicator = null;
		}
		if (scrollbar != null)
		{
			scrollbar.destroy();
			scrollbar = null;
		}
		super.destroy();
	}

	public function addTab(name:String)
	{
		var createdTab:UITab = new UITab(name);
		tabs.push(createdTab);
		add(createdTab);
		updateTabs();

		if (selectedTab == null)
			selectedTab = createdTab;
	}

	public var tabHeight:Int = 20;

	public function updateTabs()
	{
		var wid:Int = Std.int(bg.width / tabs.length);
		headerLine.setGraphicSize(Std.int(bg.width) - 12, 1);
		headerLine.updateHitbox();
		headerLine.x = x + 6;
		headerLine.y = y + tabHeight;
		for (num => tab in tabs)
		{
			tab.x = x + wid * num;
			tab.resize(wid, tabHeight);
			tab.cameras = cameras;
		}
	}

	var _originalHeight:Int = 0;

	public function resize(width:Dynamic, height:Dynamic)
	{
		_originalHeight = height;
		for (sprite in [bg, border, shadow])
			sprite.setGraphicSize(width, height);
		updateTabs();
	}

	private function set_selectedTab(v:UITab)
	{
		if (v != null && v != selectedTab)
		{
			_indicatorPunch = tabSwitchPunchAmount;
			if (animate)
				v.slide = tabSlideAmount;
		}
		forceCheckNext = true;

		if (v != null)
		{
			@:bypassAccessor selectedName = v.name;
			@:bypassAccessor selectedIndex = tabs.indexOf(v);
		}
		else
		{
			@:bypassAccessor selectedName = null;
			@:bypassAccessor selectedIndex = -1;
		}
		return (selectedTab = v);
	}

	private function set_selectedName(v:String)
	{
		if (v == null || v.trim().length < 1)
			selectedTab = null;

		for (tab in tabs)
		{
			if (tab.name == v)
			{
				selectedTab = tab;
				return v;
			}
		}
		return null;
	}

	private function set_selectedIndex(v:Int)
	{
		v = Std.int(Math.max(Math.min(v, tabs.length - 1), -1));
		if (v > -1)
			selectedTab = tabs[v];
		else
			selectedTab = null;
		return v;
	}

	public function getTab(name:String)
	{
		for (tab in tabs)
			if (tab.name == name)
				return tab;

		return null;
	}

	function set_canMinimize(v:Bool)
	{
		isMinimized = false;
		return (canMinimize = v);
	}

	function applyBoxHeight(h:Float):Void
	{
		var w:Float = bg.width;
		for (sprite in [bg, border, shadow])
			sprite.setGraphicSize(w, h);
	}

	function set_isMinimized(v:Bool)
	{
		if (animate && _ready && bg.visible && _originalHeight > tabHeight + 20 && isMinimized != v)
		{
			_closing = v;
			_openT = 0;
			applyBoxHeight(v ? _originalHeight : (tabHeight + 20));
		}
		else
		{
			_closing = false;
			_openT = 1;
			applyBoxHeight(v ? (tabHeight + 20) : _originalHeight);
			if (v)
				selectedTab = null;
		}
		return (isMinimized = v);
	}
}
