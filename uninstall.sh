#!/bin/bash
# 小龙虾记忆系统 - 卸载脚本

echo "🗑️  卸载小龙虾记忆系统..."

# 检查是否在正确的目录
if [ ! -f "memory.py" ]; then
    echo "❌ 请在记忆系统目录运行此脚本"
    echo "   cd ~/.openclaw/workspace/memory"
    exit 1
fi

BASE_DIR="$HOME/.openclaw/workspace/memory"

# 1. 删除系统命令
if [ -L "/usr/local/bin/mem" ]; then
    echo "🗑️  删除系统命令 mem..."
    sudo rm /usr/local/bin/mem
fi

# 2. 询问是否删除数据
echo ""
read -p "是否删除所有记忆数据？(y/N): " confirm
if [[ $confirm =~ ^[Yy]$ ]]; then
    echo "🗑️  删除记忆数据..."
    rm -rf "$BASE_DIR"
    echo "✅ 记忆系统和数据已删除"
else
    echo "✅ 系统命令已删除，数据保留在 $BASE_DIR"
fi

echo ""
echo "卸载完成！"
