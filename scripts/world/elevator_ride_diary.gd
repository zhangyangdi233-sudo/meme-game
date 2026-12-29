class_name ElevatorRideDiary
extends RefCounted
## The two days of the diary that are told over the pictures of the elevator's ride (the planner's text, shortened, 2026-12-27): the first in red while the
## eyes open, until it is only broken letters under their stare (the whole page of them: `ElevatorRideBroken`); the second, quietly, while the camera is taken off its wall. It is over before the player
## can walk.

const FIRST := &"march_1"
const BROKEN := &"broken"
const SECOND := &"march_2"
## [from when on it stands there, what], the last one until its end; `ENDS` where that is not left to the ride.
const SAID := {
	FIRST: [
		[0.0, "3月1日"], [0.75, "它们好吵。"], [1.5, "它们说我是疯子、\n原始人。"], [2.6, "我不是。"], [3.25, "它们甚至没有了解我。"],
		[4.15, "就说我是。"], [4.75, "我不是！"], [5.3, "我不是！\n我不是！"],
	],
	BROKEN: [[0.0, "锟斤拷！"]],
	SECOND: [
		[0.35, "3月2日"], [1.35, "我好像晕倒了。\n总感觉有一股血腥味。"], [3.15, "我好像又在梦里出现幻觉了。\n听到了各种各样的声音。"],
		[5.05, "果然没有治好。我还是很奇怪。"], [6.5, "得找艾米医生看看了。"],
	],
}
const ENDS := {SECOND: 8.0}


## What stands there `time` seconds after it began, and since when: [what, seconds], or an empty array.
static func at(day: StringName, time: float) -> Array:
	if day.is_empty() or time >= float(ENDS.get(day, INF)):
		return []
	var found := []
	for row: Array in SAID[day]:
		if time >= float(row[0]):
			found = [row[1], time - float(row[0])]
	return found


## How long what stands there at `time` will stand there still.
static func left(day: StringName, time: float) -> float:
	for row: Array in SAID[day]:
		if float(row[0]) > time:
			return float(row[0]) - time
	return float(ENDS.get(day, INF)) - time
