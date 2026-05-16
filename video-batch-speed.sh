#!/usr/bin/env bash
# ============================================
# video-batch-speed.sh — 批量视频加速工具
# 用法: ./video-batch-speed.sh <目录> [倍速] [输出目录]
# 示例:
#   ./video-batch-speed.sh ./lectures/       # 2x 加速目录下所有视频
#   ./video-batch-speed.sh ./lectures/ 4     # 4x 加速
#   ./video-batch-speed.sh ./lectures/ 2 ./fast/
# ============================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

INPUT_DIR="${1:-.}"
SPEED="${2:-2}"
OUTPUT_DIR="${3:-${INPUT_DIR}/speed_${SPEED}x}"

# 支持的视频格式
VIDEO_EXTS="mp4|mkv|avi|mov|webm|flv|wmv|m4v"

if [[ ! -d "$INPUT_DIR" ]]; then
    echo -e "${RED}❌ 目录不存在: $INPUT_DIR${NC}"
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

# 查找视频文件
mapfile -t FILES < <(find "$INPUT_DIR" -maxdepth 1 -type f -regextype posix-extended \
    -iregex ".*\.(${VIDEO_EXTS})" | sort)

if [[ ${#FILES[@]} -eq 0 ]]; then
    echo -e "${RED}❌ 未找到视频文件（支持: ${VIDEO_EXTS}）${NC}"
    exit 1
fi

echo -e "${CYAN}🎬 批量视频加速${NC}"
echo -e "   目录: ${YELLOW}${INPUT_DIR}${NC}"
echo -e "   文件数: ${YELLOW}${#FILES[@]}${NC}"
echo -e "   倍速: ${GREEN}${SPEED}x${NC}"
echo -e "   输出: ${YELLOW}${OUTPUT_DIR}${NC}"
echo ""

SUCCESS=0
FAILED=0

for f in "${FILES[@]}"; do
    BASENAME=$(basename "$f")
    NAME="${BASENAME%.*}"
    EXT="${BASENAME##*.}"
    OUT_FILE="${OUTPUT_DIR}/${NAME}_${SPEED}x.${EXT}"
    
    echo -e "${CYAN}▶ 处理: ${BASENAME}${NC}"
    
    if bash "$(dirname "$0")/video-speed.sh" "$f" "$SPEED" "$OUT_FILE" 2>/dev/null; then
        SUCCESS=$((SUCCESS + 1))
    else
        echo -e "${RED}  ✗ 失败: ${BASENAME}${NC}"
        FAILED=$((FAILED + 1))
    fi
    echo ""
done

echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✅ 完成: ${SUCCESS}/${#FILES[@]} 成功${NC}"
if [[ $FAILED -gt 0 ]]; then
    echo -e "${RED}❌ 失败: ${FAILED}/${#FILES[@]}${NC}"
fi
echo -e "   输出目录: ${YELLOW}${OUTPUT_DIR}${NC}"
