-- Russian. Only override keys from enUS.lua; missing keys fall back to English.
-- Emote names and commands come translated from the game client; these are Pantomime's own strings.
-- Titles keep the game font in this locale (Space Grotesk has no Cyrillic; see UI/Theme.lua).
if GetLocale() ~= "ruRU" then
	return
end

local _, ns = ...
local L = ns.L

L.YES = "да"
L.NO = "нет"
L.AND_MORE = "(ещё %d)"

-- Panel
L.TAB_FAVORITES = "Избранное"
L.TAB_RECENT = "Недавние"
L.TAB_ANIMATED = "С анимацией"
L.TAB_VOICE = "Голос"
L.TAB_ALL = "Все"
L.TAB_CUSTOM = "Свои"
L.TARGET_LABEL = "Цель"
L.SEARCH_PLACEHOLDER = "Поиск эмоций... Enter выполняет первую"
L.PANEL_HINT =
	"Вверх/Вниз выбор · Enter выполнить · Shift+Enter не закрывать · 1-9 быстро"
L.PANEL_HINT_GRID =
	"Стрелки выбор · Enter выполнить · Shift+Enter не закрывать · 1-9 быстро"
L.VIEW_LIST = "Список"
L.VIEW_GRID = "Сетка"
L.VIEW_TOGGLE_TOOLTIP =
	"Переключает между списком и сеткой. Выбор сохраняется."
L.NO_TARGET = "нет"
L.EMPTY_FAVORITES =
	"В избранном пока пусто.\nЩелкните правой кнопкой по эмоции, чтобы добавить ее."
L.EMPTY_RECENT = "Здесь появятся эмоции, которые вы используете."
L.EMPTY_LIST = "Здесь ничего нет."
L.EMPTY_SEARCH = "Нет эмоций по запросу «%s»."
L.EMPTY_NOT_READY = "Список эмоций еще не загружен."
L.EMPTY_CUSTOM =
	"Своих эмоций пока нет.\nНажмите + в заголовке, чтобы написать свою эмоцию или последовательность."

-- Categories (Data/Categories.lua)
L.CATEGORY_GREETINGS = "Приветствия"
L.CATEGORY_FRIENDLY = "Дружеские"
L.CATEGORY_FUN = "Смех и веселье"
L.CATEGORY_EMOTIONS = "Чувства"
L.CATEGORY_ROMANCE = "Романтика"
L.CATEGORY_HOSTILE = "Враждебные"
L.CATEGORY_ACTIONS = "Действия"
L.CATEGORY_POSTURES = "Позы"
L.CATEGORY_GROUP = "Бой и группа"
L.CATEGORY_OTHER = "Прочее"

-- Tooltip and flags
L.TOOLTIP_ALIASES = "Также: %s"
L.TOOLTIP_CLICK = "Щелчок: выполнить"
L.TOOLTIP_SHIFT_CLICK = "Shift+щелчок: выполнить, не закрывая панель"
L.TOOLTIP_DRAG_REORDER = "Перетащить: изменить место в избранном"
L.TOOLTIP_RIGHT_CLICK = "Правый щелчок: действия"
L.FLAG_ANIMATED = "С анимацией"
L.FLAG_VOICE = "Голос"
L.FLAG_FACTION_ONLY = "Только %s"
L.FLAG_RESTRICTED = "В прошлый раз игра не разрешила эту эмоцию."
L.TOOLTIP_HIDDEN = "Скрыта из списков"
L.TOOLTIP_NOT_IN_FOREVER = "В WoW Forever этой эмоции пока нет: игра её игнорирует, "
	.. "поэтому она скрыта из списков."
L.FACTION_ALLIANCE = "Альянс"
L.FACTION_HORDE = "Орда"

-- Context menu
L.MENU_ADD_FAVORITE = "Добавить в избранное"
L.MENU_REMOVE_FAVORITE = "Убрать из избранного"
L.MENU_MOVE_UP = "Переместить выше"
L.MENU_MOVE_DOWN = "Переместить ниже"
L.MENU_PUT_IN_CHAT = "Вставить команду в чат"
L.MENU_HIDE = "Скрыть из списков"
L.MENU_UNHIDE = "Снова показывать в списках"
L.HIDDEN_DONE =
	"Эмоция «%s» скрыта на вкладках «С анимацией», «Голос» и «Все». Поиск по-прежнему её находит."

