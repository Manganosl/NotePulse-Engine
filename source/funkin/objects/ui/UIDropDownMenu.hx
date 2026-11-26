package funkin.objects.ui;

import funkin.objects.ui.UIBox.UIStyleData;

class UIDropDownMenu extends UIInputText
{
	public static final CLICK_EVENT = "dropdown_click";

	public var list(default, set):Array<String> = [];
	public var button:FlxSprite;
	public var listBg:UIRect;
	public var onSelect:Int->String->Void;

	public var selectedIndex(default, set):Int = -1;
	public var selectedLabel(default, set):String = null;

	var _curFilter:Array<String>;
	var _itemWidth:Float = 0;

	public function new(x:Float, y:Float, list:Array<String>, callback:Int->String->Void, ?width:Float = 100)
	{
		super(x, y);
		if (list == null)
			list = [];

		_itemWidth = width - 4;
		setGraphicSize(width, 20);
		updateHitbox();
		textObj.y += 2;

		button = UIDraw.glyph(new FlxSprite(behindText.width + 1, 0), 'chevron', 20);
		add(button);

		listBg = new UIRect(1, 1, UIDraw.radius - 1);
		listBg.color = UIDraw.panel;
		listBg.visible = false;
		insert(1, listBg);

		scrollbar = new UIRect(4, 16, 2);
		scrollbar.color = UIDraw.border2;

		onSelect = callback;

		onChange = function(old:String, cur:String)
		{
			if (old != cur)
			{
				var query:String = cur.toLowerCase();
				_curFilter = this.list.filter(function(str:String) return str.toLowerCase().indexOf(query) >= 0);
				showDropDown(true, 0, _curFilter);
			}
		}
		unfocus = function()
		{
			showDropDown(false);
		}

		for (option in list)
			addOption(option);

		selectedIndex = 0;
		showDropDown(false);
	}

	function set_selectedIndex(v:Int)
	{
		selectedIndex = v;
		if (selectedIndex < 0 || selectedIndex >= list.length)
			selectedIndex = -1;

		@:bypassAccessor selectedLabel = list[selectedIndex];
		text = (selectedLabel != null) ? selectedLabel : '';
		return selectedIndex;
	}

	function set_selectedLabel(v:String)
	{
		var id:Int = list.indexOf(v);
		if (id >= 0)
		{
			@:bypassAccessor selectedIndex = id;
			selectedLabel = v;
			text = selectedLabel;
		}
		else
		{
			@:bypassAccessor selectedIndex = -1;
			selectedLabel = null;
			text = '';
		}
		return selectedLabel;
	}

	var _items:Array<UIDropDownItem> = [];

	public var curScroll:Int = 0;

	public var maxVisibleRows:Int = 8;
	public var wheelStep:Float = 36;
	public var scrollSmoothing:Float = 0.3;
	public var scrollbar:UIRect;

	public var openDuration:Float = 0.145;
	public var openSlide:Float = 6;

	var _openT:Float = 1;
	var _animTop:Float = 0;
	var _open:Bool = false;
	var _contentH:Float = 0;
	var _viewH:Float = 0;
	var _viewTop:Float = 0;
	var _rowH:Float = 20;
	var _scrollPx:Float = 0;
	var _scrollTarget:Float = 0;
	var _overflow:Bool = false;
	var _thumbDrag:Bool = false;
	var _thumbGrabY:Float = 0;
	var _thumbStart:Float = 0;
	var _thumbH:Float = 0;
	var _trackH:Float = 0;
	var _itemW:Float = -1;
	var _clip:flixel.math.FlxRect = new flixel.math.FlxRect();
	var _pt:FlxPoint = FlxPoint.get();
	private var isPointer:Bool = false;

	inline function easeOut(t:Float):Float
		return 1 - (1 - t) * (1 - t);

	inline function maxScroll():Float
		return Math.max(0, _contentH - _viewH);

	override function keepFocusOnClick():Bool
		return _open && listBg.visible && UIDraw.overlaps(listBg, camera, true);

