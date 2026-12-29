# 電梯 v1

依兩段實拍影片（`IMG_6545.MOV` 車廂內、`IMG_6546.MOV` 乘場）重建的電梯，作為序章白光門後的轉場空間。

## 檔案

| 檔案 | 內容 |
| --- | --- |
| `Elevator_Whitebox_v1.blend` | Blender 場景，含五個觀察鏡頭（`View_*`）與開關門動畫 |
| `build_elevator_whitebox.py` | 從零重建 `.blend`、`.glb`，並烘焙光照原始檔 |
| `tone_light.py` | 把光照原始檔調成遊戲用的光照圖：曝光、反差、白平衡、去噪點 |
| `make_stickers.py`、`stickers/` | 監視器告示貼紙（做舊、做髒）、面板小字與圖集，出處見 `stickers/SOURCE.md` |
| `make_surfaces.py` | 從實拍影片取出金色壁板與地毯的可拼接貼圖，並產生拉絲鋼與共用污漬圖 |
| `grime/` | 污漬、刮痕、水痕遮罩（CC0），出處見 `grime/SOURCE.md` |
| `assets/chapter1/Elevator_Whitebox_v1.glb` | 遊戲用模型 |
| `assets/chapter1/Elevator_Whitebox_v1_light.png` | 彩色光照圖（匯入時不壓縮、不產生 mipmap，否則接縫會滲黑） |
| `assets/chapter1/Elevator_Stickers_v1.png` | 貼紙圖集 |
| `assets/chapter1/Elevator_GoldPanel_v1.png`、`_Carpet_`、`_BrushedSteel_`、`_Grime_` | 壁板、地毯、拉絲鋼、污漬 |

材質數值在 `scripts/world/elevator_car.gd` 的 `SURFACES`，顯示在 `shaders/elevator_surface.gdshader`。

## 重建

```bash
D=source_assets/blender_elevator_v1; A=assets/chapter1
python $D/make_stickers.py <照片資料夾> $A/Elevator_Stickers_v1.png $D/stickers/atlas.json
python $D/make_surfaces.py <影片靜幀資料夾> $A
<Blender 5.3> -b --factory-startup --python $D/build_elevator_whitebox.py -- \
  $D/Elevator_Whitebox_v1.blend $A/Elevator_Whitebox_v1.glb /tmp/elevator_light_raw.npz \
  $A/Elevator_Stickers_v1.png $D/stickers/atlas.json
python $D/tone_light.py /tmp/elevator_light_raw.npz $A/Elevator_Whitebox_v1_light.png
```

Blender 那步約需 5 分鐘，路徑請用絕對路徑；其餘需要 numpy、OpenCV、Pillow。只改明暗時，重跑 `tone_light.py` 就夠了。
影片靜幀不放進專案：畫面的反射裡有人臉。`make_surfaces.py` 只取沒有人的壁板與地毯。

## 與實物的差異

- 樓層簡化為 1、2、3，按鈕改為單欄；第 4 層的位置先以空白蓋板預留，`Hidden_4F_Button` 收著 4 號鈕與樓層燈。
- 影片中每個貼紙的位置都換成監視器告示。
- 車廂深度取 1.15 m：影片裡看到的範圍 1.15–1.35 m 都說得通。
- 依實拍尺寸建好後，再放大 7.5%、門洞加寬到 0.98 × 2.15 m（`fit`），好讓電梯門直接嵌進遊戲的門洞。按鈕面板、貼紙與監視器只移動、不變形。
- 拿掉乘場的大理石門框，門邊只留金屬框；大理石牆面只在白盒檢視器裡出現。
- 光照是烘焙的，不鏽鋼與壁板的反光是在 shader 裡用簡化的車廂（牆、地板、頂燈）算出來的，不會映出玩家。
- 面板的廠牌與原本的警語沒有照抄，改成一般的用途、積載、定員與注意文字。

## 座標

原點是門洞正中的地面，落在金屬門框的正面；Godot 中 x 橫越門洞、z 朝玩家，車廂在 z < 0。
