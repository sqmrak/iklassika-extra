# Backend

Чтение страниц `https://iklassika.ru/`.

- `IKAPIConfiguration` — адрес сайта и User-Agent.
- `IKAPIClient` — каталог, поиск, топы, карточка, версии, комментарии и
  диагностика. Страницы грузятся с фоновой очереди, ответы приходят на
  главной. Разбор HTML лежит в `src/Core/ik_slider.c`.
- `IKTransport` — `NSURLConnection`, при ошибке TLS — libcurl + mbedTLS.
- `IKCurlTransport` — прямая обёртка libcurl, CA bundle из
  `Resources/cacert.pem`, версия mbedTLS для dev mode.

Модели лежат в `src/Models`, UI ничего не знает о JSON.
