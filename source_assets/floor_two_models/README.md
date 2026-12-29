# 第二層的真實模型

第二層每一塊的模型、材質和光都在 Blender 裡做，再變成 Godot 的資源。遊戲只讀 `assets/floor_two/`、`assets/floor_two_way/`、`shaders/floor_two_real/`、`shaders/floor_two_way/`，不讀這個資料夾。

| 資料夾 | 內容 |
|---|---|
| `pieces/` | 每一塊的建模程式（一個檔一塊）：`plain` 走廊和路口、`twist` 擰歪的走廊、`flips` 倒過來的走廊和消失的路、`doors_narrow` 全是門的走廊和變窄的走廊、`room` 客房、`hall`＋`tower` 大廳和電梯、`lobby` 前室、`machine`＋`machine_fall` 販賣機和掉下來的藥瓶、`trolley` 醫院推車、`props_hotel`、`props_signs`、`props_words` 道具、牌子和可以拆的字、`odd` 不對勁的小東西、`empty` 空房間、`monkeys` 三不猴 |
| `spec/` | 每一塊的設計說明 |
| `textures/` | 畫貼圖的程式。貼圖本身有 2.3 GB，沒有放進來：在主專案的 `exports/第二層製作備份_20261225/` 裡最新一份 `更新_…/floor2/tex` |
| `bake/` | 組裝、烘光、打包的程式 |
| `by_hand/` | 手寫的著色器（地毯、玻璃、窗、鏡子、水） |
| `maze_lib.py`、`assemble.py`、`look.sh`、`check.py`、`plan.json` | 共用的工具：零件庫、組成一整層、看圖、檢查破洞和重疊的面、平面 |

牆、門、天花板、燈、客房和窗的做法用的是影片那一套（`source_assets/hotel_backrooms_v1/hotel/`），這裡只接著用。平面和規則在 `scripts/world/floor_two/floor_two_plan.gd`、`floor_two_rules.gd`。

## 從模型到遊戲

1. `assemble.py` 把所有零件組成四個狀態：`right`（改正以後）、`wrong`（改正以前）、`flange`（擰歪的走廊的斷面）、`storey`（天井上下的樓層）。
2. `bake/bake_light.py` 用 Cycles 烘光。先 `--stage geometry`（把面排進頁裡），再 `--stage light`（算光）；兩步分開是為了省記憶體。顯示卡記憶體不夠時 Cycles 只會交出黑的一頁，程式會認出來重算。
3. `bake/seen.py`、`bake/pack_level.py` 算出哪裡看得到哪盞燈，再把光打包。
4. `bake/mats_to_godot.py` 把 Blender 的材質翻成 Godot 的著色器，`by_hand/` 裡有的用手寫的。
5. `bake/even_out.py` 把留在平整牆面上的雜訊抹平（遇到影子就停），`bake/along.py` 沿著天花板的線腳抹平，`bake/unshade.py` 補掉烘光時樓層號留在門上的影子。`tools/build_floor_two_models.gd` 做成遊戲的資源。需要顯示卡，不需要開編輯器，也不要在專案裡跑 `--import`。
6. 每次重做模型以後，再跑這幾支：
   - `tools/build_floor_two_papers.gd`：六張西夏字紙條，照 `FloorTwoPlan.SLIPS` 的位置放好、算好那裡的光。搬動紙條也要重跑。
   - `tools/build_floor_two_wall_lamps.gd`：把掛在天花板的出口牌改成牆腳的小燈（同一塊板子縮小，加上照在地毯上的光），門牌上原本的字換成房號。
   - `tools/build_floor_two_leaves.gd`：從客房門 `room_door` 再做兩片門板。`room_door_left` 兩面對調，給從另一邊看的門用（字不會左右相反）；`room_door_lit` 兩面都是走廊的光，給向走廊打開的門用。
   - `tools/press_doors_back.gd`：走廊的門背有五扇比客房的牆厚 2 公分，會在房間牆角露出黑條，把它們壓回牆裡。
   - `tools/build_floor_two_bare_corners.gd` 和 `bare_corners.py`：猴子被拿走以後，把牠烘在牆上的影子補掉。三個步驟寫在檔頭；重新烘光就要重做。
   重做會把 `board`、`exit_lamp_*`、`word_*` 這幾件也做回來；遊戲不用它們，刪掉。紅水的材質 `real/materials/mc_pool.res` 的數字也會變回原來的，要再寫一次（`by_hand/mc_pool.json` 旁邊的 `mc_pool_now.json`）。
7. 藥瓶怎麼掉：`tools/build_floor_two_fall.gd`；聲音：`tools/build_way_sounds.gd`；沒有電梯的大廳那段長走廊的盡頭：`tools/cut_hotel_end.gd`；六種樣子的光：`tools/build_floor_two_looks.gd`。

程式裡的路徑指向製作時的暫存資料夾，重做前要先改成自己的。

## 量光的尺

照到燈的白牆大約是 0.02（線性亮度），燈是 3000 K；攝影機的曝光和白平衡在 `scripts/world/body_lens.gd`。所有零件都用這把尺，所以拍它們的人要設 `pieces.own_curve = false`。
