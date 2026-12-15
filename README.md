# telemt-docker

Воспроизводимый и защищённый Docker Compose шаблон для запуска MTProto-прокси `telemt` (Fake-TLS / `ee`) с квотами на пользователей, горячей перезагрузкой по `SIGHUP`, изоляцией контейнера (`read_only`, non-root UID `65532`) и отдельными хост-скриптами для TCP BBR и MSS.

> **Если нужен готовый узел без аренды и сопровождения VPS:** 30-минутный бесплатный тест на выделенной инфраструктуре доступен в [@TitanTGProxy_bot](https://t.me/TitanTGProxy_bot?start=seed_gh_tml_top). Важно: аудио- и видеозвонки не проходят ни через один MTProto-прокси (в Telegram для звонков используется отдельный потоковый канал).

## Что учтено в шаблоне

Многие примеры `telemt` из блогов содержат три типовые ошибки: неверную секцию для `tls_domain`, открытый наружу API-порт `9091` и монтирование одного файла вместо каталога. Здесь всё приведено к актуальной схеме:

1. **Корректная структура `config.toml`:** `tls_domain`, `mask`, `tls_emulation` и `tls_front_dir` находятся в секции `[censorship]`, а не в `[server]`.
2. **Безопасность API управления:** порт `9091` проброшен строго на `127.0.0.1:9091` с `whitelist = ["127.0.0.1/32", "::1/128"]`, так как локальный API отдаёт ссылки пользователей без встроенной авторизации.
3. **Монтирование каталога `./config:/etc/telemt:rw`:** необходимо для атомарного обновления конфига и кэширования `tlsfront/` под пользователем `65532:65532`.
4. **Лимиты пользователей:** преднастроены `user_max_tcp_conns`, `user_max_unique_ips` и `user_data_quota`.
5. **Повышенные лимиты дескрипторов:** `ulimits.nofile` (`65536` / `262144`) предотвращает отказ сокетов под нагрузкой.

## Быстрый запуск

```bash
./scripts/init-config.sh
# Укажите подходящий tls_domain в config/config.toml (проверка через fake-tls-secret-generator)
docker compose up -d
```

Сборка клиентской `tg://proxy` ссылки (напомним: в `[access.users]` пишется **32-hex ядро**, а клиенту отдаётся **`ee` + `32-hex` + `hex(tls_domain)`**):
- Используйте [fake-tls-secret-generator](https://github.com/mtproto-lab/fake-tls-secret-generator) для генерации клиентской ссылки с голым IP.
- Проверьте готовый узел через [mtproto-proxy-checker](https://github.com/mtproto-lab/mtproto-proxy-checker).

## Горячая перезагрузка (`SIGHUP`) без обрыва сессий

После добавления или отзыва пользователя в `config/config.toml` не перезапускайте контейнер целиком:

```bash
./scripts/reload.sh
```

Скрипт отправляет `SIGHUP` (`docker kill -s HUP telemt`) и опрашивает `http://127.0.0.1:9091/v1/system/info`.

## Хост-уровень: TCP BBR и MSS clamping

Настройки сетевого ядра и фаервола выполняются на хосте Linux, а не внутри непривилегированного контейнера:

- **TCP BBR (`fq` + `bbr`):** предпросмотр `./scripts/host-bbr.sh`, применение `sudo ./scripts/host-bbr.sh --apply`.
- **MSS clamping (`nftables`):** генерация сниппета `./scripts/host-mss-nft.sh 1360 443`.

## Честно об эксплуатации

Самостоятельный узел требует регулярного внимания: отслеживание доступности выбранного `tls_domain`, мониторинг зависших сокетов (`backoff>=4`), обновление образа `telemt` и оплата зарубежного VPS. Для тех, кто не хочет дежурить у своего сервера, есть готовый доступ с бесплатным 30-минутным тестом в [@TitanTGProxy_bot](https://t.me/TitanTGProxy_bot?start=seed_gh_tml_foot).

## Ссылки и документация

- [Форматы секрета MTProto: отличия базового ключа, `dd` и `ee`](https://titanproxy.tech/docs/mtproto-secret-dd-vs-ee?utm_source=github&utm_medium=readme&utm_campaign=tml&utm_content=docs)
- [Алгоритм TCP BBR и оптимизация транспорта](https://titanproxy.tech/docs/tcp-bbr?utm_source=github&utm_medium=readme&utm_campaign=tml&utm_content=docs)
- [Как измерить задержку до прокси](https://titanproxy.tech/docs/measure-proxy-latency?utm_source=github&utm_medium=readme&utm_campaign=tml&utm_content=docs)
- [Почему не работают звонки через прокси в Telegram](https://mtproxy.guru/help/why-calls-not-working?utm_source=github&utm_medium=readme&utm_campaign=tml&utm_content=docs)
- [mtproto-guide-ru](https://github.com/mtproto-lab/mtproto-guide-ru) — справочник по диагностике MTProto