	override function update(elapsed:Float)
	{
		var lastFocus = UIInputText.focusOn;
		super.update(elapsed);

		if (_destroyed || !exists)
			return;

		if (UIDraw.overlaps(button, camera))
		{
			isPointer = true;
			Mouse.cursor = MouseCursor.POINTER;
		}
		else if (isPointer)
		{
			isPointer = false;
			Mouse.cursor = MouseCursor.DEFAULT;
		}
		if (FlxG.mouse.justPressed)
		{
			if (UIDraw.overlaps(button, camera))
			{
				button.animation.play('pressed', true);
				if (lastFocus != this)
					UIInputText.focusOn = this;
				else if (UIInputText.focusOn == this)
					UIInputText.focusOn = null;
			}
		}
		else if (FlxG.mouse.released && button.animation.curAnim != null && button.animation.curAnim.name != 'normal')
			button.animation.play('normal', true);

		if (lastFocus != UIInputText.focusOn)
		{
			showDropDown(UIInputText.focusOn == this);
		}
		else if (UIInputText.focusOn == this && _open)
		{
			UIDraw.setOverlay(this, listBg);
			if (_openT < 1)
			{
				_openT = Math.min(1, _openT + elapsed / openDuration);
				positionItems();
			}
			updateListScroll(elapsed);
		}
	}

	function updateListScroll(elapsed:Float):Void
	{
		if (!_overflow)
			return;

		var limit:Float = maxScroll();
		var wheel:Int = FlxG.mouse.wheel;
		if (FlxG.keys.justPressed.UP)
			wheel++;
		if (FlxG.keys.justPressed.DOWN)
			wheel--;
		if (wheel != 0)
			_scrollTarget = FlxMath.bound(_scrollTarget - wheel * wheelStep, 0, limit);

		var mouse:FlxPoint = FlxG.mouse.getPositionInCameraView(camera);
		if (FlxG.mouse.justPressed && UIDraw.overlaps(listBg, camera, true))
		{
			listBg.getScreenPosition(_pt, camera);
			if (mouse.x >= _pt.x + listBg.width - 14)
			{
				_thumbDrag = true;
				_thumbGrabY = mouse.y;
				_thumbStart = _scrollPx;
				_scrollTarget = _scrollPx;
			}
		}

		if (_thumbDrag)
		{
			if (FlxG.mouse.pressed && _trackH > _thumbH)
				_scrollTarget = FlxMath.bound(_thumbStart + (mouse.y - _thumbGrabY) * (limit / (_trackH - _thumbH)), 0, limit);
			else
				_thumbDrag = false;
		}

		var last:Float = _scrollPx;
		if (_thumbDrag || Math.abs(_scrollTarget - _scrollPx) < 0.4)
			_scrollPx = _scrollTarget;
		else
			_scrollPx = CoolUtil.fpsLerp(_scrollPx, _scrollTarget, scrollSmoothing);

		if (_scrollPx != last)
			positionItems();
	}

	function positionItems():Void
	{
		var p:Float = easeOut(_openT);
		_animTop = _viewTop - (1 - p) * openSlide;
		listBg.y = _animTop - 1;
		listBg.alpha = p;
		bg.alpha = p;

		for (item in _items)
		{
			if (item.listOffset < 0)
			{
				item.active = item.visible = false;
				continue;
			}

			var h:Float = item.bg.height;
			item.x = bg.x + 2;
			item.y = _animTop + item.listOffset - _scrollPx;
			item.fade = p;

			var inView:Bool = (item.y + h > _animTop && item.y < _animTop + _viewH);
			item.active = item.visible = inView;
			if (inView)
				item.forceNextUpdate = true;
		}
	}

	function applyClip():Void
	{
		for (item in _items)
		{
			if (!item.visible)
				continue;

			var whole:Bool = (item.y >= _animTop && item.y + item.bg.height <= _animTop + _viewH + 0.5);
			if (whole)
			{
				if (item.clipRect != null)
					item.clipRect = null;
			}
			else
			{
				_clip.set(0, _animTop - item.y, item.bg.width + 8, _viewH);
				item.clipRect = _clip;
			}
		}
	}

