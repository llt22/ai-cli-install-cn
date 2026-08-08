# AI CLI 国内安装脚本

面向中国大陆服务器的 AI 编程 CLI 安装与更新脚本。使用各项目官方 npm 包，通过 [npmmirror](https://npmmirror.com/) 下载，避免 GitHub Release 跨境链路过慢。

支持：

- [OpenCode](https://opencode.ai/docs/)：`opencode-ai`
- [OMP](https://omp.sh/)：`@oh-my-pi/pi-coding-agent`
- [Claude Code](https://github.com/anthropics/claude-code)：`@anthropic-ai/claude-code`
- [OpenAI Codex](https://github.com/openai/codex)：`@openai/codex`

## 快速安装

默认安装到 `~/.local/bin`，不需要 `sudo`。

```bash
curl -fsSL https://raw.githubusercontent.com/llt22/ai-cli-install-cn/main/scripts/install-opencode-cn.sh | bash
```

```bash
curl -fsSL https://raw.githubusercontent.com/llt22/ai-cli-install-cn/main/scripts/install-omp-cn.sh | bash
```

```bash
curl -fsSL https://raw.githubusercontent.com/llt22/ai-cli-install-cn/main/scripts/install-claude-code-cn.sh | bash
```

```bash
curl -fsSL https://raw.githubusercontent.com/llt22/ai-cli-install-cn/main/scripts/install-codex-cn.sh | bash
```

安装后如果命令不在 `PATH`，将下面一行加入 `~/.bashrc` 或 `~/.zshrc`：

```bash
export PATH="$HOME/.local/bin:$PATH"
```

## 更新

重新执行安装命令即可更新到最新版，也可以显式传入 `update`：

```bash
curl -fsSL https://raw.githubusercontent.com/llt22/ai-cli-install-cn/main/scripts/install-codex-cn.sh | bash -s -- update
```

四个脚本的参数一致：

```text
install|update          安装或更新，默认 install
--version <version>     安装指定版本，默认 latest
--registry <url>        指定 HTTPS npm registry
--prefix <path>         指定用户安装目录，默认 ~/.local
--dry-run               只打印命令，不修改系统
-h, --help              查看帮助
```

例如安装指定版本：

```bash
curl -fsSL https://raw.githubusercontent.com/llt22/ai-cli-install-cn/main/scripts/install-opencode-cn.sh \
  | bash -s -- install --version 1.18.15
```

## 前置条件

| 工具 | 要求 |
|---|---|
| OpenCode | Node.js 和 npm |
| OMP | Bun 1.3.14+；没有兼容 Bun 时需要 npm，脚本会通过 npmmirror 安装 Bun |
| Claude Code | Node.js 22+ 和 npm |
| Codex | Node.js 16+ 和 npm |

服务器没有 Node.js/npm 时，优先使用操作系统或云厂商的软件镜像安装。脚本不会修改 apt、yum、dnf 或 shell 配置。

## 安全说明

- 脚本只安装官方发布到 npm 的包，不使用第三方 GitHub 二进制反向代理。
- npmmirror 是第三方 npm 镜像；npm 会校验包元数据中的完整性哈希，但镜像仍属于供应链信任边界。
- 对安全要求更高时，使用 `--registry https://registry.npmjs.org` 切回官方 registry。
- 建议先下载并审查脚本，再执行：

```bash
curl -fLO https://raw.githubusercontent.com/llt22/ai-cli-install-cn/main/scripts/install-codex-cn.sh
less install-codex-cn.sh
bash install-codex-cn.sh --dry-run
bash install-codex-cn.sh
```

## 验证

```bash
./tests/test-installers.sh
```

## 官方安装来源

- OpenCode：https://opencode.ai/docs/
- OMP：https://omp.sh/install
- Claude Code：https://www.npmjs.com/package/@anthropic-ai/claude-code
- Codex：https://github.com/openai/codex
- Bun：https://bun.com/docs/installation

## License

MIT
