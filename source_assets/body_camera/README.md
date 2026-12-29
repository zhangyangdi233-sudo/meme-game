# 手持鏡頭

第二層是「走在裡面的人自己拍的」。這裡是那台鏡頭的原始檔，做好的檔案在 `assets/body_camera/`，不需要匯入。

| 檔案 | 用途 |
|---|---|
| `body_lens.glsl` | 鏡頭和感光元件：輕微魚眼、髒污的泛光、慢半拍的曝光、顆粒（`scripts/world/body_lens.gd`） |
| `motion_blur.glsl` | 轉頭和走路時的動態模糊（`scripts/world/motion_blur.gd`，和電梯版同一支） |
| `floor_two_xray.glsl` | 把 X 光框裡的畫面放進還沒過鏡頭的光裡（`scripts/world/floor_two/floor_two_xray.gd`） |
| `lens_dirt.png`、`ghost.png`、`grain.png` | 鏡片上的手印、光斑、顆粒，全部自己畫的 |

數字都跟飯店影片（`source_assets/hotel_backrooms_v1/hotel/finish.py`）一樣。改過之後重新產生（要有畫面，不能加 `--headless`）：

```bash
Godot --path . --script res://tools/build_body_camera.gd
```

晃動在 `scripts/world/body_shake.gd`（走路的幅度量自實拍），把它們裝到鏡頭上的是 `scripts/world/body_camera.gd`，用在第二層的是 `scripts/world/floor_two/floor_two_film.gd`。

測試：`tools/run_tests.sh --filter "body_camera|floor_two"`。