	override function draw()
	{
		if (_open && listBg.visible)
		{
			clipRect = null;
			applyClip();
		}
		super.draw();

		if (_open && _overflow && listBg.visible)
		{
			var limit:Float = maxScroll();
			_trackH = _viewH - 4;
			_thumbH = Math.max(16, _trackH * (_viewH / _contentH));
			scrollbar.resizeRect(4, Std.int(_thumbH));
			scrollbar.x = listBg.x + listBg.width - 7;
			scrollbar.y = _animTop + 2 + (_trackH - _thumbH) * (limit > 0 ? _scrollPx / limit : 0);
			scrollbar.alpha = easeOut(_openT);
			scrollbar.color = _thumbDrag ? UIDraw.accent : UIDraw.border2;
			scrollbar.cameras = cameras;
			scrollbar.scrollFactor.copyFrom(scrollFactor);
			scrollbar.draw();
		}
	}

	override function destroy()
	{
		UIDraw.releaseOverlay(this, true);
		scrollbar = flixel.util.FlxDestroyUtil.destroy(scrollbar);
		_pt = flixel.util.FlxDestroyUtil.put(_pt);
		super.destroy();
	}

	public function showDropDown(vis:Bool = true, scroll:Int = 0, onlyAllowed:Array<String> = null)
	{
		if (!vis)
		{
			text = selectedLabel;
			_curFilter = null;
			_open = false;
			_openT = 1;
			_thumbDrag = false;
			_overflow = false;

			for (item in _items)
			{
				item.active = item.visible = false;
				item.fade = 1;
				if (item.clipRect != null)
					item.clipRect = null;
			}

			bg.setGraphicSize(bg.width, 20);
			bg.alpha = 1;
			listBg.alpha = 1;
			listBg.visible = false;
			UIDraw.releaseOverlay(this);
			return;
		}

		var wasOpen:Bool = _open;
		_open = true;

		if (!wasOpen)
		{
			_openT = 0;
			if (text != null && text.length > 0)
			{
				selectIndex = 0;
				caretIndex = text.length;
			}
			else
			{
				selectIndex = -1;
				caretIndex = 0;
			}
		}

		var offset:Float = 0;
		var eligible:Int = 0;
		for (item in _items)
		{
			if (onlyAllowed != null && !onlyAllowed.contains(item.label))
			{
				item.listOffset = -1;
				continue;
			}
			item.listOffset = offset;
			offset += item.bg.height;
			eligible++;
		}

		_contentH = offset;
		_rowH = (eligible > 0) ? offset / eligible : 20;
		_viewH = Math.min(_contentH, maxVisibleRows * _rowH);
		_overflow = _contentH > _viewH + 0.5;

		var itemW:Float = _itemWidth - (_overflow ? 8 : 0);
		if (itemW != _itemW)
		{
			_itemW = itemW;
			for (item in _items)
				item.setWidth(itemW);
		}

		var limit:Float = maxScroll();
		if (!wasOpen)
		{
			var selectedItem:UIDropDownItem = (selectedIndex >= 0 && selectedIndex < _items.length) ? _items[selectedIndex] : null;
			_scrollTarget = (selectedItem != null && selectedItem.listOffset >= 0) ? (selectedItem.listOffset - (_viewH - _rowH) * 0.5) : 0;
		}
		else
			_scrollTarget = scroll * _rowH;
		_scrollTarget = FlxMath.bound(_scrollTarget, 0, limit);
		_scrollPx = _scrollTarget;
		curScroll = Std.int(_scrollTarget / _rowH);

		for (num => item in _items)
			item.isSelected = (num == selectedIndex);

		var listTop:Float = behindText.y + behindText.height;
		_viewTop = listTop + 1;
		bg.setGraphicSize(bg.width, _viewTop + _viewH - behindText.y + 2);
		listBg.setGraphicSize(bg.width - 2, _viewTop + _viewH - listTop);
		listBg.setPosition(bg.x + 1, listTop);
		listBg.visible = true;
		UIDraw.setOverlay(this, listBg);

		positionItems();
	}

