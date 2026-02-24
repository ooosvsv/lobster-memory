# 🦞 小龙虾记忆系统

> 极简版 BERT 向量记忆 - 说人话就能搜索

## 这是什么？

帮你记住和 AI 对话的历史，支持中文语义搜索。

简单说：你存进去的东西，以后不用记得原话，意思相近就能搜到。

---

## ✅ 前提条件

- Linux 系统（Ubuntu/Debian/CentOS）
- Python 3.7+
- 至少 2GB 内存（BERT 模型需要加载）
-  root 用户或 sudo 权限

---

## 📦 安装（一条命令）

```bash
curl -fsSL https://raw.githubusercontent.com/niuma/lobster-memory/main/install.sh | sudo bash
```

或手动安装：

```bash
git clone https://github.com/niuma/lobster-memory.git
cd lobster-memory
sudo bash install.sh
```

---

## 🚀 使用方法

### 1️⃣ 保存记忆

```bash
mem save "记得把 OpenClaw 配置备份"
mem save "下次续费 VPS 是 2026-03-15"
mem save "用户喜欢的回复风格是简洁直接"
```

### 2️⃣ 搜索记忆

```bash
# 不需要原话，意思相近就能找到
mem "备份"
mem "续费"
mem "用户的喜好"

# 支持长句子
mem "OpenClaw 的配置文件在哪"
```

### 3️⃣ 查看所有记忆

```bash
mem list
```

### 4️⃣ 显示帮助

```bash
mem help
```

---

## 📁 文件说明

| 文件/目录 | 说明 |
|----------|------|
| `~/.openclaw/workspace/memory/tasks/` | 存储记忆文件的地方 |
| `~/.openclaw/workspace/memory/venv/` | Python 虚拟环境（别动） |
| `memory.py` | 核心代码 |
| `/usr/local/bin/mem` | 命令入口 |

---

## 🔧 手动维护

### 重建索引（如果搜索变慢）

```bash
cd ~/.openclaw/workspace/memory
source venv/bin/activate
python3 memory.py rebuild
```

### 手动添加记忆文件

直接把 `.md` 文件放进 `tasks/` 目录，会自动索引。

格式示例：
```markdown
# 项目笔记

> 2026-02-25 10:00

这是内容...
```

---

## 🗑️ 卸载

```bash
cd ~/.openclaw/workspace/memory
source venv/bin/activate
bash uninstall.sh
```

或者手动删除：
```bash
rm -rf ~/.openclaw/workspace/memory
sudo rm /usr/local/bin/mem
```

---

## ⚠️ 常见问题

### Q: 第一次搜索很慢？

A: 正常。BERT 模型第一次下载需要 1-3 分钟，后面就快了。

### Q: 搜索不到结果？

A: 检查：
1. `mem list` 是否有内容
2. 索引是否完成（第一次会自动索引）

### Q: 提示 "命令未找到"？

A: 重新运行安装脚本，或手动创建软连接：
```bash
sudo ln -s ~/.openclaw/workspace/memory/mem_wrapper.sh /usr/local/bin/mem
```

### Q: 能在 Mac/Windows 上用吗？

A: 目前只支持 Linux。Windows 可用 WSL2。

---

## 📝 技术栈

- Python 3
- sentence-transformers（BERT 模型）
- numpy / scikit-learn
- 纯文本 Markdown 存储

---

## 🙏 致谢

由 Gemini 协助开发，小龙虾专用。