-- Performing
L.EMOTE_RESTRICTED = "Игра сейчас не разрешила %s."
L.EMOTE_FAILED =
	"«%s» не удалось выполнить. Введите /panto debug и сообщите об ошибке."
L.WARN_TEXT_NEEDS_HARDWARE = "Текст эмоции можно отправить только сразу после щелчка или нажатия клавиши. "
	.. "Он не был отправлен."

-- Key bindings (Options > Keybindings > Pantomime)
L.BINDING_TOGGLE = "Открыть или закрыть панель эмоций"
L.BINDING_TOGGLE_CURSOR = "Открыть панель эмоций у курсора"
L.BINDING_WHEEL = "Колесо эмоций %d (удерживать)"
L.BINDING_FAVORITE = "Избранная эмоция %d"
L.FAVORITE_EMPTY =
	"У быстрой клавиши %d нет эмоции. Правый щелчок по эмоции в панели > Быстрая клавиша."

-- Wheels
L.WHEEL_TITLE = "Колесо %d"
L.WHEEL_EMPTY =
	"Это колесо пустое. Правый щелчок по эмоциям в панели > Колеса, чтобы добавить их."
L.WHEEL_HINT_HOLD =
	"Наведите и отпустите, чтобы выполнить. Отпустите в центре, чтобы отменить."
L.WHEEL_HINT_CLICK =
	"Левый щелчок: выполнить. Правый щелчок или ESC: отменить."
L.WHEEL_FULL =
	"Колесо %d заполнено. Сначала уберите эмоцию или добавьте ячейки."
L.WHEEL_MODE_CLICK =
	"Теперь колеса открываются клавишей, а эмоция выполняется щелчком."
L.WHEEL_MODE_HOLD =
	"Теперь колеса работают так: удерживайте клавишу и отпустите на эмоции."
L.MENU_SHORTCUT = "Быстрая клавиша"
L.MENU_SHORTCUT_N = "Клавиша %d"
L.MENU_SHORTCUT_N_KEY = "Клавиша %d (%s)"
L.MENU_WHEELS = "Колеса"
L.MENU_IN_THIS_WHEEL = "В этом колесе"
L.MENU_WHEEL_SLOTS = "Ячейки"
L.MENU_WHEEL_OPEN = "Открыть это колесо"
L.MENU_WHEEL_CLEAR = "Очистить это колесо"
L.MENU_EDIT_WHEELS = "Настроить колеса..."
L.TOOLTIP_SHORTCUT = "Клавиша: %s"
L.TOOLTIP_CLICK_ASSIGN = "Щелчок: в ячейку %d колеса %d"
L.TOOLTIP_SHIFT_CLICK_PERFORM = "Shift+щелчок: выполнить"

-- Wheel editor (drawer beside the panel)
L.WHEEL_EDITOR_TITLE = "Колеса"
L.WHEEL_EDITOR_BUTTON_TOOLTIP = "Выбрать эмоции для каждого колеса"
L.WHEEL_EDITOR_KEY = "Удерживайте %s, чтобы открыть"
L.WHEEL_EDITOR_NO_KEY =
	"Клавиша не назначена: Настройки > Назначение клавиш > Pantomime"
L.WHEEL_EDITOR_SLOT_N = "ЯЧЕЙКА %d"
L.WHEEL_EDITOR_EMPTY_SLOT = "Пусто"
L.WHEEL_EDITOR_SLOT_CLICK = "Щелчок: сюда попадут эмоции из списка"
L.WHEEL_EDITOR_SLOT_RIGHT_CLICK = "Правый щелчок: очистить ячейку"
L.WHEEL_EDITOR_SLOTS = "Ячейки"
L.WHEEL_EDITOR_TRY = "Попробовать"
L.WHEEL_EDITOR_EMPTY = "Очистить колесо"
L.WHEEL_EDITOR_HELP = "Выберите ячейку и щелкайте по эмоциям в списке: каждая заполняет выбранную ячейку, "
	.. "и следующая пустая выбирается сама. Shift+щелчок по эмоции выполняет ее."
