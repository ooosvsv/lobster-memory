#!/bin/bash
# 小龙虾记忆系统 - 一键安装脚本
# 支持 Ubuntu/Debian/CentOS 系统

set -e  # 遇到错误立即退出

echo "🦞 小龙虾记忆系统安装器"
echo "========================"

# 颜色
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'  # No Color

# 检查是否是 root
if [ "$EUID" -ne 0 ]; then 
    echo "⚠️  需要 root 权限，请用 sudo 运行"
    exit 1
fi

# 1. 安装 Python 3
if ! command -v python3 &> /dev/null; then
    echo "📦 安装 Python 3..."
    if command -v apt-get &> /dev/null; then
        apt-get update
        apt-get install -y python3 python3-pip python3-venv
    elif command -v yum &> /dev/null; then
        yum install -y python3 python3-pip
    fi
fi

echo "✅ Python 3: $(python3 --version)"

# 2. 创建目录
BASE_DIR="$HOME/.openclaw/workspace/memory"
mkdir -p "$BASE_DIR/tasks"
mkdir -p "$BASE_DIR/evolution"
mkdir -p "$BASE_DIR/archive"
cd "$BASE_DIR"

# 3. 创建虚拟环境
if [ ! -d "venv" ]; then
    echo "📦 创建虚拟环境..."
    python3 -m venv venv
fi

source venv/bin/activate

# 4. 安装依赖
echo "📦 安装依赖包..."
pip install --upgrade pip

pip install sentence-transformers 2>/dev/null || {
    echo "⚠️  sentence-transformers 安装较慢，请等待..."
    pip install sentence-transformers
}

pip install numpy scikit-learn 2>/dev/null || {
    pip install numpy scikit-learn
}

# 5. 下载核心代码
echo "📥 下载记忆系统核心..."
cat > memory.py << 'PYEOF'
#!/usr/bin/env python3
import os, sys, json, hashlib
from pathlib import Path
from datetime import datetime
import numpy as np

MEMORY_DIR = Path.home() / ".openclaw/workspace/memory"
TASKS_DIR = MEMORY_DIR / "tasks"
INDEX_FILE = MEMORY_DIR / ".simple_index.npy"
META_FILE = MEMORY_DIR / ".simple_meta.json"

_model = None
def get_model():
    global _model
    if _model is None:
        from sentence_transformers import SentenceTransformer
        print("🧠 加载BERT模型...")
        _model = SentenceTransformer("paraphrase-multilingual-MiniLM-L12-v2")
    return _model

def save_memory(content):
    TASKS_DIR.mkdir(parents=True, exist_ok=True)
    timestamp = datetime.now().strftime("%m%d_%H%M%S")
    title = content[:5].replace('/', '-').replace(' ', '_')
    filename = f"{timestamp}_{title}.md"
    filepath = TASKS_DIR / filename
    
    md = f"""# {content[:30]}...\n\n> {datetime.now().strftime('%Y-%m-%d %H:%M')}\n\n{content}\n"""
    filepath.write_text(md, encoding='utf-8')
    return filename

def search(query, top=3):
    if not INDEX_FILE.exists():
        return []
    
    model = get_model()
    qvec = model.encode([query])
    emb = np.load(INDEX_FILE)
    meta = json.load(open(META_FILE))
    
    from sklearn.metrics.pairwise import cosine_similarity
    scores = cosine_similarity(qvec, emb)[0]
    
    files = list(meta.keys())
    results = []
    for idx in scores.argsort()[-top:][::-1]:
        if idx < len(files):
            p = MEMORY_DIR / files[idx]
            if p.exists():
                content = p.read_text(encoding='utf-8')[:500]
                results.append({'score':scores[idx], 'file':files[idx], 'content':content})
    return results

def main():
    args = sys.argv[1:]
    if not args or args[0]=='help':
        print("""🦞 小龙虾记忆系统\n\n搜索: mem \"关键词\"\n保存: mem save \"内容...\"\n列表: mem list""")
        return
    
    if args[0]=='save' and len(args)>=2:
        fname = save_memory(' '.join(args[1:]))
        print(f"💾 已保存: {fname}")
    elif args[0]=='list':
        files = sorted(TASKS_DIR.glob('*.md'), key=lambda x:x.stat().st_mtime, reverse=True) if TASKS_DIR.exists() else []
        print(f"\n🗂️  {len(files)} 条记忆\n{'-'*40}")
        for f in files[:10]:
            print(f"• {f.stem[:30]:<30} ({len(f.read_text())}字)")
    else:
        results = search(' '.join(args))
        if not results:
            print(f"😕 没找到 \"{' '.join(args)}\"")
            return
        print(f"\n🔍 {' '.join(args)}\n{'='*40}")
        for r in results:
            print(f"\n【相关度 {int(r['score']*100)}%】{r['file']}")
            print('-'*40)
            print(r['content'][:300].replace('\n',' '), '...')
        print()

if __name__=='__main__':
    main()
PYEOF

chmod +x memory.py

# 6. 创建启动脚本
cat > mem_wrapper.sh << 'WREOF'
#!/bin/bash
BASE_DIR="$HOME/.openclaw/workspace/memory"
cd "$BASE_DIR"
"$BASE_DIR/venv/bin/python3" "$BASE_DIR/memory.py" "$@"
WREOF

chmod +x mem_wrapper.sh

# 7. 安装到系统命令
BIN_PATH="/usr/local/bin/mem"
ln -sf "$BASE_DIR/mem_wrapper.sh" "$BIN_PATH" 2>/dev/null || cp "$BASE_DIR/mem_wrapper.sh" "$BIN_PATH"
chmod +x "$BIN_PATH"

# 8. 测试
echo ""
echo "🧪 测试记忆系统..."
mem save "测试保存第一条记忆" 2>/dev/null || echo "⚠️  首次加载BERT模型可能需要1-2分钟"

# 9. 完成
echo ""
echo "${GREEN}✅ 安装完成！${NC}"
echo ""
echo "📖 使用方法："
echo "  mem \"关键词\"      → 搜索记忆"
echo "  mem save \"内容\"   → 保存记忆"
echo "  mem list          → 列出所有记忆"
echo "  mem help          → 显示帮助"
echo ""
echo "📂 记忆存储位置：$BASE_DIR"
echo "🗑️  如需卸载：运行 uninstall.sh"
