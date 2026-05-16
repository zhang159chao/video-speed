#!/usr/bin/env bash
# ============================================
# video-speed.sh — 视频加速/减速工具
# 用法: ./video-speed.sh <视频文件> [倍速] [输出文件]
# 示例:
#   ./video-speed.sh input.mp4           # 默认 2x 加速
#   ./video-speed.sh input.mp4 3         # 3x 加速
#   ./video-speed.sh input.mp4 0.5       # 0.5x 减速（慢放）
#   ./video-speed.sh input.mp4 2 out.mp4 # 指定输出文件名
# ============================================

set -euo pipefail

# --- 颜色 ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# --- 帮助信息 ---
usage() {
    echo -e "${CYAN}🎬 视频加速/减速工具${NC}"
    echo ""
    echo "用法: $0 <视频文件> [倍速] [输出文件]"
    echo ""
    echo "参数:"
    echo "  视频文件    输入视频路径（支持 mp4/mkv/avi/mov 等）"
    echo "  倍速        加速倍数，默认 2（支持 0.5~100）"
    echo "  输出文件    可选，默认为 原文件名_speedNx.ext"
    echo ""
    echo "示例:"
    echo "  $0 lecture.mp4          # 2x 加速"
    echo "  $0 lecture.mp4 4        # 4x 加速"
    echo "  $0 lecture.mp4 0.5      # 慢放"
    echo "  $0 lecture.mp4 2 fast.mp4"
    exit 1
}

# --- 参数解析 ---
if [[ $# -lt 1 ]]; then
    usage
fi

INPUT="$1"
SPEED="${2:-2}"
OUTPUT="${3:-}"

# 检查输入文件
if [[ ! -f "$INPUT" ]]; then
    echo -e "${RED}❌ 文件不存在: $INPUT${NC}"
    exit 1
fi

# 验证倍速范围
if ! echo "$SPEED" | grep -qE '^[0-9]+(\.[0-9]+)?$'; then
    echo -e "${RED}❌ 无效倍速: $SPEED（请输入数字，如 2、1.5、0.5）${NC}"
    exit 1
fi

if (( $(echo "$SPEED < 0.25" | bc -l) )) || (( $(echo "$SPEED > 100" | bc -l) )); then
    echo -e "${RED}❌ 倍速范围: 0.25 ~ 100${NC}"
    exit 1
fi

# 生成输出文件名
if [[ -z "$OUTPUT" ]]; then
    DIR=$(dirname "$INPUT")
    BASENAME=$(basename "$INPUT")
    NAME="${BASENAME%.*}"
    EXT="${BASENAME##*.}"
    OUTPUT="${DIR}/${NAME}_${SPEED}x.${EXT}"
fi

# 检查输出不覆盖原文件
if [[ "$INPUT" -ef "$OUTPUT" ]]; then
    echo -e "${RED}❌ 输出文件不能与输入文件相同${NC}"
    exit 1
fi

# --- 计算滤镜参数 ---
# 视频: setpts=PTS/SPEED
# 音频: atempo（只支持 0.5~2.0，超出需要链式调用）
VIDEO_FILTER="setpts=PTS/${SPEED}"

# 构建 atempo 链（ffmpeg 的 atempo 范围是 0.5~100）
build_atempo_chain() {
    local speed=$1
    local chain=""
    
    if (( $(echo "$speed >= 0.5 && $speed <= 2.0" | bc -l) )); then
        echo "atempo=$speed"
        return
    fi
    
    # 大于 2: 用多个 2.0 链式
    if (( $(echo "$speed > 2.0" | bc -l) )); then
        local remaining=$speed
        while (( $(echo "$remaining > 2.0" | bc -l) )); do
            if [[ -n "$chain" ]]; then
                chain="${chain},"
            fi
            chain="${chain}atempo=2.0"
            remaining=$(echo "$remaining / 2.0" | bc -l)
        done
        if [[ -n "$chain" ]]; then
            chain="${chain},"
        fi
        chain="${chain}atempo=$remaining"
    else
        # 小于 0.5: 用多个 0.5 链式
        local remaining=$speed
        while (( $(echo "$remaining < 0.5" | bc -l) )); do
            if [[ -n "$chain" ]]; then
                chain="${chain},"
            fi
            chain="${chain}atempo=0.5"
            remaining=$(echo "$remaining / 0.5" | bc -l)
        done
        if [[ -n "$chain" ]]; then
            chain="${chain},"
        fi
        chain="${chain}atempo=$remaining"
    fi
    
    echo "$chain"
}

AUDIO_FILTER=$(build_atempo_chain "$SPEED")

# --- 获取视频信息 ---
echo -e "${CYAN}📋 视频信息:${NC}"
DURATION=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$INPUT" 2>/dev/null | cut -d. -f1)
SIZE=$(du -h "$INPUT" | cut -f1)
echo -e "   文件: ${YELLOW}$(basename "$INPUT")${NC}"
echo -e "   时长: ${YELLOW}${DURATION}秒${NC}  大小: ${YELLOW}${SIZE}${NC}"
echo -e "   倍速: ${GREEN}${SPEED}x${NC}"
echo -e "   输出: ${YELLOW}$(basename "$OUTPUT")${NC}"
echo ""

# 预估加速后时长
NEW_DURATION=$(echo "$DURATION / $SPEED" | bc)
echo -e "${GREEN}⏱  预估加速后时长: ~${NEW_DURATION}秒${NC}"
echo ""

# --- 执行加速 ---
echo -e "${CYAN}🚀 开始处理...${NC}"
echo ""

START_TIME=$(date +%s)

ffmpeg -y -i "$INPUT" \
    -filter_complex "[0:v]${VIDEO_FILTER}[v];[0:a]${AUDIO_FILTER}[a]" \
    -map "[v]" -map "[a]" \
    -c:v libx264 -preset fast -crf 23 \
    -c:a aac -b:a 128k \
    -movflags +faststart \
    "$OUTPUT" 2>&1 | tail -5

END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))

echo ""
echo -e "${GREEN}✅ 完成！${NC}"
echo -e "   输出: ${YELLOW}$(basename "$OUTPUT")${NC}"
echo -e "   大小: ${YELLOW}$(du -h "$OUTPUT" | cut -f1)${NC}"
echo -e "   耗时: ${YELLOW}${ELAPSED}秒${NC}"
