import Foundation

/// Starter template for a Python Discord bot (discord.py).
///
/// The constants below are written verbatim into a new project folder by the
/// `ProjectStarterKind.discordBot` scaffold template in WorkspaceManager.
/// `botPy` is a complete, runnable bot: it loads DISCORD_TOKEN from a local
/// .env file with a tiny dependency-free parser, registers two prefix
/// commands (!ping, !hello) plus one slash command (/ping), and syncs the
/// slash-command tree in on_ready.
public enum DiscordBotTemplate {

    public static let botPy = """
# Discord Bot Python - tao boi Nu IDE (Starter Template)
# Chay: python bot.py
# Token duoc doc tu file .env (bien DISCORD_TOKEN) - xem README.md.
import os

import discord
from discord.ext import commands


def load_env_file(path=".env"):
    # Doc file .env don gian (moi dong KEY=VALUE) vao os.environ.
    # Khong can cai them thu vien python-dotenv.
    if not os.path.exists(path):
        return
    with open(path, "r", encoding="utf-8") as handle:
        for raw_line in handle:
            line = raw_line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, _, value = line.partition("=")
            key = key.strip()
            value = value.strip().strip('"').strip("'")
            if key and key not in os.environ:
                os.environ[key] = value


load_env_file()

TOKEN = os.environ.get("DISCORD_TOKEN", "").strip()

intents = discord.Intents.default()
intents.message_content = True  # Can bat MESSAGE CONTENT INTENT trong Discord Developer Portal

bot = commands.Bot(command_prefix="!", intents=intents)


@bot.event
async def on_ready():
    try:
        synced = await bot.tree.sync()
        print(f"Da dong bo {len(synced)} slash command.")
    except Exception as exc:
        print(f"Loi dong bo slash command: {exc}")
    print(f"Bot da dang nhap: {bot.user} (ID: {bot.user.id})")


@bot.command(name="ping")
async def ping(ctx):
    # Kiem tra bot con song: go !ping trong Discord.
    await ctx.send("Pong!")


@bot.command(name="hello")
async def hello(ctx):
    # Chao nguoi goi lenh: go !hello trong Discord.
    await ctx.send(f"Xin chao {ctx.author.mention}! Minh la bot duoc tao bang Nu IDE.")


@bot.tree.command(name="ping", description="Kiem tra bot con song (slash command)")
async def ping_slash(interaction: discord.Interaction):
    await interaction.response.send_message("Pong!")


def main():
    if not TOKEN or TOKEN == "dien-token-bot-cua-ban-vao-day":
        print("Chua co DISCORD_TOKEN. Hay copy .env.example thanh .env va dien token bot vao.")
        return
    bot.run(TOKEN)


if __name__ == "__main__":
    main()
"""

    public static let envExample = """
# Copy file nay thanh ".env" roi dien token bot cua ban vao dong duoi.
# Giu token bi mat: khong gui cho nguoi khac, khong commit len GitHub.
DISCORD_TOKEN=dien-token-bot-cua-ban-vao-day
"""

    public static let requirementsTxt = """
discord.py>=2.3
"""

    public static let gitignore = """
.env
__pycache__/
venv/
.venv/
*.pyc
"""

    public static let readmeMarkdown = """
# Discord Bot Python — Starter (Nu IDE)

Bot Discord viết bằng Python + discord.py, chạy được ngay trong Nu IDE hoặc trên VPS 24/7.

## 1. Tạo bot trong Discord Developer Portal

1. Mở https://discord.com/developers/applications → **New Application** → đặt tên → **Create**.
2. Vào mục **Bot** → **Reset Token** → copy token (chỉ hiện một lần, giữ bí mật tuyệt đối).
3. Vẫn ở mục **Bot**, kéo xuống *Privileged Gateway Intents* và bật **MESSAGE CONTENT INTENT**.
4. Vào **OAuth2 → URL Generator**: chọn scope **bot** và **applications.commands**, chọn quyền tối thiểu cho bot (Bot Permissions): *Send Messages*, *Read Message History*. Copy link ở cuối trang, mở link đó để mời bot vào server của bạn.

## 2. Điền token

1. Đổi tên file `.env.example` thành `.env`.
2. Mở `.env` và thay giá trị sau `DISCORD_TOKEN=` bằng token vừa copy.
3. Không gửi token cho bất kỳ ai và không commit `.env` lên GitHub — file `.gitignore` trong project đã chặn sẵn.

## 3. Chạy thử ngay trong Nu IDE

Mở Terminal trong app, đứng tại thư mục project này và chạy:

    pip install -r requirements.txt
    python bot.py

Khi thấy dòng `Bot da dang nhap: ...` là bot đã online. Vào Discord gõ `!ping`, `!hello` hoặc `/ping` để kiểm tra.

## 4. Chạy 24/7 trên VPS (systemd)

Upload cả thư mục project lên VPS, ví dụ vào `/root/my-discord-bot`, rồi cài thư viện:

    cd /root/my-discord-bot
    pip3 install -r requirements.txt

Tạo file `/etc/systemd/system/my-discord-bot.service` với nội dung:

    [Unit]
    Description=My Discord Bot (Nu IDE)
    After=network-online.target
    Wants=network-online.target

    [Service]
    Type=simple
    WorkingDirectory=/root/my-discord-bot
    ExecStart=/usr/bin/python3 /root/my-discord-bot/bot.py
    Restart=always
    RestartSec=5

    [Install]
    WantedBy=multi-user.target

Kích hoạt service và xem log:

    systemctl daemon-reload
    systemctl enable --now my-discord-bot
    journalctl -u my-discord-bot -f

## 5. Thêm lệnh mới

- Lệnh thường (prefix `!`): copy block `@bot.command` của lệnh `ping` trong `bot.py`, đổi tên và nội dung trả lời.
- Slash command: copy block `@bot.tree.command` của `ping_slash`, bot tự đồng bộ khi khởi động (xem `on_ready`).
"""
}
