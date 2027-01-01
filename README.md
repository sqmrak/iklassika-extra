# iklassika extra

неофициальный клиент [айклассики](https://iklassika.ru/) для iphone и ipad. форкнут с официального клиента.

<p align="center">
  <a href="docs/screenshots/developers.png"><img src="docs/screenshots/developers.png" width="28%" alt="Разработчики"></a>
  &nbsp;
  <a href="docs/screenshots/senko.png"><img src="docs/screenshots/senko.png" width="28%" alt="Карточка Senko"></a>
  &nbsp;
  <a href="docs/screenshots/settings.png"><img src="docs/screenshots/settings.png" width="28%" alt="Настройки оформления"></a>
</p>

## что добавил

внизу главной теперь есть подборки и разработчики. все мои приложения можно найти в профиле sqmrak. там же видно скачивания, просмотры и рейтинг.

в карточку приложения добавил комментарии и полноэкранный просмотр скриншотов. листай вбок, увеличивай двойным тапом или двумя пальцами. чтобы закрыть, смахни вверх или вниз.

каталог, поиск, топы, версии и комментарии читаю прямо со страниц [iklassika.ru](https://iklassika.ru/).

## оформление

современная тема и Material 3 Expressive работают даже на ios 5. с ios 5 по 7 оставил ещё и классику со скевоморфизмом.

акцентный цвет можно поменять в любой теме. у классики есть светлый и тёмный варианты, у современной и md3 ещё и чёрный.

в настройках в разделе «Приложение» можно выбрать русский или английский. описания и комментарии остаются на языке оригинала.

## загрузки

для установки нужен джейлбрейк. если на сайте несколько версий приложения, перед скачиванием можно выбрать нужную. для ipa клиент проверяет наличие AppSync.

если хочешь ставить deb прямо из айклассики, ставь саму айклассику из deb. в ipa нет `ikdpkg`, поэтому после скачивания можно скопировать путь к deb или открыть его в менеджере пакетов.

файлы лежат в `/var/mobile/Media/Downloads/iKlassikaExtra/`, а если система туда не пускает, в `Documents/iKlassikaExtra/` самого клиента. после установки или ошибки временный файл удаляется. deb для ручной установки остаётся. очередь сбрасывается при закрытии клиента.

## сборка

собираю через `meow`. в одном бинарнике armv7 с ios 5.0 и arm64 с ios 7.0.

нужны libpng и libwebp. свой набор эмодзи можно указать в `IK_EMOJI`.

```sh
meow test
meow build ipa deb
meow build check-packages
```

на выходе `build/iKlassikaExtra.ipa` и `build/iKlassikaExtra.deb`. deb ставится в `/Applications/iKlassikaExtra.app`. bundle id `com.iklassikaextra.app`.

для armv7 беру `$THEOS/sdks/iPhoneOS8.1.sdk`. для проверки импортов нужны sdk 5.1 и 7.1, для проверки пакетов python 3.11+ и `dpkg-deb`.

пути можно поменять через `IK_TC`, `IK_SDK_V7`, `IK_CRT_V7`, `MEOW_SDK_ARM64`, `IK_SDK_V5` и `IK_SDK_V7_RUNTIME`.

если менял [master.png](assets/master.png), пересобери иконки и экраны запуска командой `meow build icons-home launch-main glyphs-ui`. [лицензия на Cookie12Sided](assets/LICENSE).

эмодзи из Twemoji и Noto Emoji 3D. [лицензии](Resources/Fonts/Emoji-NOTICE.txt).
