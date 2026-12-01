extends RefCounted
class_name AncientTheme

## 《守望·永昌》小游戏统一美术基准。
##
## 取色与字号来自美术需求：深暮紫 / 烟霞紫 / 暮光粉 / 香槟金 / 暖灯金 /
## 宣纸白 / 墨棕。需求文档以 1920×1080 为设计基准，本项目实际视口是
## 1080×608（同为 16:9，等比 0.5625），所以字号一律按 0.5625 折算。
##
## 这里只放「值」和「工厂」，所有绘制笔法在 AncientDecor。

# ---------------------------------------------------------------- 色彩

const DUSK := Color("#29243D")          ## 深暮紫：面板底
const DUSK_DEEP := Color("#1C1829")     ## 更深的压边与遮罩
const DUSK_SOFT := Color("#352E4C")     ## 面板受光面
const HAZE := Color("#655476")          ## 烟霞紫：背景过渡
const BLUSH := Color("#D8A3B5")         ## 暮光粉：桃花与环境光
const CHAMPAGNE := Color("#D9B782")     ## 古典香槟金：边框装饰
const LAMP := Color("#FFD79A")          ## 暖灯金：交互高亮
const PAPER := Color("#F5E9D6")         ## 宣纸白：正文与卡面
const PAPER_DEEP := Color("#E6D4B8")    ## 宣纸暗部
const INK_BROWN := Color("#493831")     ## 墨棕：古物纹理
const INK := Color("#3A3040")           ## 正文墨色
const JADE := Color("#6E9C8E")          ## 青玉绿：正向状态
const ROUGE := Color("#B4555F")         ## 胭脂红：警示与印章

## 文字层级
const TEXT := Color("#F5E9D6")
const TEXT_SOFT := Color("#D6C7BD")
const TEXT_DIM := Color("#9C8E92")

# ---------------------------------------------------------------- 字号（已折算）

const F_TITLE := 26       ## 对应 1920 下的 46
const F_PANEL := 15       ## 面板标题
const F_VALUE := 17       ## 数据数值
const F_BODY := 12        ## 普通文字
const F_HINT := 10        ## 操作说明
const F_BUTTON := 14

# ---------------------------------------------------------------- 尺寸

const RADIUS := 6.0       ## 面板圆角
const CUT := 10.0         ## 切角边长
const BORDER := 1.0       ## 细金边宽度


# ---------------------------------------------------------------- 字体

static var _title: Font = null
static var _body: Font = null


## 标题：优先霞鹜文楷，退到楷体，再退宋体——都是手写或刻本笔意
static func title_font() -> Font:
	if _title == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray([
			"LXGW WenKai",
			"霞鹜文楷",
			"KaiTi",
			"STKaiti",
			"Kaiti SC",
			"SimSun",
			"Songti SC",
			"Noto Serif CJK SC",
			"Microsoft YaHei",
		])
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		_title = f
	return _title


## 正文：宋体优先，清晰度优先于笔意
static func body_font() -> Font:
	if _body == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray([
			"SimSun",
			"Songti SC",
			"Noto Serif CJK SC",
			"Microsoft YaHei",
			"PingFang SC",
			"Noto Sans CJK SC",
			"Sans-Serif",
		])
		_body = f
	return _body


# ---------------------------------------------------------------- 面板样式

## 半透明暮紫面板：给 Label 容器用的 StyleBox
static func panel_box(bg: Color = Color(0.16, 0.14, 0.24, 0.82), border: Color = CHAMPAGNE, radius: int = int(RADIUS)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	box.shadow_color = Color(0.06, 0.05, 0.10, 0.45)
	box.shadow_size = 6
	return box


## 数据卡：比主面板更暗一点，让数值浮出来
static func stat_box() -> StyleBoxFlat:
	var box := panel_box(Color(0.13, 0.11, 0.20, 0.78), Color(0.85, 0.72, 0.51, 0.42), 5)
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 5.0
	box.content_margin_bottom = 5.0
	box.shadow_size = 3
	return box


# ---------------------------------------------------------------- 便利

static func alpha(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


static func format_time(seconds: float) -> String:
	var total := int(maxf(0.0, seconds))
	return "%02d:%02d" % [total / 60, total % 60]