L.TOOLTIP_IN_WHEELS = "В колесе: %s"

-- Chat button
L.CHAT_BUTTON_LEFT = "Щелчок: открыть или закрыть панель эмоций"
L.CHAT_BUTTON_RIGHT = "Правый щелчок: открыть колесо"
L.MENU_OPEN_WHEEL = "Открыть колесо %d"
L.MENU_HIDE_CHAT_BUTTON = "Скрыть эту кнопку"
L.CHAT_BUTTON_HIDDEN =
	"Кнопка чата скрыта. Введите /panto chatbutton, чтобы вернуть ее."
L.CHAT_BUTTON_SHOWN = "Кнопка чата показана."

-- Addon Compartment
L.COMPARTMENT_LEFT_CLICK =
	"Щелкните, чтобы открыть или закрыть панель эмоций."

-- Slash commands
L.SLASH_HELP_HEADER = "Команды:"
L.SLASH_HELP_TOGGLE = "/panto - открыть или закрыть панель эмоций"
L.SLASH_HELP_EMOTE =
	"/panto <эмоция> - выполнить эмоцию или свою эмоцию по названию"
L.SLASH_HELP_WHEEL = "/panto wheel <1-4> - открыть колесо"
L.SLASH_HELP_WHEELS = "/panto wheels - выбрать эмоции для каждого колеса"
L.SLASH_HELP_WHEELMODE =
	"/panto wheelmode - колеса: удерживать и отпустить или подтверждать щелчком"
L.SLASH_HELP_CHATBUTTON = "/panto chatbutton - показать или скрыть кнопку чата"
L.SLASH_HELP_PREVIEW =
	"/panto preview - включить или выключить анимированный предпросмотр"
L.SLASH_HELP_NEW = "/panto new - написать свою эмоцию или последовательность"
L.SLASH_HELP_EXPORT =
	"/panto export - экспортировать свои эмоции, избранное и колеса в виде текста"
L.SLASH_HELP_IMPORT = "/panto import - импортировать такой текст"
L.SLASH_WHEEL_USAGE = "Использование: /panto wheel <1-4>"
L.SLASH_HELP_DEBUG = "/panto debug - показать и сохранить диагностику"
L.SLASH_HELP_TEST = "/panto test - открыть окно проверки в игре"
L.SLASH_HELP_STOP = "/panto stop - остановить последовательность или проверку"
L.SLASH_HELP_RESET = "/panto reset - сбросить положение, размер и масштаб панели"
L.SLASH_HELP_HELP = "/panto help - показать этот список"
L.SLASH_UNKNOWN = "Неизвестная команда или эмоция «%s». Введите /panto help."
L.PANEL_RESET_DONE = "Положение, размер и масштаб панели сброшены."
L.NOTHING_TO_STOP = "Сейчас ничего не выполняется."

-- /panto debug
L.DEBUG_HEADER = "Диагностика:"
L.DEBUG_BUILD = "Версия %s, сборка %s, интерфейс %s"
L.DEBUG_PROJECT = "WOW_PROJECT_ID %s, MAXEMOTEINDEX %s"
L.DEBUG_COUNTS = "Эмоций: %d, команд: %d"
L.DEBUG_NO_COMMANDS = "Токены без команд: %s"
L.DEBUG_UNCATEGORIZED = "Без категории (%d): %s"
L.DEBUG_API = "PerformEmote %s, SendChatMessage %s, EmoteList %s, TextEmoteSpeechList %s, "
	.. "hash_EmoteTokenList %s, DoEmote %s"
L.DEBUG_FLAGS = "Данные эмоций из сборки %s; неизвестные ей токены (%d): %s"
L.DEBUG_RETAIL_ONLY = "Только в данных Retail, скрыты, потому что Forever "
	.. "их игнорирует (%d): %s"
L.DEBUG_LAST_RETURN = "Последний ответ PerformEmote: %s"
L.DEBUG_MINIMAP = "Кнопка у миникарты: %s" -- %s: libdbicon, own or none
L.DEBUG_SAVED = "Сохранено в PantomimeDB.debug (WTF\\Account\\<учетная запись>\\SavedVariables\\Pantomime.lua "
	.. "после /reload)."

