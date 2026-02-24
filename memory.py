#!/usr/bin/env python3
"""
小龙虾记忆系统 v2.0 - 极简版
BERT向量语义搜索 + 一键保存记忆
"""

import os
import sys
import json
import hashlib
from pathlib import Path
from datetime import datetime
import numpy as np

# 配置
MEMORY_DIR = Path.home() / ".openclaw" / "workspace" / "memory"
TASKS_DIR = MEMORY_DIR / "tasks"
INDEX_FILE = MEMORY_DIR / ".simple_index.npy"
META_FILE = MEMORY_DIR / ".simple_meta.json"

# 懒加载模型
_model = None
def get_model():
    global _model
    if _model is None:
        from sentence_transformers import SentenceTransformer
        print("🧠 加载BERT模型...")
        _model = SentenceTransformer("paraphrase-multilingual-MiniLM-L12-v2")
    return _model

def build_index():
    """重建索引"""
    if not TASKS_DIR.exists():
        TASKS_DIR.mkdir(parents=True, exist_ok=True)
        return False
    
    files = list(TASKS_DIR.glob("*.md"))
    if not files:
        return False
    
    meta = {}
    if META_FILE.exists():
        with open(META_FILE) as f:
            meta = json.load(f)
    
    to_update = []
    for f in files:
        content = f.read_text(encoding='utf-8')
        file_hash = hashlib.md5(content.encode()).hexdigest()[:8]
        file_key = str(f.relative_to(MEMORY_DIR))
        
        if meta.get(file_key, {}).get('hash') != file_hash:
            to_update.append((f, file_key, content, file_hash))
        meta[file_key] = {'hash': file_hash, 'path': str(f)}
    
    if not to_update:
        return True
    
    print(f"📚 索引 {len(to_update)} 条新记忆...")
    model = get_model()
    
    texts = [c for _, _, c, _ in to_update]
    embeddings = model.encode(texts, show_progress_bar=False)
    
    if INDEX_FILE.exists():
        old_embeddings = np.load(INDEX_FILE)
        all_embeddings = np.vstack([old_embeddings, embeddings])
    else:
        all_embeddings = embeddings
    
    np.save(INDEX_FILE, all_embeddings)
    with open(META_FILE, 'w') as f:
        json.dump(meta, f, indent=2)
    
    print(f"✅ 共 {len(meta)} 条记忆")
    return True

def search(query, top=3):
    """搜索记忆"""
    if not INDEX_FILE.exists():
        print("📝 记忆库为空")
        return []
    
    build_index()
    model = get_model()
    query_vec = model.encode([query])
    
    embeddings = np.load(INDEX_FILE)
    meta = json.load(open(META_FILE))
    
    from sklearn.metrics.pairwise import cosine_similarity
    scores = cosine_similarity(query_vec, embeddings)[0]
    
    indices = scores.argsort()[-top:][::-1]
    files = list(meta.keys())
    results = []
    for idx in indices:
        if idx < len(files):
            file_path = MEMORY_DIR / files[idx]
            if file_path.exists():
                content = file_path.read_text(encoding='utf-8')[:500]
                results.append({
                    'score': scores[idx],
                    'file': files[idx],
                    'content': content
                })
    return results

def save_memory(content):
    """保存记忆"""
    TASKS_DIR.mkdir(parents=True, exist_ok=True)
    
    timestamp = datetime.now().strftime("%m%d_%H%M%S")
    title = content[:5].replace('/', '-').replace(' ', '_')
    filename = f"{timestamp}_{title}.md"
    filepath = TASKS_DIR / filename
    
    md_content = f"""# {content[:30]}...

> {datetime.now().strftime('%Y-%m-%d %H:%M')}

{content}
"""
    filepath.write_text(md_content, encoding='utf-8')
    build_index()
    print(f"💾 已保存: {filename}")

def list_memories():
    """列出记忆"""
    if not TASKS_DIR.exists():
        print("📭 记忆库为空")
        return
    
    files = sorted(TASKS_DIR.glob("*.md"), key=lambda x: x.stat().st_mtime, reverse=True)
    if not files:
        print("📭 记忆库为空")
        return
    
    print(f"\n🗂️  共 {len(files)} 条记忆：\n{'-'*50}")
    for i, f in enumerate(files[:10], 1):
        size = len(f.read_text())
        print(f"{i}. {f.stem[:30]:<30} ({size}字)")
    if len(files) > 10:
        print(f"\n...还有 {len(files)-10} 条")

def print_help():
    print("""
🦞 小龙虾记忆系统

【快速搜索】
  mem "刚才说的配置"    → 语义搜索记忆
  mem "Agent Reach"     → 用关键词搜索

【保存记忆】
  mem save "内容..."    → 一键保存
  mem save "API密钥=xxx" → 存配置

【管理记忆】
  mem list              → 查看所有记忆
  mem rebuild           → 手动重建索引
  mem help              → 显示帮助
""")

def main():
    args = sys.argv[1:]
    
    if not args or args[0] in ['help', '-h', '--help']:
        print_help()
        return
    
    cmd = args[0]
    
    if cmd == 'save' and len(args) >= 2:
        content = ' '.join(args[1:])
        save_memory(content)
    elif cmd == 'list':
        list_memories()
    elif cmd == 'rebuild':
        build_index()
    else:
        query = ' '.join(args)
        results = search(query)
        
        if not results:
            print(f"😕 没找到「{query}」")
            return
        
        print(f"\n🔍 {query}\n{'='*40}")
        for r in results:
            score = int(r['score'] * 100)
            print(f"\n【相关度 {score}%】{r['file']}")
            print('-' * 40)
            content = r['content'][:300].replace('\n', ' ')
            print(f"{content}...")
        print()

if __name__ == '__main__':
    main()
