extends RefCounted
class_name MinigameUI

## 小游戏共用的界面小工具。
##
## 存在的理由：项目默认字体是 Open Sans，**不含中文字形**，
## 直接给 Label 设中文会显示成方块/空白。这里统一用 SystemFont 兜底。
##
## 同时这里存放统一色板。取色依据是游戏的几张过场插画：
## **暖金夕照 + 藕粉花影 + 墨蓝深衣 + 灯笼暖光**。
## 绢白的底子承托内容，墨蓝紫负责文字，胭脂与描金只做点睛。

# ---------------------------------------------------------------- 色板

const PAPER := Color("#f7e9d4")        ## 绢面底色
const PAPER_WARM := Color("#fcf3e4")   ## 受光面
const PAPER_DEEP := Color("#ebd8c4")   ## 暗部
const PAPER_EDGE := Color("#d9c2b0")   ## 折边 / 压痕
const INK := Color("#2f2b41")          ## 正文墨色（偏蓝紫）
const INK_SOFT := Color("#56506b")     ## 次要文字
const INK_FAINT := Color("#8a83a0")    ## 更淡的说明字
const DUSK := Color("#2c2740")         ## 深墨紫，信息卡底色
const DEEP_GREEN := DUSK               ## 旧名保留，指向同一个墨紫
const CREAM := Color("#fcf2e3")        ## 卡片上的绢白字
const SAND := Color("#e9cea9")         ## 暖金提示字
const CINNABAR := Color("#b64a5c")     ## 胭脂，印章与主操作
const JADE := Color("#6f9f92")         ## 青瓷绿，用于「已配对」这类正向状态
const GOLD := Color("#cb9f63")         ## 描金
const WOOD_DARK := Color("#6d3a44")    ## 暗朱木
const PLUM_LINE := Color("#b08a6e")    ## 绢面器物的描边

# ---------------------------------------------------------------- 字体

static var _font: Font = null
static var _serif: Font = null


## 黑体系：正文、按钮
static func font() -> Font:
	if _font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray([
			"Microsoft YaHei",
			"Noto Sans CJK SC",
			"PingFang SC",
			"SimHei",
			"Sans-Serif",
		])
		_font = f
	return _font


## 衬线系：标题、牌面文字，更接近古籍刻本的笔意
static func serif_font() -> Font:
	if _serif == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray([
			"KaiTi",
			"STKaiti",
			"SimSun",
			"Songti SC",
			"Noto Serif CJK SC",
			"Microsoft YaHei",
			"Serif",
		])
		_serif = f
	return _serif


## 递归把所有 Label / Button 的字体换掉（节点树里新加进来的也能覆盖到）
static func apply_font_to_tree(root: Node, f: Font = null) -> void:
	var use := f if f != null else font()
	if root is Label or root is Button or root is RichTextLabel:
		(root as Control).add_theme_font_override("font", use)
	for child in root.get_children():
		apply_font_to_tree(child, use)


# ---------------------------------------------------------------- 控件工厂

static func make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func make_button(text: String, font_size: int = 18) -> Button:
	var button := Button.new()
	button.text = text
	SharedUI.style_button(button)
	button.add_theme_font_override("font", font())
	button.add_theme_font_size_override("font_size", font_size)
	return button


## 纸面按钮：米白纸 + 墨线边，按下像盖了个印
static func make_paper_button(text: String, font_size: int = 18, accent: Color = INK) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", font())
	button.add_theme_font_size_override("font_size", font_size)
	var line := PLUM_LINE
	button.add_theme_stylebox_override("normal", _paper_box(PAPER_WARM, line, 0.0))
	button.add_theme_stylebox_override("hover", _paper_box(PAPER_WARM.lightened(0.30), GOLD, 0.0))
	button.add_theme_stylebox_override("pressed", _paper_box(PAPER_DEEP, CINNABAR, 0.0))
	button.add_theme_stylebox_override("disabled", _paper_box(PAPER_DEEP, INK_FAINT, 0.0))
	button.add_theme_color_override("font_color", accent)
	button.add_theme_color_override("font_hover_color", accent)
	button.add_theme_color_override("font_pressed_color", accent)
	button.add_theme_color_override("font_disabled_color", INK_FAINT)
	button.custom_minimum_size = Vector2(140, 42)
	return button


## 墨绿实心按钮：用于主操作（离开、确认），和书房 HUD 同色
static func make_ink_button(text: String, font_size: int = 18, accent: Color = SAND) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", font())
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_stylebox_override("normal", _paper_box(DEEP_GREEN, accent, 0.0))
	button.add_theme_stylebox_override("hover", _paper_box(DEEP_GREEN.lightened(0.14), accent, 0.0))
	button.add_theme_stylebox_override("pressed", _paper_box(DEEP_GREEN.darkened(0.2), accent, 0.0))
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", CREAM)
	button.custom_minimum_size = Vector2(140, 42)
	return button


static func _paper_box(bg: Color, border: Color, radius: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(radius))
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb


## 墨绿卡片（标签容器）：和书房底部信息卡一个色
static func make_ink_panel(border: Color = SAND) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(DEEP_GREEN.r, DEEP_GREEN.g, DEEP_GREEN.b, 0.90)
	sb.border_color = Color(border.r, border.g, border.b, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	return panel


## 纸面卡片（浅底 + 墨线）：放统计、预览这类内容
static func make_sheet_panel(bg: Color = PAPER_WARM, border: Color = PLUM_LINE) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg.r, bg.g, bg.b, 0.92)
	sb.border_color = Color(border.r, border.g, border.b, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	return panel


## 给颜色调透明度，省得到处写 Color(c.r, c.g, c.b, a)
static func with_alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)


## 秒数格式化成 mm:ss
static func format_time(seconds: float) -> String:
	var total := int(maxf(0.0, seconds))
	return "%02d:%02d" % [total / 60, total % 60]
