extends RefCounted

const STUDY := "res://art/memory_stories/study_hd.png"
const CHEST := "res://art/memory_stories/frames_hd/letter_chest.png"
const SHEN := "res://art/tide/hd/reading.png"
const SHEN_LOOKS_UP := "res://art/tide/hd/07.png"
const GU_READING := "res://art/tide/hd/01.png"
const PAPER := "res://art/tide/hd/drawing.png"
const DELIVERY := "letter_delivery"
const ANNOTATION := "letter_annotation"
const CANDLE := "letter_candle"
const CORRIDOR := "letter_corridor"
const CORRIDOR_GU := "letter_corridor_gu"
const CORRIDOR_SHEN := "letter_corridor_shen"
const DEPARTURE := "letter_departure"
const RESOLUTION := "letter_resolution"

const DISCOVERY := [
	["旁白", "木匣里没有贵重之物，只有几封没有寄出的信。纸张保存得并不好，边角已经泛黄。", CHEST, "微缩书房 · 旧木匣"],
	["沈知微", "这字……", RESOLUTION, "微缩书房 · 旧木匣"],
	["旁白", "他写了很多次。每一次，都在落款之前停下。", CANDLE, "微缩书房 · 旧木匣"],
]
const PAST := [
	["旁白", "天色将暗。沈知微坐在书案前核对账册，桌上堆着几摞待处理的文书。", STUDY, "沈家书房 · 傍晚"],
	["侍女", "小姐，这是今日送来的书。说是您前些日子托人寻的那一本。", DELIVERY, "沈家书房 · 傍晚"],
	["沈知微", "倒是省了我不少工夫。是谁送来的？", SHEN_LOOKS_UP, "沈家书房 · 傍晚"],
	["侍女", "送书的人只说是书肆那边整理出来的，并未留下姓名。", DELIVERY, "沈家书房 · 傍晚"],
	["旁白", "她将批注夹回书中。那笔迹清秀而有力，她却没有认出来。", ANNOTATION, "沈家书房 · 傍晚"],
	["信笺", "知微：近日听闻你常在书房忙至深夜。沈家的事情固然重要，也不必事事亲力亲为。若觉得累，便歇一歇。", CANDLE, "顾家书房 · 深夜"],
	["顾清辞", "你大约不喜欢听这些。", CANDLE, "顾家书房 · 深夜"],
	["信笺", "前些日子你问过的书，我已经寻到了。若有空，便来看看。", ANNOTATION, "顾家书房 · 深夜"],
	["顾清辞", "若她知道是我，反倒又要多想了。", CANDLE, "顾家书房 · 深夜"],
	["旁白", "他看着空白的落款处，最后将折好的信放进木匣底层。", CHEST, "顾家书房 · 深夜"],
	["顾清辞", "昨夜又忙到很晚？", CORRIDOR, "廊下 · 次日"],
	["沈知微", "近日事情多，过些时日便好了。", CORRIDOR_SHEN, "廊下 · 次日"],
	["顾清辞", "你总说过些时日。", CORRIDOR_GU, "廊下 · 次日"],
	["沈知微", "总不能因为忙，就将事情搁下。", CORRIDOR_SHEN, "廊下 · 次日"],
	["顾清辞", "我没有让你搁下。只是想告诉你，偶尔也可以把事情交给别人。", CORRIDOR_GU, "廊下 · 次日"],
	["沈知微", "我知道。你不必总替我操心。", CORRIDOR_SHEN, "廊下 · 次日"],
	["旁白", "她继续向前。顾清辞看着她的背影，手里还留着替她接下的那册文书。", DEPARTURE, "廊下 · 次日"],
	["顾清辞", "好，不操心。", DEPARTURE, "廊下 · 次日"],
]
const NOTES := [
	[["信笺", "夜深了，记得添衣。", CANDLE, "第一封 · 添衣"], ["旁白", "顾清辞提笔写下这一句，又迟迟没有落款。", CANDLE, "第一封 · 添衣"]],
	[["信笺", "前些日子你问过的书，我已经寻到了。若有空，便来看看。", ANNOTATION, "第二封 · 寻书"], ["沈知微", "原来那些书页上的批注，是你写的。", SHEN, "第二封 · 寻书"]],
	[["信笺", "若得空，可愿暂放下手边的事，出去走一走？", GU_READING, "第三封 · 旧约"], ["旁白", "他停笔良久，还是将信折了起来。", CHEST, "第三封 · 旧约"]],
	[["信笺", "若你觉得累，便来找我。", CHEST, "最后一封 · 归匣"], ["沈知微", "你从来没有问过我，是不是很累。你只是……把能做的都做了。", RESOLUTION, "最后一封 · 归匣"]],
]

