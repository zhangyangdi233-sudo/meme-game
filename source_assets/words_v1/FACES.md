# 晚報上的人臉

報上的人臉一律用找來的素材，不自己畫。三張都不是真人：兩張是電腦生成的臉，一張是蠟像頭；都是公有領域，來源頁在 2026-12-26 看過。

| 用在 | 檔案 | 來源（Wikimedia Commons 檔名） | 作者 | 授權 |
|---|---|---|---|---|
| `news_1` 夢見同一張臉 | `faces/morph.jpg` | Male facial morphology.jpg | Sxologist（AI 生成） | 公有領域 |
| `news_2` 貓臉老太太 | `faces/wax_head.png`（只裁出一個蠟像頭） | 13-10-22, exposition de la coiffure à Luna Park – btv1b530959953.jpg | Agence Rol，1922，法國國家圖書館 | 公有領域 |
| `news_3` 妻子不是我的妻子 | `faces/pair.jpg`（用右邊那位） | Male and female deepfake.jpg | Vahan03（AI 生成，照片裡的人不存在） | 公有領域 |

`make_faces.py` 只改一點點，印出來是粗網點：

- `news_1`：左右臉是同一半，眼珠比正常深。
- `news_2`：只有一隻眼睛反光。
- `news_3`：左邊沒動，右邊的眼睛和嘴角各大一點。

`news_4` 的月台沒有人，是 `make_photos.py` 畫的。

重做：`python make_faces.py`，再用 Godot 跑 `build_photos.gd`。