-- /panto test
L.TEST_TITLE = "Проверка Pantomime"
L.TEST_WARNING = "Эти проверки по-настоящему выполняют эмоции и отправляют короткую строку /e. Запускайте их "
	.. "в тихом месте, без цели. Повторите каждый случай в бою (на манекене) и в подземелье. Результаты "
	.. "выводятся в чат и сохраняются для /panto debug."
L.TEST_CASE_EMOTE_CLICK = "Эмоция (щелчок)"
L.TEST_CASE_EMOTE_TIMER = "Эмоция (таймер 1 с)"
L.TEST_CASE_TEXT_CLICK = "Текст /e (щелчок)"
L.TEST_CASE_TEXT_TIMER = "Текст /e (таймер 1 с)"
L.TEST_ALL_BUTTON = "Проверить все эмоции"
L.TEST_STOP_BUTTON = "Стоп"
L.TEST_STATUS_IDLE = "Выберите проверку."
L.TEST_TEXT_LINE = "машет рукой. (проверка Pantomime)"
L.TEST_RESULT_LINE = "%s: %s (бой: %s, подземелье: %s, ответ: %s)"
L.TEST_OUTCOME_SUCCESS = "успешно"
L.TEST_OUTCOME_NO_ECHO = "нет отклика в чате (заблокировано?)"
L.TEST_OUTCOME_BLOCKED = "заблокировано"
L.TEST_OUTCOME_ERROR = "ошибка"
L.TEST_OUTCOME_SUPERSEDED = "заменено более новой проверкой"
L.TEST_ECHO_MISMATCH =
	"Пришло событий эмоций в чате: %d, но ни одно не от вас (сохранено для отчета)"
L.TEST_ALL_STARTED =
	"Проверка эмоций: %d, по одной в секунду (около %d мин). /panto stop отменяет."
L.TEST_ALL_PROGRESS = "Проверка всех эмоций: %d / %d"
L.TEST_ALL_SUMMARY = "Проверено %d из %d: успешно %d, без отклика %d, ошибок %d."
L.TEST_ALL_NO_ECHO = "Без отклика: %s"
L.TEST_ALL_RESTRICTED = "Запрещено игрой: %s"
L.TEST_ALL_ERRORS = "Ошибки: %s"

-- Custom emotes: list rows, tooltips and menus
L.ROW_NEXT_STEP = "далее: шаг %d/%d"
L.ROW_CHAIN_STEPS = "эмоций подряд: %d"
L.ROW_PLAYING = "выполняется %d/%d"
L.TOOLTIP_MODE_SINGLE = "Своя эмоция"
L.TOOLTIP_MODE_STEPS =
	"Пошаговая последовательность: каждое нажатие выполняет следующий шаг"
L.TOOLTIP_MODE_CHAIN =
	"Последовательность: одно нажатие выполняет все эмоции"
L.TOOLTIP_RANDOM_LINES = "Случайная строка из %d"
L.TOOLTIP_STEP_DELAY = "(+%s с) %s"
L.TOOLTIP_CLICK_STEP = "Щелчок: использовать в шаге %d"
L.MENU_EDIT_CUSTOM = "Изменить..."
L.MENU_DUPLICATE_CUSTOM = "Копировать"
L.MENU_DELETE_CUSTOM = "Удалить"
L.MENU_DELETE_CONFIRM = "Да, удалить «%s»"
L.MENU_NEW_CUSTOM_FROM = "Новая своя эмоция на основе этой..."
L.CUSTOM_COPY_NAME = "%s (копия)"
L.CUSTOM_DELETED = "«%s» удалена."
L.CUSTOM_STEP_FAILED =
	"Один из шагов «%s» не удался. Введите /panto debug и сообщите об ошибке."
L.NEW_CUSTOM_TOOLTIP = "Написать свою эмоцию или последовательность"
L.SEQUENCE_STOPPED =
	"Последовательность «%s» остановлена: игра не разрешила одну из ее эмоций."