enum Item { COAT, BOOK, WALK, STAY, WAX, INK, RAIN, COPPER }
enum Relation { BEFORE, THEN, NEIGHBORS, SEPARATE }

const LETTER_NAMES := ["添衣", "寻书", "邀约", "来找我"]
const TRACE_NAMES := ["灯蜡", "夹页墨印", "檐雨痕", "铜扣青痕"]
const TRACE_DETAILS := [
	"纸上凝着一点烛泪。灯下写久了，偶尔会有蜡落下来。",
	"一小段批注反印在纸背。信笺曾夹在书里，墨还没有干透。",
	"纸角有一圈淡淡的水线。檐下的风会把雨送进廊里。",
	"折口有一点青绿色，是信纸擦过旧木匣铜扣时留下的。",
]

const CLUES := [
	{"name": "烛台蜡印", "quote": "带灯蜡的那封刚收好，下一封就临时夹进了书里，纸背沾了夹页墨印。",
		"left": Item.WAX, "right": Item.INK, "relation": Relation.THEN},
	{"name": "裁纸边", "quote": "「寻书」和「邀约」两张裁自同一页。顾清辞记得两封是连着写的，一封写罢就写了另一封。",
		"left": Item.BOOK, "right": Item.WALK, "relation": Relation.NEIGHBORS},
	{"name": "檐下雨记", "quote": "先有纸角被檐雨打湿。铜扣上的青绿，是之后收别的信时才擦到另一封上的。",
		"left": Item.RAIN, "right": Item.COPPER, "relation": Relation.BEFORE},
	{"name": "更鼓札", "quote": "写「添衣」时，廊外仍听得见更鼓。过后才落雨，有一张纸因而湿了纸角。",
		"left": Item.COAT, "right": Item.RAIN, "relation": Relation.BEFORE},
	{"name": "案边小札", "quote": "先是劝她添衣，后来才写成「若你觉得累，便来找我」。他又记下一句「若她知道是我，反倒又要多想了。」",
		"left": Item.COAT, "right": Item.STAY, "relation": Relation.BEFORE},
	{"name": "送书回帖", "quote": "「寻书」笺一直压在镇纸下，纸角未湿。送书到沈府的人照他的嘱咐，只交书，没留他的姓名。",
		"left": Item.BOOK, "right": Item.RAIN, "relation": Relation.SEPARATE},
	{"name": "木匣夹签", "quote": "写有「若你觉得累，便来找我」的那张，只在案上折过，从未夹进书里。",
		"left": Item.STAY, "right": Item.INK, "relation": Relation.SEPARATE},
]
const CAUSES := ["没找到能递信的人", "怕她因收到自己的信而为难", "知微已经回信婉拒"]
const CAUSE := 1
const EVIDENCE := [4, 5]

const RECOGNITION := [
	["沈知微", "难怪书送到了，落款却还是空的。你怕我连这份心意，也当成一件非回不可的事。", RESOLUTION, "灯下辨笺"],
]
const ECHO := [
	["旁白", "书房中的烛火忽然亮起。顾清辞的影像坐在书案前，像是又一次准备写信。", CANDLE, "记忆回响 · 书案"],
	["顾清辞（回忆影像）", "知微，若有一日你不必再顾虑那么多，想去哪里？", CANDLE, "记忆回响 · 书案"],
	["沈知微（前世）", "等忙完这一阵再说吧。", SHEN_LOOKS_UP, "记忆回响 · 书案"],
	["顾清辞", "好。那便等你忙完。", GU_READING, "记忆回响 · 书案"],
	["沈知微", "你总说等我。可我从来没有告诉你，究竟要等到什么时候。", RESOLUTION, "微缩书房 · 回声渐远"],
]
const ENDING := [
	["旁白", "有些话并不是没有说出口，而是有人怕说出口之后，会成为另一个人的负担。", CHEST, "微缩书房 · 未寄之笺"],
	["沈知微", "顾清辞，这一次，我想亲自听你说。", RESOLUTION, "微缩书房 · 未寄之笺"],
]
