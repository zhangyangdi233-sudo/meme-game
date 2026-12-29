# 隔牆的人聲：來源與授權
第二層「聽」用的三段人聲（`wall_low`、`wall_high`、`wall_two`）取自 LibriVox 的中文朗讀，全部是公有領域（Public Domain Mark 1.0），可以商用，不需要署名；這裡記下來源以便查證。只取其中二、三十秒。

| 用在 | 朗讀 | 朗讀者 | 來源 |
|---|---|---|---|
| `wall_low`（值班室、電話那頭），也是爭吵的其中一人 | 《牛郎織女傳》第三回 | Guomin Do | https://archive.org/details/cowherd_and_weaver_girl_2007_librivox |
| `wall_high`（孩子） | 魯迅《狂人日記》 | Jing Li | https://archive.org/details/call_to_arms_jl_librivox |
| `wall_two`（爭吵的另一人） | 魯迅《長明燈》 | Tina Ding | https://archive.org/details/panghuang_1910_librivox |

做法在 `make_voices.py`：每 0.135 秒倒放一小段，語調和呼吸還在，但聽不出任何一個字，再濾成隔著門板的聲音。遊戲裡浮出來的字是我們自己寫的，跟朗讀的內容無關。

重做：把三個檔案轉成單聲道 wav（`cowherd.wav`、`madman.wav`、`ding.wav`）放進一個資料夾，然後
`python make_voices.py <資料夾> <輸出>`，再跑 `build_sounds.gd`。
