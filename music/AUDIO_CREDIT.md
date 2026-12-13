# 背景音乐来源

- 曲名：Forget Me Not（looped version）
- 作者：Kistol
- 作品页：https://opengameart.org/content/forget-me-not
- 页面许可：CC0 1.0，https://creativecommons.org/publicdomain/zero/1.0/
- 原音频：https://opengameart.org/sites/default/files/forget_me_not_in_f_major_looped.ogg
- 下载核验日期：2026-11-15
- 署名：Music by Kistol.
- 修改：音频原字节保留，不剪辑、不转码。仅在游戏播放时调整音量并启用循环。
- 客观属性：Ogg Vorbis，44,100 Hz，双声道，124.1 秒。

本目录只含这一首背景音乐；原有程序合成音效保持不变。音乐和音效分别设置，音乐开关/音量跨启动保存。许可页面的 HTML 留证仅在仓库外本地保存，不参与运行或本分支公开内容。

## 春日笺 · v1.1

本篇 18 个关卡及尾声使用为本作编写的 19 段循环器乐，存放在 `spring/music`。01–06 为小禾，07–12 为阿榆，13–18 为同行，19 为尾声。主菜单及其他篇章仍播放上面列出的 Kistol 作品。

旋律、和声、节奏与音色合成代码均保存在 `tools/compose_spring.py` 中。采用钢琴、竖琴、长笛、钢片琴、弦乐和贝司的合成音色，无外部采样。混响尾音绕回开头。安装 NumPy、SciPy 并将 FFmpeg 加入 PATH 后，在工程根目录执行 `python3 tools/compose_spring.py` 可重新渲染并覆盖这 19 个 Ogg Vorbis 文件（32 kHz 双声道）。游戏直接读取音频，无需安装上述工具。