-- Custom emote editor (drawer beside the panel)
L.EDITOR_TITLE_NEW = "Новая своя эмоция"
L.EDITOR_TITLE_EDIT = "Изменить свою эмоцию"
L.EDITOR_NAME = "Название"
L.EDITOR_NAME_PLACEHOLDER = "напр. Глубокий поклон"
L.EDITOR_CATEGORY = "Категория"
L.EDITOR_ICON = "Значок"
L.EDITOR_ICON_HINT = "Щелкните, чтобы выбрать значок для списка и колес."
L.EDITOR_TYPE = "Тип"
L.MODE_SINGLE = "Одна"
L.MODE_STEPS = "Шаги"
L.MODE_CHAIN = "Цепочка"
L.EDITOR_MODE_HELP_SINGLE = "Одна эмоция и/или одна строка текста."
L.EDITOR_MODE_HELP_STEPS =
	"Каждое нажатие выполняет следующий шаг: эмоцию и текст."
L.EDITOR_MODE_HELP_CHAIN = "Одно нажатие выполняет все эмоции с паузами."
L.EDITOR_ADD_STEP = "Добавить шаг"
L.EDITOR_REMOVE_STEP = "Удалить шаг"
L.EDITOR_STEP_N = "Шаг %d из %d"
L.EDITOR_WHAT_IT_DOES = "Что делает"
L.EDITOR_EMOTE = "Игровая эмоция"
L.EDITOR_PICK_EMOTE = "Щелкните эмоцию в списке"
L.EDITOR_PICK_HELP =
	"Щелкните любую эмоцию в списке панели, чтобы использовать ее здесь."
L.EDITOR_PICK_CLEAR = "Правый щелчок: без игровой эмоции"
L.EDITOR_TEXT = "Текст (/e) - %t цель, %n ваше имя, %f первое имя"
L.EDITOR_TEXT_PLACEHOLDER = "напр. низко кланяется %t."
L.EDITOR_LINES = "Случайные строки"
L.EDITOR_LINE_N = "Строка %d из %d"
L.EDITOR_LINE_REMOVE = "Правый щелчок: удалить эту строку"
L.EDITOR_ADD_LINE = "Добавить строку"
L.EDITOR_ADD_LINE_TOOLTIP = "Каждое использование отправляет одну из строк, выбранную случайно и никогда не ту же "
	.. "дважды подряд. Текст без цели заменяет любую из них."
L.EDITOR_ALT_TEXT = "Текст, когда нет цели"
L.EDITOR_ALT_PLACEHOLDER = "напр. низко кланяется."
L.EDITOR_DELAY = "Пауза перед этим шагом"
L.EDITOR_RESET = "Начать заново после (бездействия)"
L.EDITOR_SECONDS = "%s с"
L.EDITOR_PREVIEW = "Предпросмотр"
L.EDITOR_PREVIEW_TARGET = "С целью: "
L.EDITOR_PREVIEW_ALONE = "Без цели: "
L.EDITOR_PREVIEW_EMPTY = "Нет текста: только игровая эмоция."
L.EDITOR_PREVIEW_NO_TEXT = "(нет текста)"
L.EDITOR_SAMPLE_TARGET = "Тралл"
L.EDITOR_WARNING_TEXT_AFTER_PAUSE = "Этот текст не будет отправлен: WoW разрешает модификациям отправлять текст /e "
	.. "только сразу после щелчка или нажатия клавиши, а не после паузы. Выполнится только эмоция этого шага."
L.EDITOR_WARNING_NO_ALT_TEXT = "Без цели предложения с %t будут пропущены."
L.EDITOR_ERROR_NAME_REQUIRED = "Дайте ей название."
L.EDITOR_ERROR_NOTHING_TO_DO = "Выберите игровую эмоцию или напишите текст."
L.EDITOR_ERROR_FULL =
	"У вас слишком много своих эмоций. Сначала удалите некоторые."
L.EDITOR_CUSTOM_NOT_STEP =
	"Своя эмоция не может быть шагом другой. Shift+щелчок выполняет ее."
L.EDITOR_SAVE = "Сохранить"
L.EDITOR_CANCEL = "Отмена"
L.EDITOR_SAVED = "«%s» сохранена."

-- Sequence bar
L.TOAST_STOP_HINT = "ESC или щелчок: остановить"

