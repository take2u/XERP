#!/bin/bash
set -u
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT" || exit 1

# 自动检查更新（断网静默跳过）
if [ -f "$ROOT/check-update.sh" ]; then
  "$ROOT/check-update.sh" || true
fi

# 首次运行创建桌面快捷方式（符号链接，双击即可启动）
if [ ! -e "$HOME/Desktop/T-ERP.command" ]; then
  ln -sf "$ROOT/T-ERP.command" "$HOME/Desktop/T-ERP.command" 2>/dev/null || true
fi

mkdir -p data/mysql logs
if ! nc -z 127.0.0.1 3306 >/dev/null 2>&1; then
  if [ ! -d data/mysql/mysql ]; then
    mysql/bin/mysqld --no-defaults --initialize-insecure --basedir="$ROOT/mysql" --datadir="$ROOT/data/mysql" --log-error="$ROOT/logs/mysql-init.err"
  fi
  mysql/bin/mysqld --no-defaults --basedir="$ROOT/mysql" --datadir="$ROOT/data/mysql" \
    --port=3306 --bind-address=127.0.0.1 --socket="$ROOT/data/mysql.sock" \
    --pid-file="$ROOT/data/mysql.pid" --log-error="$ROOT/logs/mysql.err" \
    --mysqlx=0 --binlog-expire-logs-seconds=259200 --daemonize
  for i in $(seq 1 30); do nc -z 127.0.0.1 3306 >/dev/null 2>&1 && break; sleep 1; done
  if ! MYSQL_PWD=123456 mysql/bin/mysql --no-defaults -h127.0.0.1 -P3306 -uroot -e "SELECT 1" >/dev/null 2>&1; then
    mysql/bin/mysql --no-defaults --socket="$ROOT/data/mysql.sock" -uroot <<'SQL'
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY '123456';
CREATE USER IF NOT EXISTS 'root'@'127.0.0.1' IDENTIFIED WITH mysql_native_password BY '123456';
GRANT ALL PRIVILEGES ON *.* TO 'root'@'127.0.0.1' WITH GRANT OPTION;
CREATE DATABASE IF NOT EXISTS pisa DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
FLUSH PRIVILEGES;
SQL
  fi
fi
if ! nc -z 127.0.0.1 6188 >/dev/null 2>&1; then
  if [ -f logs/access.log ]; then
    LOG_SIZE="$(wc -c < logs/access.log 2>/dev/null || printf '0')"
    if [ "$LOG_SIZE" -gt 52428800 ]; then
      mv logs/access.log "logs/access-$(date +%Y%m%d-%H%M%S).log"
      find logs -maxdepth 1 -name 'access-*.log' -mtime +7 -delete
    fi
  fi
  nohup perl -MPOSIX -e 'POSIX::setsid(); exec @ARGV' ./tse-erp >> logs/access.log 2>> logs/stderr.log &
  echo $! > data/app.pid
  for i in $(seq 1 40); do nc -z 127.0.0.1 6188 >/dev/null 2>&1 && break; sleep 1; done
fi
open "http://127.0.0.1:6188"
read -r -p "TseERP 已启动，按回车关闭窗口..."
