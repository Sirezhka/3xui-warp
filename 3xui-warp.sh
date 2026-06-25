#!/bin/bash

# Цветовая палитра для оформления (ANSI)
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Функция для вывода заголовков этапов
print_step() {
    echo -e "\n${CYAN}==================================================${NC}"
    echo -e "${BOLD}${CYAN}  ЭТАП: $1${NC}"
    echo -e "${CYAN}==================================================${NC}\n"
}

# Функция для проверки успешности выполнения команды
check_status() {
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✔ Успешно выполнено.${NC}"
    else
        echo -e "${RED}✘ Ошибка на этом этапе! Скрипт остановлен.${NC}"
        exit 1
    fi
}

clear
echo -e "${BOLD}${YELLOW}Запуск комплексной настройки сервера...${NC}"

# ==========================================
# ЭТАП 1: Обновление системы и установка пакетов
# ==========================================
print_step "Обновление системы и установка базовых пакетов"

apt update && apt upgrade -y
check_status

apt install -y docker.io docker-compose git curl bash openssl nano wget
check_status

# ==========================================
# ЭТАП 2: Создание и настройка SWAP (2 ГБ)
# ==========================================
print_step "Настройка файла подкачки (SWAP) на 2 ГБ"

if [ -f /swapfile ]; then
    echo -e "${YELLOW}Файл /swapfile уже существует. Пропускаем создание.${NC}"
else
    # Пробуем fallocate, если не выходит — используем dd
    fallocate -l 2G /swapfile || dd if=/dev/zero of=/swapfile bs=1M count=2048
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    # Добавление в fstab, если записи еще нет
    grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
    check_status
fi

# ==========================================
# ЭТАП 3: Установка панели 3X-UI
# ==========================================
print_step "Установка панели 3x-ui (Xray)"

bash <(curl -Ls https://raw.githubusercontent.com/mhsanaei/3x-ui/master/install.sh)
check_status

# ==========================================
# ЭТАП 4: Настройка Cloudflare WARP
# ==========================================
print_step "Загрузка и запуск скрипта Cloudflare WARP"

wget -N https://gitlab.com/fscarmen/warp/-/raw/main/menu.sh
check_status

# Запуск меню варпа с флагом 'w' (обычно это wireguard/warp режим в этом скрипте)
bash menu.sh w
check_status

# ==========================================
# ЭТАП 5: Проверка установленных компонентов
# ==========================================
print_step "Проверка работоспособности компонентов"

echo -n "Docker: "
if docker --version &>/dev/null; then
    echo -e "${GREEN}Установлен ($(docker --version))${NC}"
else
    echo -e "${RED}Не найден!${NC}"
fi

echo -n "3x-ui:  "
if command -v x-ui >/dev/null; then
    echo -e "${GREEN}Установлен${NC}"
else
    echo -e "${RED}Не найден!${NC}"
fi

echo -n "SWAP:   "
if swapon --show | grep -q '/swapfile'; then
    echo -e "${GREEN}Активен${NC}"
else
    echo -e "${RED}Не активен!${NC}"
fi

# ==========================================
# ФИНАЛЬНЫЙ ДИЗАЙН И ПЕРЕЗАГРУЗКА
# ==========================================
echo -e "\n"
echo -e "${GREEN}██████╗  ██████╗ ███╗   ██╗███████╗${NC}"
echo -e "${GREEN}██╔══██╗██╔═══██╗████╗  ██║██╔════╝${NC}"
echo -e "${GREEN}██║  ██║██║   ██║██╔██╗ ██║█████╗  ${NC}"
echo -e "${GREEN}██║  ██║██║   ██║██║╚██╗██║██╔══╝  ${NC}"
echo -e "${GREEN}██████╔╝╚██████╔╝██║ ╚████║███████╗${NC}"
echo -e "${GREEN}╚═════╝  ╚═════╝ ╚═╝  ╚═══╝╚══════╝${NC}"
echo -e "\n${BOLD}${GREEN}✔ Установка и настройка завершены успешно!${NC}"
echo -e "${YELLOW}Сервер будет автоматически перезагружен через 15 секунд...${NC}"

# Таймер обратного отсчета
for i in {15..1}; do
    echo -ne "Перезагрузка через: ${BOLD}${RED}$i${NC} сек...\r"
    sleep 1
done

echo -e "\n${CYAN}Перезагрузка сейчас...${NC}"
reboot