-- Export / import
L.SHARE_BUTTON_TITLE = "Поделиться"
L.SHARE_BUTTON_TOOLTIP = "Экспорт и импорт своих эмоций, избранного и колес"
L.SHARE_EXPORT_TITLE = "Экспорт"
L.SHARE_IMPORT_TITLE = "Импорт"
L.SHARE_EXPORT_INTRO = "Скопируйте этот текст (Ctrl+C) и вставьте куда угодно, например в Discord. "
	.. "Любой с Pantomime сможет его импортировать."
L.SHARE_IMPORT_INTRO = "Вставьте экспорт (Ctrl+V). Свои эмоции добавятся к вашим; избранное и колеса "
	.. "заменят ваши. Снимите отметку с того, что вам не нужно."
L.SHARE_PART_CUSTOM = "Свои эмоции"
L.SHARE_PART_FAVORITES = "Избранное"
L.SHARE_PART_WHEELS = "Колеса"
L.SHARE_SELECT_ALL = "Выбрать все"
L.SHARE_IMPORT_BUTTON = "Импортировать"
L.SHARE_CLOSE = "Закрыть"
L.SHARE_EXPORT_HINT = "Текст выделен: нажмите Ctrl+C, чтобы скопировать его."
L.SHARE_IMPORT_HINT =
	"Из текста читаются только данные; он никогда не выполняется как код."
L.SHARE_IMPORTED = "Импортировано: своих эмоций %d, избранных %d, колес %d."
L.SHARE_SKIPPED =
	"Пропущено записей: %d (неизвестные эмоции или неверные данные)."
L.SHARE_ERROR_TOO_LONG = "Этот текст слишком длинный для экспорта Pantomime."
L.SHARE_ERROR_NOT_JSON =
	"Этот текст не является экспортом Pantomime (его не удалось прочитать)."
L.SHARE_ERROR_NOT_PANTOMIME = "Этот текст не является экспортом Pantomime."
L.SHARE_ERROR_NEWER_FORMAT =
	"Этот экспорт сделан более новой версией Pantomime. Сначала обновите модификацию."
L.SHARE_ERROR_EMPTY = "В этом экспорте нечего импортировать."

-- Emote icons (Data/Icons.lua); the custom emote editor lists them by these names
L.ICON_AUTOMATIC = "Автоматически (категория)"
L.ICON_HAND = "Рука"
L.ICON_SMILE = "Улыбка"
L.ICON_LAUGH = "Смех"
L.ICON_DROP = "Слеза"
L.ICON_HEART = "Сердце"
L.ICON_BOLT = "Молния"
L.ICON_SPARK = "Искра"
L.ICON_SEAT = "Сиденье"
L.ICON_SHIELD = "Щит"
L.ICON_BUBBLE = "Облачко реплики"
L.ICON_MUSIC = "Музыка"
L.ICON_MOON = "Луна"
L.ICON_FLAG = "Знамя"

-- Animated preview beside the panel
L.PREVIEW_ON =
	"Анимированный предпросмотр включен: наведите курсор на эмоцию в панели."
L.PREVIEW_OFF =
	"Анимированный предпросмотр выключен. Введите /panto preview, чтобы включить его снова."
L.PREVIEW_NO_ANIMATION = "У вашего персонажа нет анимации для этой эмоции."

-- Floating button and Addon Compartment
L.MENU_HIDE_FLOATING_BUTTON = "Скрыть эту кнопку"
L.FLOATING_BUTTON_SHOWN =
	"Плавающая кнопка показана. Перетащите ее куда угодно."
L.FLOATING_BUTTON_HIDDEN =
	"Плавающая кнопка скрыта. Введите /panto button, чтобы вернуть ее."
L.FLOATING_BUTTON_DRAG = "Перетащить: переместить"
L.COMPARTMENT_RIGHT_CLICK = "Правый щелчок: настройки"
L.SLASH_HELP_BUTTON = "/panto button - показать или скрыть плавающую кнопку"
L.SLASH_HELP_CONFIG = "/panto config - открыть настройки"

-- Minimap button (UI/MinimapButton.lua)
L.MENU_OPTIONS = "Настройки"
L.MENU_HIDE_MINIMAP_BUTTON = "Скрыть эту кнопку"
L.MINIMAP_BUTTON_RIGHT = "Правый щелчок: колеса и настройки"
L.MINIMAP_BUTTON_DRAG = "Перетащить: двигать вокруг миникарты"
L.MINIMAP_BUTTON_SHOWN = "Кнопка у миникарты показана."
L.MINIMAP_BUTTON_HIDDEN =
	"Кнопка у миникарты скрыта. Введите /panto minimap, чтобы вернуть ее."
