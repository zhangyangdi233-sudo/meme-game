class_name FloorTwoWords
extends RefCounted
## Everything floor two says to the player, in one place: the X-ray's lesson (FloorTwoLesson), the keys it shows
## (FloorTwoRules.hint), its lines (FloorTwoRules.line) and the phone's. The way out is always called 出口, whatever it is.
## Written in the game's source language; whoever draws a sentence asks `said` for it in the language that is played in.

## The lesson: step or slip, and what is said when it is over -> the key beside the sentence (a letter, "mouse", "hands" or
## "done") and the sentence.
const LESSON := {
	&"look": ["mouse", "这里不对劲。停下来，看一看"],
	&"raise": ["X", "按住，举起方框"],
	&"aim": ["mouse", "把方框对准不对劲的地方"],
	&"hold": ["X", "按住别动，等边框跑满一圈"],
	&"go": ["W", "它留在这里了，走进去"],
	&"tapped": ["X", "要一直按住，别松手"],
	&"early": ["X", "松早了。再按住，等边框跑满"],
	&"moved": ["X", "站稳，别动"],
	&"off": ["mouse", "偏了。移回不对劲的地方"],
	&"taught": ["done", "学会了。哪里不对劲，就框住哪里"],
}
## The same for whoever makes the frame with their hands before a camera; what is not here is as above.
const LESSON_BY_HAND := {
	&"raise": ["hands", "双手比一个框，举到镜头前"],
	&"aim": ["hands", "把框移到不对劲的地方"],
	&"hold": ["hands", "举着别动，等边框跑满一圈"],
	&"tapped": ["hands", "要一直举着，别放下"],
	&"early": ["hands", "放早了。再举起来，等边框跑满"],
	&"moved": ["hands", "站稳，别动"],
	&"off": ["hands", "偏了。移回不对劲的地方"],
}
const SKIP := ["空格", "按住跳过"]
## Hint -> the keys, whether they are held down already, and what they do.
const HINTS := {
	&"move": [["W", "A", "S", "D"], false, "走，移动鼠标看四周"],
	&"take": [["F"], false, "拿起手机"],
	&"x": [["X"], false, "按住"],
	&"over": [["X"], false, "一张照不穿。再叠一张"],
	&"sign": [["X"], false, "按住，看牌子"],
	&"phone": [["X"], false, "按住，看手机"],
	&"keep": [["X"], true, "别动"],
	&"aim": [["X"], true, "框住不对劲的地方"],
	&"go": [["W"], false, "走进去"],
	&"another": [["X"], true, "松开再按，就是另一种电影"],
	&"wall": [["X"], true, "按住别动，墙会打开。松开再按，就是另一种电影"],
}
## The same for whoever makes the frame with their hands before a camera; what is not here is as above.
const HINTS_BY_HAND := {
	&"x": [["hands"], false, "双手比一个框"],
	&"over": [["hands"], false, "一张照不穿。再叠一张"],
	&"keep": [["hands"], true, "举着别动"],
	&"aim": [["hands"], true, "框住不对劲的地方"],
	&"another": [["hands"], true, "双手合起来再张开，就是另一种电影"],
	&"wall": [["hands"], true, "举着别动，墙会打开。双手合起来再张开，就是另一种电影"],
}
const LINES := {
	&"small": "太小了，进不去。变回正常大小。",
	&"behind": "出口一直背对着你。绕到有栅门的那边。",
}
## What the phone says for a moment.
const PHONE := {
	"find_exit": "找到出口",
	"map_changed": "地图更新了",
	"locating": "重新定位…",
}
const MAP := "地图"
const CLOCK := "23:47"
const STOREY := "10 楼"
const GOAL := "目标：出口"
const EXPLORED := "已探索 %d%%"
const AWAY := "直线 %d 米"
const ENDED := "%d 分 %02d 秒，走了 %d 米，地图画出 %d%%"