	public var broadcastDropDownEvent:Bool = true;

	function clickedOn(num:Int, label:String)
	{
		selectedIndex = num;
		showDropDown(false);
		if (onSelect != null)
			onSelect(num, label);

		if (_destroyed || !exists)
			return;

		if (broadcastDropDownEvent)
			UIEventHandler.event(CLICK_EVENT, this);
	}

	function addOption(option:String)
	{
		@:bypassAccessor list.push(option);
		var curID:Int = list.length - 1;
		var item:UIDropDownItem = cast recycle(UIDropDownItem, () -> new UIDropDownItem(1, 1, this._itemWidth), true);
		item.cameras = cameras;
		item.label = option;
		item.visible = item.active = false;
		item.onClick = function() clickedOn(curID, option);
		item.forceNextUpdate = true;
		_items.push(item);
		insert(2, item);
	}

	function set_list(v:Array<String>)
	{
		var selected:String = selectedLabel;
		showDropDown(false);

		for (item in _items)
			item.kill();

		_items = [];
		list = [];
		for (option in v)
			addOption(option);

		if (selectedLabel != null)
			selectedLabel = selected;
		return v;
	}
}

class UIDropDownItem extends FlxSpriteGroup
{
	public var hoverStyle:UIStyleData = {
		bgColor: 0xFF3A3F4F,
		textColor: 0xFFFFFFFF,
		bgAlpha: 1
	};
	public var normalStyle:UIStyleData = {
		bgColor: 0xFF3A3F4F,
		textColor: 0xFFB8BCCB,
		bgAlpha: 0
	};

	public var selectedStyle:UIStyleData = {
		bgColor: 0xFF6D28D9,
		textColor: 0xFFE9D5FF,
		bgAlpha: 0.45
	};
	public var textPadding:Float = 4;
	public var isSelected:Bool = false;
	public var listOffset:Float = -1;
	public var fade:Float = 1;

	public var bg:UIRect;
	public var text:FlxText;

	public function new(x:Float = 0, y:Float = 0, width:Float = 100)
	{
		super(x, y);

		bg = new UIRect(Std.int(width), 20, UIDraw.radius - 2);
		add(bg);

		text = new FlxText(0, 0, width - textPadding, 8);
		text.color = 0xFFF1F1F5;
		add(text);
	}

	public function setWidth(w:Float):Void
	{
		bg.setGraphicSize(w, bg.height);
		text.fieldWidth = w - textPadding;
	}

	public var onClick:Void->Void;
	public var forceNextUpdate:Bool = false;

	private var isPointer:Bool = false;

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (FlxG.mouse.justMoved || FlxG.mouse.justPressed || forceNextUpdate)
		{
			var overlapped:Bool = (UIDraw.overlaps(bg, camera, true));

			var style = overlapped ? hoverStyle : (isSelected ? selectedStyle : normalStyle);
			bg.color = style.bgColor;
			text.color = style.textColor;
			bg.alpha = style.bgAlpha * fade;
			text.alpha = fade;
			forceNextUpdate = false;

			if (overlapped)
			{
				isPointer = true;
				Mouse.cursor = MouseCursor.POINTER;
				if (FlxG.mouse.justPressed && onClick != null)
				{
					onClick();

					if (!exists)
						return;
				}
			}
			else if (isPointer)
			{
				isPointer = false;
				Mouse.cursor = MouseCursor.DEFAULT;
			}
		}

		text.x = bg.x + textPadding;
		text.y = bg.y + bg.height / 2 - text.height / 2;
	}

	public var label(default, set):String;

	function set_label(v:String)
	{
		label = v;
		text.text = v;
		bg.setGraphicSize(bg.width, text.height + 6);
		return v;
	}
}