L.SLASH_HELP_MINIMAP = "/panto minimap - показать или скрыть кнопку у миникарты"
L.SETTINGS_MINIMAP_BUTTON = "Кнопка у миникарты"
L.SETTINGS_MINIMAP_BUTTON_TOOLTIP = "Кнопка на краю миникарты: левый щелчок открывает панель, "
	.. "правый показывает колеса и настройки. "
	.. "Аддоны, собирающие кнопки миникарты, могут забрать ее."

-- Options (Options > AddOns > Pantomime)
L.SETTINGS_SECTION_PANEL = "Панель"
L.SETTINGS_OPEN_AT_CURSOR = "Открывать у курсора"
L.SETTINGS_OPEN_AT_CURSOR_TOOLTIP =
	"Открывать панель под курсором, а не на сохраненном месте."
L.SETTINGS_CLOSE_AFTER = "Закрывать после эмоции"
L.SETTINGS_CLOSE_AFTER_TOOLTIP =
	"Закрывать панель после выполнения эмоции. Shift+щелчок всегда оставляет ее открытой."
L.SETTINGS_SORT = "Сортировка"
L.SETTINGS_SORT_TOOLTIP = "Порядок вкладок «С анимацией», «Голос», «Все» и «Свои». "
	.. "Избранное хранит ваш порядок, а в «Недавних» сначала последние."
L.SETTINGS_SORT_ALPHA = "По названию"
L.SETTINGS_SORT_USAGE = "Частые сначала"
L.SETTINGS_VIEW = "Вид"
L.SETTINGS_VIEW_TOOLTIP =
	"Показывать эмоции списком строк или сеткой плиток. Кнопка в заголовке тоже переключает вид."
L.SETTINGS_VIEW_LIST = "Список"
L.SETTINGS_VIEW_GRID = "Сетка"
L.SETTINGS_SCALE = "Масштаб"
L.SETTINGS_SCALE_TOOLTIP = "Размер панели и ее боковых окон."
L.SETTINGS_PREVIEW = "Анимированный предпросмотр"
L.SETTINGS_PREVIEW_TOOLTIP =
	"При наведении на эмоцию ваш персонаж показывает ее рядом с панелью."
L.SETTINGS_SHOW_HIDDEN = "Показывать скрытые эмоции"
L.SETTINGS_SHOW_HIDDEN_TOOLTIP = "Показывать скрытые эмоции и те, которых пока нет в WoW Forever, на вкладках "
	.. "«С анимацией», «Голос» и «Все» приглушенными. Поиск находит их всегда."
L.SETTINGS_UNHIDE_ALL = "Скрытые эмоции"
L.SETTINGS_UNHIDE_ALL_BUTTON = "Показать все"
L.SETTINGS_UNHIDE_ALL_TOOLTIP = "Вернуть все скрытые эмоции в списки."
L.UNHIDE_ALL_DONE = "Скрытых эмоций возвращено в списки: %d."
L.SETTINGS_RESET_POSITION = "Положение и размер панели"
L.SETTINGS_RESET_BUTTON = "Сбросить"
L.SETTINGS_RESET_POSITION_TOOLTIP =
	"Вернуть панель в центр экрана с размером и масштабом по умолчанию."
L.SETTINGS_SECTION_WHEELS = "Колеса"
L.SETTINGS_WHEEL_CLICK = "Подтверждать щелчком"
L.SETTINGS_WHEEL_CLICK_TOOLTIP = "Клавиша колеса открывает его, а эмоция выполняется щелчком, "
	.. "вместо того чтобы удерживать клавишу и отпускать ее."
L.SETTINGS_MOUSEOVER = "Цель под курсором мыши"
L.SETTINGS_MOUSEOVER_TOOLTIP = "Если нажать быструю клавишу избранного или клавишу колеса, наведя курсор на "
	.. "другого игрока, эмоция будет направлена на него, а не на вашу цель."
