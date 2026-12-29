# 第二層白盒

從網頁定案版（`research_notes/第二層迷宮設計/`）搬進 Godot 的第二層。

搬進來以後改過，和網頁版不再一樣（網頁版沒有跟著改）：

- 大廳的尺寸和飯店地圖（`hotel_dims.py`）一樣：遠牆 y = 10.2、天井寬 6.4。
- 玩家從大廳右邊外面的小前廳進來，推開防火門走進第一個路口；走遠又沒回頭看的時候，門才關上，不再開。不再從電梯走出來。
- 大廳沒有捲門，繞天井一圈都能走。右邊的口是關著的防火門，左邊還是鐵柵。
- 出口沒修好以前一直背對玩家，只有從有柵門的那一側才能修好。
- 第一台販賣機在路口 (-1,8)、清潔車在 (-4,7)，和第二台販賣機一樣，每個人都一定會經過。
- 三尊三不猴，和一個手機地圖上沒有的空房間（路口 (1,5) 的左邊）。

試走：遊戲只有一個啟動檔 `电梯版/开始游戏.command`，玩的時候按 F9 可以直接到第二層的任何一段。只看白盒開 `scenes/tools/floor_two_viewer.tscn`。

| 檔案 | 用途 |
|---|---|
| `maze.js`、`whitebox.js` | 從網頁版來的平面和模型（大廳尺寸改過），光已經烘在頂點上 |
| `export.js` | 把每一塊寫成檔案，並產生 `pieces.json`（名字、尺寸、擺法） |
| `signs.c`、`signs.png` | 出口牌子的圖，和畫它的程式 |
| `../../tools/build_floor_two_whitebox.gd` | 把上面的檔案做成 `assets/floor_two/whitebox/*.res`，並合成暫用的聲音 |

重新產生（不需要開編輯器，也不要在這個專案跑 `--import`）：

```bash
node source_assets/floor_two_whitebox/export.js /tmp/floor_two
```

```bash
Godot --headless --path . --script res://tools/build_floor_two_whitebox.gd -- /tmp/floor_two
```

只重做其中幾塊（不動牌子和聲音），把名字寫在後面：

```bash
Godot --headless --path . --script res://tools/build_floor_two_whitebox.gd -- /tmp/floor_two maze
```

有幾份清單在 `maze.js`（畫面）和 `floor_two_plan.gd`（擋路、地圖）各有一份，要一起改，改完重做 `maze`、`lobby`、`lobby_door`：

| 是什麼 | `maze.js` | `floor_two_plan.gd` |
|---|---|---|
| 路口認路用的東西 | `LAND` | `LANDMARKS` |
| 三不猴 | `STATUE` | `STATUES` |
| 前廳、櫃子、門 | `LOBBY` | `LOBBY`、`LOBBY_BOX`、`LOBBY_HINGE`、`LOBBY_LEAF` |
| 地圖上沒有的房間 | `EMPTY` | `EMPTY_ROOM`、`EMPTY_WALLS`、`EMPTY_OPENS` |

前廳和大廳有一部分疊在同一個地方，所以程式一次只畫其中一個。

真的模型放 `assets/floor_two/models/<名字>.tscn`（或 `.scn`、`.glb`），放進去就會取代白盒的那一塊，沒放的繼續用白盒。

只重做暫用的聲音：

```bash
Godot --headless --path . --script res://tools/build_floor_two_whitebox.gd -- sounds
```

測試：`tools/run_tests.sh --filter floor_two`（平面、規則、走完全程、畫面、手持鏡頭、X 光教學六個檔）。

X 光教學（走到第一個不對勁的地方才出現，學會就不再出現）：步驟在 `scripts/world/floor_two/floor_two_lesson.gd`，畫面在 `scripts/ui/floor_two_lesson_panel.gd`，句子在 `scripts/ui/floor_two_words.gd`。
