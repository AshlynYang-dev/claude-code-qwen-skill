# claude-code-qwen-skill

> **Chat with Qwen (通义千问) directly inside Claude Code** — bring Alibaba's frontier AI into your workflow as a drop-in skill.

Claude is great at architecture and reasoning. Qwen excels at Chinese-language analysis, domestic market context, and cross-checking data against Chinese real-world norms. This skill bridges both worlds without leaving your terminal.

## What it does

- Sends any prompt to **Qwen** (qwen-max / qwen-plus / qwen-turbo / qwen-long) via the Dashscope API
- Saves the response to a markdown file and prints `output_path=...` for seamless Claude Code integration
- Supports **file attachments**, **system prompts**, and **model selection** via CLI flags
- Zero external dependencies beyond `curl` and `jq`
- Works on **Linux, macOS, and Windows** (Git Bash / WSL)

## Why add a second AI to Claude Code?

| Use case | Why Qwen helps |
|---|---|
| Chinese industry research | Trained on massive Chinese-language corpus |
| Domestic market benchmarks | Restaurant, retail, manufacturing norms (餐饮/零售/制造) |
| Regulatory & compliance questions | Chinese law, standards, business practices |
| Second opinion on numbers | Cross-check estimates against Qwen's training data |
| Chinese-language writing | Native fluency, not translation |

## Installation

**1. Clone this repo into your Claude skills directory:**

```bash
git clone https://github.com/AshlynYang-dev/claude-code-qwen-skill \
  ~/.claude/skills/qwen
```

**2. Add your Qwen API key:**

```bash
cp ~/.claude/skills/qwen/.config.example ~/.claude/skills/qwen/.config
# Edit .config and fill in your QWEN_API_KEY
```

Get a free API key at [dashscope.aliyun.com](https://dashscope.aliyun.com/).

**3. Register the skill in Claude Code:**

Add to your `~/.claude/settings.json` (or the project-level `.claude/settings.json`):

```json
{
  "skills": [
    "~/.claude/skills/qwen"
  ]
}
```

Restart Claude Code — you'll now see **qwen** listed as an available skill.

## Usage

Claude Code will invoke this skill automatically when appropriate. You can also trigger it explicitly:

```
/qwen 分析中国餐饮行业2025年的外卖市场规模
```

Or call the script directly from the terminal:

```bash
# Simple question
~/.claude/skills/qwen/scripts/ask_qwen.sh "中国连锁餐饮品牌的平均毛利率是多少？"

# With system prompt and file context
~/.claude/skills/qwen/scripts/ask_qwen.sh "分析这份财务数据" \
  --system "你是中国餐饮行业的资深分析师" \
  --file ./financials.txt

# Use a different model
~/.claude/skills/qwen/scripts/ask_qwen.sh "快速回答：北京最低工资标准" --model qwen-turbo
```

## Options

| Flag | Description |
|---|---|
| `--file <path>` | Attach file content as context (repeatable) |
| `--system <text>` | System instruction / persona |
| `--model <name>` | `qwen-max` (default), `qwen-plus`, `qwen-turbo`, `qwen-long` |
| `--max-tokens <n>` | Max output tokens (default: 8192) |
| `-o, --output <path>` | Custom output file path |

## Environment variables

| Variable | Required | Description |
|---|---|---|
| `QWEN_API_KEY` | Yes | Your Dashscope key (`sk-...`). Can also be stored in `.config`. |
| `QWEN_API_URL` | No | Override API endpoint (default: official Dashscope endpoint) |

## How it integrates with Claude Code

The script outputs:

```
output_path=/path/to/response.md
```

Claude Code reads this path and incorporates Qwen's response into the conversation — giving you **two AI perspectives** on the same problem without any copy-pasting.

## File structure

```
qwen/
├── SKILL.md          # Claude Code skill definition (auto-loaded)
├── .config.example   # Template for credentials
├── .gitignore        # Keeps your .config and .runtime/ private
└── scripts/
    └── ask_qwen.sh   # The callable script
```

## License

MIT