L.SETTINGS_SECTION_SEQUENCES = "Последовательности"
L.SETTINGS_CHAIN_DELAY = "Пауза по умолчанию"
L.SETTINGS_CHAIN_DELAY_TOOLTIP = "Пауза перед каждым новым шагом последовательности анимаций. "
	.. "Ее можно изменить для каждого шага в редакторе."
L.SETTINGS_SECONDS = "%d с"
L.SETTINGS_SECTION_BUTTONS = "Кнопки"
L.SETTINGS_CHAT_BUTTON = "Кнопка чата"
L.SETTINGS_CHAT_BUTTON_TOOLTIP =
	"Маленькая кнопка рядом с чатом: левый щелчок открывает панель, правый — колеса."
L.SETTINGS_FLOATING_BUTTON = "Плавающая кнопка"
L.SETTINGS_FLOATING_BUTTON_TOOLTIP =
	"Круглая кнопка, которую можно перетащить в любое место экрана."
L.SETTINGS_SECTION_DATA = "Данные"
L.SETTINGS_RESET_DATA = "Сбросить все данные"
L.SETTINGS_RESET_DATA_BUTTON = "Сбросить..."
L.SETTINGS_RESET_DATA_TOOLTIP = "Стереть избранное, колеса, свои эмоции, настройки и недавние эмоции "
	.. "этого персонажа. Сначала сделайте экспорт, если хотите их сохранить."
L.SETTINGS_RESET_DATA_CONFIRM_TITLE = "Стереть все данные Pantomime?"
L.SETTINGS_RESET_DATA_CONFIRM = "Да, стереть все"
L.SETTINGS_RESET_DATA_DONE = "Все данные сброшены к значениям по умолчанию."
L.SETTINGS_CANCEL = "Отмена"

-- Полоса эмоций (UI/EmoteBar.lua); "панель эмоций" is already the main window
L.BAR_TITLE = "Полоса эмоций"
L.BAR_MENU_LAYOUT = "Расположение"
L.BAR_LAYOUT_N = "%d × %d"
L.BAR_MENU_SLOTS = "Ячейки: %d"
L.BAR_MENU_LOCK = "Закрепить"
L.BAR_MENU_FOLD = "Свернуть"
L.BAR_MENU_UNFOLD = "Развернуть"
L.BAR_MENU_OPEN_PANEL = "Открыть Pantomime"
L.BAR_MENU_HIDE = "Скрыть полосу"
L.BAR_SHOWN = "Полоса эмоций показана. На ней ваше избранное по порядку."
L.BAR_HIDDEN =
	"Полоса эмоций скрыта. Введите /panto bar, чтобы показать её снова."
L.BAR_FULL =
	"Полоса эмоций показывает первые %d избранных. Меняйте порядок во вкладке «Избранное», чтобы выбрать какие."
L.BAR_FREE_SLOT = "Свободная ячейка"
L.BAR_FREE_SLOT_TEXT =
	"Полоса показывает избранное по порядку. Добавьте ещё эмоции в избранное, чтобы заполнить её."
L.BAR_FREE_SLOT_CLICK = "Щелчок: открыть вкладку «Избранное»"
L.BAR_RIGHT_CLICK = "Правый щелчок: настройки полосы"
L.BAR_FOLD_HINT = "Щелчок: свернуть полосу"
L.BAR_UNFOLD_HINT = "Щелчок: развернуть полосу"
L.BINDING_TOGGLE_BAR = "Показать или скрыть полосу эмоций"
L.SLASH_HELP_BAR = "/panto bar - показать или скрыть полосу эмоций"
L.MENU_EMOTE_BAR = "Полоса эмоций"
L.SETTINGS_EMOTE_BAR = "Полоса эмоций"
L.SETTINGS_EMOTE_BAR_TOOLTIP = "Избранные эмоции в виде кнопок, которые всегда на экране, как панель команд. "
	.. "Правый щелчок по ней меняет расположение, закрепляет или сворачивает её."

-- Performer: клиент проигнорировал эмоцию от аддона (ограничения аддонов)
L.EMOTE_BLOCKED = "WoW не разрешает аддонам выполнять эмоции здесь (PvP-матчи и некоторые подземелья). "
	.. "Введите её в чат: %s"
