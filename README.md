# 🎬 video-speed — 视频加速工具

快速加速/减速视频，支持单文件和批量处理。

## 功能

- ⚡ 单文件加速/减速（0.25x ~ 100x）
- 📁 批量处理整个目录
- 🎵 音频同步调整（自动链式 atempo）
- 🎯 高质量 H.264 编码
- 📊 处理进度和统计

## 快速开始

```bash
# 单文件 — 2x 加速
./video-speed.sh input.mp4

# 单文件 — 4x 加速
./video-speed.sh input.mp4 4

# 单文件 — 慢放
./video-speed.sh input.mp4 0.5

# 批量处理 — 加速整个目录
./video-batch-speed.sh ./lectures/ 2

# 批量处理 — 指定输出目录
./video-batch-speed.sh ./lectures/ 3 ./fast-videos/
```

## 依赖

- `ffmpeg`（核心处理）
- `bc`（数学计算）
- `ffprobe`（视频信息读取）

## 适用场景

- 📚 网课/讲座快速过一遍
- 🎮 游戏录像加速回放
- 📹 监控录像快进查看
- 🎬 视频素材预处理

## 项目结构

```
.
├── video-speed.sh           # 单文件加速脚本
├── video-batch-speed.sh     # 批量加速脚本
└── README.md
```