## The same sentences in the game's other two languages.
const IN := {
	"ja": {
		"这里不对劲。停下来，看一看": "ここ、何かおかしい。立ち止まって、よく見て",
		"按住，举起方框": "押したまま、枠をかざす",
		"把方框对准不对劲的地方": "枠をおかしい所に合わせる",
		"按住别动，等边框跑满一圈": "押したまま動かない。枠が一周するまで",
		"它留在这里了，走进去": "ここに残った。中へ入る",
		"要一直按住，别松手": "押し続けて。離さない",
		"松早了。再按住，等边框跑满": "離すのが早い。もう一度、枠が一周するまで",
		"站稳，别动": "止まって、動かない",
		"偏了。移回不对劲的地方": "ずれた。おかしい所に戻す",
		"学会了。哪里不对劲，就框住哪里": "覚えた。おかしい所は、枠で囲む",
		"双手比一个框，举到镜头前": "両手で枠を作って、カメラの前へ",
		"把框移到不对劲的地方": "枠をおかしい所へ動かす",
		"举着别动，等边框跑满一圈": "そのまま動かない。枠が一周するまで",
		"要一直举着，别放下": "上げたまま、下ろさない",
		"放早了。再举起来，等边框跑满": "下ろすのが早い。もう一度、枠が一周するまで",
		"空格": "スペース",
		"按住跳过": "長押しでスキップ",
		"走，移动鼠标看四周": "歩く。マウスで見回す",
		"拿起手机": "スマホを取る",
		"按住": "長押し",
		"一张照不穿。再叠一张": "一枚では透けない。もう一枚重ねる",
		"按住，看牌子": "長押しで標識を見る",
		"按住，看手机": "長押しでスマホを見る",
		"别动": "動かない",
		"框住不对劲的地方": "おかしい所を囲む",
		"走进去": "中へ入る",
		"松开再按，就是另一种电影": "離してもう一度押すと、別の映画になる",
		"按住别动，墙会打开。松开再按，就是另一种电影": "押し続けると壁が開く。離してもう一度押すと、別の映画になる",
		"双手比一个框": "両手で枠を作る",
		"举着别动": "そのまま動かない",
		"双手合起来再张开，就是另一种电影": "両手を合わせてまた開くと、別の映画になる",
		"举着别动，墙会打开。双手合起来再张开，就是另一种电影": "そのまま動かないと壁が開く。両手を合わせてまた開くと、別の映画になる",
		"太小了，进不去。变回正常大小。": "小さすぎて入れない。普通の大きさに戻る。",
		"出口一直背对着你。绕到有栅门的那边。": "出口はずっと背を向けている。格子戸のある側へ回る。",
		"找到出口": "出口を探す",
		"地图更新了": "地図を更新した",
		"重新定位…": "位置を確認中…",
		"地图": "地図",
		"10 楼": "10 階",
		"目标：出口": "目的地：出口",
		"已探索 %d%%": "探索 %d%%",
		"直线 %d 米": "直線 %d m",
		"%d 分 %02d 秒，走了 %d 米，地图画出 %d%%": "%d 分 %02d 秒、%d m 歩いた。地図は %d%%",
	},
	"en": {
		"这里不对劲。停下来，看一看": "Something is wrong here. Stop and look",
		"按住，举起方框": "Hold to raise the frame",
		"把方框对准不对劲的地方": "Put the frame on what is wrong",
		"按住别动，等边框跑满一圈": "Hold it and keep still until the edge closes",
		"它留在这里了，走进去": "It stays here now. Walk in",
		"要一直按住，别松手": "Keep holding. Don't let go",
		"松早了。再按住，等边框跑满": "Too soon. Hold again until the edge closes",
		"站稳，别动": "Stand still",
		"偏了。移回不对劲的地方": "Off the mark. Back to what is wrong",
		"学会了。哪里不对劲，就框住哪里": "That is all. Whatever is wrong, frame it",
		"双手比一个框，举到镜头前": "Make a frame with both hands before the camera",
		"把框移到不对劲的地方": "Move the frame onto what is wrong",
		"举着别动，等边框跑满一圈": "Hold it up and keep still until the edge closes",
		"要一直举着，别放下": "Keep it up. Don't lower it",
		"放早了。再举起来，等边框跑满": "Too soon. Raise it again until the edge closes",
		"空格": "Space",
		"按住跳过": "Hold to skip",
		"走，移动鼠标看四周": "Walk. Look round with the mouse",
		"拿起手机": "Take the phone",
		"按住": "Hold",
		"一张照不穿。再叠一张": "One is not enough. Lay another over it",
		"按住，看牌子": "Hold to look at the sign",
		"按住，看手机": "Hold to look at the phone",
		"别动": "Keep still",
		"框住不对劲的地方": "Frame what is wrong",
		"走进去": "Walk in",
		"松开再按，就是另一种电影": "Let go and press again for another film",
		"按住别动，墙会打开。松开再按，就是另一种电影": "Keep holding and the wall opens. Let go and press again for another film",
		"双手比一个框": "Make a frame with both hands",
		"举着别动": "Hold it still",
		"双手合起来再张开，就是另一种电影": "Close your hands and open them again for another film",
		"举着别动，墙会打开。双手合起来再张开，就是另一种电影": "Hold it still and the wall opens. Close your hands and open them again for another film",
		"太小了，进不去。变回正常大小。": "Too small to go through. Back to its normal size.",
		"出口一直背对着你。绕到有栅门的那边。": "The exit has its back to you. Go round to the side with the gate.",
		"找到出口": "Find the exit",
		"地图更新了": "Map updated",
		"重新定位…": "Locating…",
		"地图": "Map",
		"10 楼": "Floor 10",
		"目标：出口": "Goal: exit",
		"已探索 %d%%": "Explored %d%%",
		"直线 %d 米": "%d m away",
		"%d 分 %02d 秒，走了 %d 米，地图画出 %d%%": "%d min %02d s, %d m walked, %d%% of the map drawn",
	},
}


## The language the game is played in: "zh", "ja" or "en".
static func language() -> String:
	var code := TranslationServer.get_locale().left(2)
	return code if IN.has(code) else "zh"


## A sentence of this page in that language.
static func said(sentence: String) -> String:
	var spoken: Dictionary = IN.get(language(), {})
	return spoken.get(sentence, sentence)
