import Foundation

public enum Lang: String, CaseIterable {
    case ru, en, uk, es, fr
}

public enum L10n {
    /// Current interface language (set by the app from settings).
    public static var lang: Lang = .ru

    /// Resolves "" (system) / "ru" / "en" / "uk" / "es" / "fr".
    public static func resolve(_ code: String) -> Lang {
        if let l = Lang(rawValue: code) { return l }
        for pref in Locale.preferredLanguages {
            if pref.hasPrefix("uk") { return .uk }
            if pref.hasPrefix("ru") { return .ru }
            if pref.hasPrefix("en") { return .en }
            if pref.hasPrefix("es") { return .es }
            if pref.hasPrefix("fr") { return .fr }
        }
        return .en
    }
}

/// Translate a key; "{0}", "{1}" are replaced with args.
public func tr(_ key: String, _ args: String...) -> String {
    guard let row = strings[key] else { return key }
    var s: String
    switch L10n.lang {
    case .ru: s = row.0
    case .en: s = row.1
    case .uk: s = row.2
    case .es: s = row.3
    case .fr: s = row.4
    }
    for (i, a) in args.enumerated() {
        s = s.replacingOccurrences(of: "{\(i)}", with: a)
    }
    return s
}

// (ru, en, uk, es, fr)
private let strings: [String: (String, String, String, String, String)] = [
    // Engine errors
    "unknownChar": ("неизвестный символ «{0}»", "unknown character “{0}”", "невідомий символ «{0}»", "carácter desconocido «{0}»", "caractère inconnu « {0} »"),
    "badNumber": ("неверное число", "invalid number", "невірне число", "número no válido", "nombre non valide"),
    "unclear": ("непонятно: «{0}»", "unexpected: “{0}”", "незрозуміло: «{0}»", "no se entiende: «{0}»", "incompréhensible : « {0} »"),
    "convertTo": ("во что перевести?", "convert to what?", "у що перевести?", "¿convertir a qué?", "convertir en quoi ?"),
    "unknownUnit": ("неизвестная единица «{0}»", "unknown unit “{0}”", "невідома одиниця «{0}»", "unidad desconocida «{0}»", "unité inconnue « {0} »"),
    "pctOfPct": ("процент от процента", "percent of a percent", "відсоток від відсотка", "porcentaje de un porcentaje", "pourcentage d’un pourcentage"),
    "expectedParen": ("ожидалась «)»", "expected “)”", "очікувалась «)»", "se esperaba «)»", "« ) » attendue"),
    "incomplete": ("выражение не закончено", "incomplete expression", "вираз не закінчено", "expresión incompleta", "expression incomplète"),
    "unexpected": ("неожиданное «{0}»", "unexpected “{0}”", "несподіване «{0}»", "«{0}» inesperado", "« {0} » inattendu"),
    "noPrev": ("нет предыдущего результата", "no previous result", "немає попереднього результату", "no hay resultado anterior", "pas de résultat précédent"),
    "curPct": ("валюта и процент вместе", "currency with a percent", "валюта разом із відсотком", "divisa junto con porcentaje", "devise avec un pourcentage"),
    "unknown": ("неизвестно: «{0}»", "unknown: “{0}”", "невідомо: «{0}»", "desconocido: «{0}»", "inconnu : « {0} »"),
    "pctConvert": ("процент нельзя перевести в {0}", "can't convert a percent to {0}", "відсоток не можна перевести в {0}", "un porcentaje no se puede convertir a {0}", "impossible de convertir un pourcentage en {0}"),
    "pctAdd": ("нельзя сложить процент и число", "can't add a percent to a number", "не можна додати відсоток до числа", "no se puede sumar un porcentaje a un número", "impossible d’ajouter un pourcentage à un nombre"),
    "mulUnits": ("нельзя перемножить {0} и {1}", "can't multiply {0} by {1}", "не можна перемножити {0} і {1}", "no se puede multiplicar {0} por {1}", "impossible de multiplier {0} par {1}"),
    "divZero": ("деление на ноль", "division by zero", "ділення на нуль", "división por cero", "division par zéro"),
    "divUnits": ("нельзя разделить {0} на {1}", "can't divide {0} by {1}", "не можна поділити {0} на {1}", "no se puede dividir {0} entre {1}", "impossible de diviser {0} par {1}"),
    "needDiameter": ("для перевода расхода в скорость укажите диаметр трубы: 1500 m3/h in m/s at 500 mm", "flow ↔ speed needs a pipe diameter: 1500 m3/h in m/s at 500 mm", "для переведення витрати у швидкість вкажіть діаметр труби: 1500 m3/h in m/s at 500 mm", "caudal ↔ velocidad necesita el diámetro del tubo: 1500 m3/h en m/s at 500 mm", "débit ↔ vitesse : indiquez le diamètre du tuyau : 1500 m3/h en m/s at 500 mm"),
    "divNumUnit": ("нельзя разделить число на {0}", "can't divide a number by {0}", "не можна поділити число на {0}", "no se puede dividir un número entre {0}", "impossible de diviser un nombre par {0}"),
    "divGeneric": ("нельзя разделить", "can't divide", "не можна поділити", "no se puede dividir", "division impossible"),
    "powNum": ("степень должна быть числом", "exponent must be a plain number", "степінь має бути числом", "el exponente debe ser un número", "l’exposant doit être un nombre"),
    "powUnit": ("нельзя возвести {0} в степень", "can't raise {0} to a power", "не можна піднести {0} до степеня", "no se puede elevar {0} a una potencia", "impossible d’élever {0} à une puissance"),
    "noReal": ("нет действительного результата", "no real result", "немає дійсного результату", "no hay resultado real", "pas de résultat réel"),
    "factorial": ("факториал — только целые 0…170", "factorial: integers 0…170 only", "факторіал — лише цілі 0…170", "factorial: solo enteros 0…170", "factorielle : entiers 0…170 seulement"),
    "oneArg": ("{0}: нужен один аргумент", "{0}: needs one argument", "{0}: потрібен один аргумент", "{0}: necesita un argumento", "{0} : un argument requis"),
    "plainArg": ("{0}: нужно число без единиц", "{0}: needs a number without units", "{0}: потрібне число без одиниць", "{0}: necesita un número sin unidades", "{0} : nombre sans unité requis"),
    "angleArg": ("{0}: нужен угол", "{0}: needs an angle", "{0}: потрібен кут", "{0}: necesita un ángulo", "{0} : angle requis"),
    "sqrtNeg": ("корень из отрицательного числа", "square root of a negative number", "корінь з від’ємного числа", "raíz de un número negativo", "racine d’un nombre négatif"),
    "rootUsage": ("root(x; n)", "root(x; n)", "root(x; n)", "root(x; n)", "root(x; n)"),
    "randomUsage": ("random, random(n) или random(от; до)", "random, random(n) or random(from; to)", "random, random(n) або random(від; до)", "random, random(n) o random(desde; hasta)", "random, random(n) ou random(de; à)"),
    "rootZero": ("корень нулевой степени", "zeroth root", "корінь нульового степеня", "raíz de índice cero", "racine d’indice zéro"),
    "oneTwoArgs": ("{0}: 1 или 2 аргумента", "{0}: 1 or 2 arguments", "{0}: 1 або 2 аргументи", "{0}: 1 o 2 argumentos", "{0} : 1 ou 2 arguments"),
    "logPos": ("логарифм только для x > 0", "logarithm needs x > 0", "логарифм лише для x > 0", "el logaritmo necesita x > 0", "le logarithme exige x > 0"),
    "logUsage": ("log(x) или log(x; основание)", "log(x) or log(x; base)", "log(x) або log(x; основа)", "log(x) o log(x; base)", "log(x) ou log(x; base)"),
    "badBase": ("неверное основание", "invalid base", "невірна основа", "base no válida", "base non valide"),
    "needArgs": ("{0}: нужны аргументы", "{0}: needs arguments", "{0}: потрібні аргументи", "{0}: necesita argumentos", "{0} : arguments requis"),
    "unknownFunc": ("неизвестная функция {0}", "unknown function {0}", "невідома функція {0}", "función desconocida {0}", "fonction inconnue {0}"),
    "cantConvert": ("нельзя перевести {0} в {1}", "can't convert {0} to {1}", "не можна перевести {0} у {1}", "no se puede convertir {0} a {1}", "impossible de convertir {0} en {1}"),
    "noRates": ("курсы ещё не загружены", "rates not loaded yet", "курси ще не завантажені", "los tipos de cambio aún no se han cargado", "les taux ne sont pas encore chargés"),
    "noRate": ("нет курса для {0}", "no rate for {0}", "немає курсу для {0}", "no hay tipo de cambio para {0}", "pas de taux pour {0}"),
    "noResult": ("нет результата", "no result", "немає результату", "sin resultado", "pas de résultat"),
    "tooBig": ("слишком большое число", "number too large", "занадто велике число", "número demasiado grande", "nombre trop grand"),
    "ambUnit": ("«{0}» — это {1}? Регистр важен, сейчас считаю как {2}", "“{0}” — {1}? Case matters, using {2}", "«{0}» — це {1}? Регістр важливий, зараз рахую як {2}", "¿«{0}» es {1}? Importan las mayúsculas, uso {2}", "« {0} » : {1} ? La casse compte, j’utilise {2}"),
    "updAvailable": ("⬆ Доступна версия {0} — нажмите, чтобы обновить", "⬆ Version {0} is available — click to update", "⬆ Доступна версія {0} — натисніть, щоб оновити", "⬆ La versión {0} está disponible — haz clic para actualizar", "⬆ La version {0} est disponible — cliquez pour mettre à jour"),
    "donate": ("☕ Поддержать ExoCalc", "☕ Support ExoCalc", "☕ Підтримати ExoCalc", "☕ Apoyar ExoCalc", "☕ Soutenir ExoCalc"),
    "donateNote": ("ExoCalc бесплатный. Если он вам полезен, можно поддержать разработку.", "ExoCalc is free. If you find it useful, you can support its development.", "ExoCalc безкоштовний. Якщо він вам корисний, можна підтримати розробку.", "ExoCalc es gratis. Si te resulta útil, puedes apoyar su desarrollo.", "ExoCalc est gratuit. S’il vous est utile, vous pouvez soutenir son développement."),
    "donateThanks": ("Спасибо за поддержку!", "Thank you for your support!", "Дякуємо за підтримку!", "¡Gracias por tu apoyo!", "Merci pour votre soutien !"),
    "updCheck": ("Проверить обновления", "Check for updates", "Перевірити оновлення", "Buscar actualizaciones", "Rechercher des mises à jour"),
    "updNone": ("Установлена последняя версия {0}", "You have the latest version {0}", "Встановлено останню версію {0}", "Tienes la última versión {0}", "Vous avez la dernière version {0}"),
    "updChecking": ("Проверяю обновления…", "Checking for updates…", "Перевіряю оновлення…", "Buscando actualizaciones…", "Recherche de mises à jour…"),
    "updInstalling": ("Загружаю и устанавливаю {0}…", "Downloading and installing {0}…", "Завантажую і встановлюю {0}…", "Descargando e instalando {0}…", "Téléchargement et installation de {0}…"),
    "updFailed": ("Не удалось обновить: {0}", "Update failed: {0}", "Не вдалося оновити: {0}", "Error al actualizar: {0}", "Échec de la mise à jour : {0}"),
    "cancel": ("Отмена", "Cancel", "Скасувати", "Cancelar", "Annuler"),
    "updInstall": ("Обновить", "Update", "Оновити", "Actualizar", "Mettre à jour"),
    "updates": ("Обновления", "Updates", "Оновлення", "Actualizaciones", "Mises à jour"),
    "versionW": ("Версия {0}", "Version {0}", "Версія {0}", "Versión {0}", "Version {0}"),
    "chainFix": ("в цепочке {0}, а должно быть {1} — считаю от {1}", "chain says {0}, should be {1} — continuing from {1}", "у ланцюжку {0}, а має бути {1} — рахую від {1}", "la cadena dice {0}, debería ser {1} — sigo desde {1}", "la chaîne indique {0}, il faut {1} — je continue avec {1}"),
    "noteFix": ("после = написано {0}, а ответ {1}", "after = it says {0}, the answer is {1}", "після = написано {0}, а відповідь {1}", "tras = pone {0}, la respuesta es {1}", "après = il est écrit {0}, la réponse est {1}"),
    "timeNeedsUnit": ("добавьте единицу: + 1 h, + 15 min", "add a unit: + 1 h, + 15 min", "додайте одиницю: + 1 h, + 15 min", "añade una unidad: + 1 h, + 15 min", "ajoutez une unité : + 1 h, + 15 min"),
    "dateNeedsUnit": ("добавьте единицу: + 10 дней", "add a unit: + 10 days", "додайте одиницю: + 10 днів", "añade una unidad: + 10 días", "ajoutez une unité : + 10 jours"),
    "dateWholeDays": ("к дате прибавляются целые дни", "dates take whole days", "до дати додаються цілі дні", "a una fecha se suman días enteros", "on ajoute des jours entiers à une date"),
    "dateOp": ("так с датой или временем нельзя", "can't do that with a date or time", "так з датою чи часом не можна", "eso no se puede hacer con una fecha u hora", "impossible avec une date ou une heure"),
    "badDate": ("неверная дата", "invalid date", "невірна дата", "fecha no válida", "date non valide"),
    "dayOff": ("({0} дн)", "({0} d)", "({0} дн)", "({0} d)", "({0} j)"),
    "wd0": ("воскресенье", "Sunday", "неділя", "domingo", "dimanche"),
    "wd1": ("понедельник", "Monday", "понеділок", "lunes", "lundi"),
    "wd2": ("вторник", "Tuesday", "вівторок", "martes", "mardi"),
    "wd3": ("среда", "Wednesday", "середа", "miércoles", "mercredi"),
    "wd4": ("четверг", "Thursday", "четвер", "jueves", "jeudi"),
    "wd5": ("пятница", "Friday", "пʼятниця", "viernes", "vendredi"),
    "wd6": ("суббота", "Saturday", "субота", "sábado", "samedi"),
    "hTime": ("Время и часовые пояса", "Time and time zones", "Час і часові пояси", "Hora y zonas horarias", "Heure et fuseaux horaires"),
    "hDates": ("Даты", "Dates", "Дати", "Fechas", "Dates"),
    "dateFormat": ("Формат даты", "Date format", "Формат дати", "Formato de fecha", "Format de date"),
    "intOnly": ("hex/bin/oct — только для целых", "hex/bin/oct: integers only", "hex/bin/oct — лише для цілих", "hex/bin/oct: solo enteros", "hex/bin/oct : entiers seulement"),

    // Menus
    "about": ("О программе ExoCalc", "About ExoCalc", "Про ExoCalc", "Acerca de ExoCalc", "À propos d’ExoCalc"),
    "settings…": ("Настройки…", "Settings…", "Налаштування…", "Ajustes…", "Réglages…"),
    "closeWindow": ("Закрыть окно", "Close Window", "Закрити вікно", "Cerrar ventana", "Fermer la fenêtre"),
    "quit": ("Выйти из ExoCalc", "Quit ExoCalc", "Вийти з ExoCalc", "Salir de ExoCalc", "Quitter ExoCalc"),
    "edit": ("Правка", "Edit", "Редагування", "Edición", "Édition"),
    "undo": ("Отменить", "Undo", "Скасувати", "Deshacer", "Annuler"),
    "redo": ("Повторить", "Redo", "Повторити", "Rehacer", "Rétablir"),
    "cut": ("Вырезать", "Cut", "Вирізати", "Cortar", "Couper"),
    "copy": ("Копировать", "Copy", "Копіювати", "Copiar", "Copier"),
    "paste": ("Вставить", "Paste", "Вставити", "Pegar", "Coller"),
    "selectAll": ("Выделить всё", "Select All", "Виділити все", "Seleccionar todo", "Tout sélectionner"),
    "copyLine": ("Копировать строку с результатом", "Copy Line with Result", "Копіювати рядок з результатом", "Copiar línea con resultado", "Copier la ligne avec le résultat"),
    "copyResult": ("Копировать только результат", "Copy Result Only", "Копіювати лише результат", "Copiar solo el resultado", "Copier le résultat seul"),
    "copyAll": ("Копировать весь лист с результатами", "Copy Whole Sheet with Results", "Копіювати весь аркуш з результатами", "Copiar toda la hoja con resultados", "Copier toute la feuille avec les résultats"),
    "find…": ("Найти…", "Find…", "Знайти…", "Buscar…", "Rechercher…"),
    "complete": ("Автодополнение", "Autocomplete", "Автодоповнення", "Autocompletar", "Saisie semi-automatique"),
    "sheet": ("Лист", "Sheet", "Аркуш", "Hoja", "Feuille"),
    "examples": ("Вставить примеры", "Insert Examples", "Вставити приклади", "Insertar ejemplos", "Insérer des exemples"),
    "clearSheet": ("Очистить лист", "Clear Sheet", "Очистити аркуш", "Borrar hoja", "Effacer la feuille"),
    "history": ("История", "History", "Історія", "Historial", "Historique"),
    "bigger": ("Крупнее", "Bigger", "Більше", "Más grande", "Plus grand"),
    "smaller": ("Мельче", "Smaller", "Менше", "Más pequeño", "Plus petit"),
    "actualSize": ("Обычный размер", "Actual Size", "Звичайний розмір", "Tamaño real", "Taille réelle"),
    "refreshRates": ("Обновить курсы", "Refresh Rates", "Оновити курси", "Actualizar tipos de cambio", "Actualiser les taux"),
    "help": ("Справка", "Help", "Довідка", "Ayuda", "Aide"),
    "helpItem": ("Справка ExoCalc", "ExoCalc Help", "Довідка ExoCalc", "Ayuda de ExoCalc", "Aide d’ExoCalc"),
    "helpAlt": ("Справка (⌘/)", "Help (⌘/)", "Довідка (⌘/)", "Ayuda (⌘/)", "Aide (⌘/)"),
    "showHide": ("Показать / скрыть  ({0})", "Show / Hide  ({0})", "Показати / сховати  ({0})", "Mostrar / ocultar  ({0})", "Afficher / masquer  ({0})"),

    // Window titles
    "settingsTitle": ("Настройки ExoCalc", "ExoCalc Settings", "Налаштування ExoCalc", "Ajustes de ExoCalc", "Réglages d’ExoCalc"),
    "helpTitle": ("Справка ExoCalc", "ExoCalc Help", "Довідка ExoCalc", "Ayuda de ExoCalc", "Aide d’ExoCalc"),
    "historyTitle": ("История ExoCalc", "ExoCalc History", "Історія ExoCalc", "Historial de ExoCalc", "Historique d’ExoCalc"),

    // Status bar
    "stDefault": ("F1 — справка · {0} — показать/скрыть · ⌘, — настройки · курсы: {1}",
                  "F1 — help · {0} — show/hide · ⌘, — settings · rates: {1}",
                  "F1 — довідка · {0} — показати/сховати · ⌘, — налаштування · курси: {1}",
                  "F1 — ayuda · {0} — mostrar/ocultar · ⌘, — ajustes · tipos: {1}",
                  "F1 — aide · {0} — afficher/masquer · ⌘, — réglages · taux : {1}"),
    "stResult": ("Клик по результату — копировать · ⌘клик по выражению или ⇧⌘C — «выражение = результат» · ⌥⌘C — весь лист",
                 "Click a result to copy · ⌘-click an expression or ⇧⌘C — “expression = result” · ⌥⌘C — whole sheet",
                 "Клік по результату — копіювати · ⌘клік по виразу або ⇧⌘C — «вираз = результат» · ⌥⌘C — весь аркуш",
                 "Clic en un resultado — copiar · ⌘clic en una expresión o ⇧⌘C — «expresión = resultado» · ⌥⌘C — toda la hoja",
                 "Clic sur un résultat — copier · ⌘clic sur une expression ou ⇧⌘C — « expression = résultat » · ⌥⌘C — toute la feuille"),
    "done": ("Готово", "Done", "Готово", "Listo", "OK"),
    "settings": ("Настройки", "Settings", "Налаштування", "Ajustes", "Réglages"),
    "helpTapHint": ("Нажмите пример — он добавится в лист. В листе: нажмите на зелёный результат — скопировать, удерживайте — «выражение = результат».", "Tap an example to add it to the sheet. In the sheet: tap a green result to copy it, hold it to copy “expression = result”.", "Натисніть приклад — він додасться до аркуша. В аркуші: натисніть на зелений результат — скопіювати, утримуйте — «вираз = результат».", "Toca un ejemplo para añadirlo a la hoja. En la hoja: toca un resultado verde para copiarlo, mantén pulsado para copiar «expresión = resultado».", "Touchez un exemple pour l’ajouter à la feuille. Dans la feuille : touchez un résultat vert pour le copier, maintenez pour copier « expression = résultat »."),
    "copied": ("Скопировано: {0}", "Copied: {0}", "Скопійовано: {0}", "Copiado: {0}", "Copié : {0}"),
    "copiedAll": ("Скопирован весь лист с результатами", "Whole sheet copied with results", "Скопійовано весь аркуш з результатами", "Hoja completa copiada con resultados", "Feuille entière copiée avec les résultats"),
    "cleared": ("Лист очищен (⌘Z — вернуть, строки сохранены в истории)", "Sheet cleared (⌘Z to undo, lines saved to history)", "Аркуш очищено (⌘Z — повернути, рядки збережено в історії)", "Hoja borrada (⌘Z para deshacer, líneas guardadas en el historial)", "Feuille effacée (⌘Z pour annuler, lignes enregistrées dans l’historique)"),
    "hotkeyBusy": ("Сочетание {0} занято — выберите другое в настройках", "{0} is taken — choose another in Settings", "Поєднання {0} зайняте — оберіть інше в налаштуваннях", "{0} está ocupado — elige otro en Ajustes", "{0} est déjà pris — choisissez-en un autre dans les Réglages"),
    "ratesFailed": ("Не удалось обновить курсы — используется сохранённый кэш", "Couldn't refresh rates — using cached rates", "Не вдалося оновити курси — використовується кеш", "No se pudieron actualizar los tipos — se usa la caché", "Impossible d’actualiser les taux — taux en cache utilisés"),
    "never": ("нет", "never", "немає", "nunca", "jamais"),
    "ratesNotLoaded": ("Курсы ещё не загружены", "Rates not loaded yet", "Курси ще не завантажені", "Tipos de cambio aún no cargados", "Taux pas encore chargés"),
    "ratesUpdated": ("Обновлено: {0}", "Updated: {0}", "Оновлено: {0}", "Actualizado: {0}", "Mis à jour : {0}"),
    "nbuOn": ("НБУ на {0}", "NBU as of {0}", "НБУ на {0}", "NBU a {0}", "BNU au {0}"),
    "updating": ("Обновление…", "Updating…", "Оновлення…", "Actualizando…", "Mise à jour…"),

    // Settings
    "numbers": ("Числа", "Numbers", "Числа", "Números", "Nombres"),
    "decimalSep": ("Десятичный разделитель", "Decimal separator", "Десятковий роздільник", "Separador decimal", "Séparateur décimal"),
    "dot": ("Точка — 1.5", "Dot — 1.5", "Крапка — 1.5", "Punto — 1.5", "Point — 1.5"),
    "comma": ("Запятая — 1,5", "Comma — 1,5", "Кома — 1,5", "Coma — 1,5", "Virgule — 1,5"),
    "groupSep": ("Разделитель тысяч", "Thousands separator", "Роздільник тисяч", "Separador de miles", "Séparateur de milliers"),
    "gNone": ("Нет — 1000000", "None — 1000000", "Немає — 1000000", "Ninguno — 1000000", "Aucun — 1000000"),
    "gSpace": ("Пробел — 1 000 000", "Space — 1 000 000", "Пробіл — 1 000 000", "Espacio — 1 000 000", "Espace — 1 000 000"),
    "gComma": ("Запятая — 1,000,000", "Comma — 1,000,000", "Кома — 1,000,000", "Coma — 1,000,000", "Virgule — 1,000,000"),
    "gDot": ("Точка — 1.000.000", "Dot — 1.000.000", "Крапка — 1.000.000", "Punto — 1.000.000", "Point — 1.000.000"),
    "gApos": ("Апостроф — 1'000'000", "Apostrophe — 1'000'000", "Апостроф — 1'000'000", "Apóstrofo — 1'000'000", "Apostrophe — 1'000'000"),
    "decimals": ("Знаков после запятой: {0}", "Decimal places: {0}", "Знаків після коми: {0}", "Decimales: {0}", "Décimales : {0}"),
    "trimZeros": ("Убирать лишние нули (2.50 → 2.5)", "Trim trailing zeros (2.50 → 2.5)", "Прибирати зайві нулі (2.50 → 2.5)", "Quitar ceros finales (2.50 → 2.5)", "Supprimer les zéros finaux (2.50 → 2.5)"),
    "inputNote": ("Ввод понимает любой формат: 300,000.00 · 300 000,00 · 30000,00", "Input accepts any format: 300,000.00 · 300 000,00 · 30000,00", "Введення розуміє будь-який формат: 300,000.00 · 300 000,00 · 30000,00", "Se acepta cualquier formato: 300,000.00 · 300 000,00 · 30000,00", "Tous les formats sont acceptés : 300,000.00 · 300 000,00 · 30000,00"),
    "example": ("Пример", "Example", "Приклад", "Ejemplo", "Exemple"),
    "font": ("Шрифт", "Font", "Шрифт", "Fuente", "Police"),
    "systemMono": ("Системный моноширинный (SF Mono)", "System monospaced (SF Mono)", "Системний моноширинний (SF Mono)", "Monoespaciada del sistema (SF Mono)", "Police à chasse fixe du système (SF Mono)"),
    "fontSize": ("Размер: {0}  (⌘= / ⌘-)", "Size: {0}  (⌘= / ⌘-)", "Розмір: {0}  (⌘= / ⌘-)", "Tamaño: {0}  (⌘= / ⌘-)", "Taille : {0}  (⌘= / ⌘-)"),
    "behavior": ("Поведение", "Behavior", "Поведінка", "Comportamiento", "Comportement"),
    "language": ("Язык интерфейса", "Language", "Мова інтерфейсу", "Idioma", "Langue"),
    "langSystem": ("Как в системе", "System", "Як у системі", "Sistema", "Système"),
    "hotkey": ("Горячая клавиша (глобальная)", "Global hotkey", "Гаряча клавіша (глобальна)", "Atajo global", "Raccourci global"),
    "pressKeys": ("Нажмите сочетание… (Esc — отмена)", "Press keys… (Esc to cancel)", "Натисніть поєднання… (Esc — скасувати)", "Pulsa las teclas… (Esc para cancelar)", "Appuyez sur les touches… (Échap pour annuler)"),
    "showDock": ("Значок в Dock", "Show in Dock", "Значок у Dock", "Mostrar en el Dock", "Afficher dans le Dock"),
    "showMenuBar": ("Значок в строке меню", "Show in menu bar", "Значок у рядку меню", "Mostrar en la barra de menús", "Afficher dans la barre des menus"),
    "hideOnDeactivate": ("Прятать окно при переходе в другое приложение", "Hide when switching to another app", "Ховати вікно при переході в іншу програму", "Ocultar al cambiar a otra app", "Masquer en passant à une autre app"),
    "alwaysOnTop": ("Поверх всех окон", "Always on top", "Поверх усіх вікон", "Siempre visible", "Toujours au premier plan"),
    "showHints": ("Подсказки об ошибках в строках", "Show error hints", "Підказки про помилки в рядках", "Mostrar avisos de error", "Afficher les erreurs"),
    "launchAtLogin": ("Запускать при входе в систему", "Launch at login", "Запускати під час входу", "Abrir al iniciar sesión", "Ouvrir à la connexion"),
    "rates": ("Курсы валют", "Exchange rates", "Курси валют", "Tipos de cambio", "Taux de change"),
    "useNBU": ("Гривна по официальному курсу НБУ", "Hryvnia at the official NBU rate", "Гривня за офіційним курсом НБУ", "Grivna al tipo oficial del NBU", "Hryvnia au taux officiel de la BNU"),
    "refreshNow": ("Обновить сейчас", "Refresh now", "Оновити зараз", "Actualizar ahora", "Actualiser"),
    "ratesSources": ("Мировые курсы — open.er-api.com, крипта — CoinGecko, НБУ — bank.gov.ua. Обновляются каждые 4 часа и хранятся офлайн.",
                     "World rates — open.er-api.com, crypto — CoinGecko, NBU — bank.gov.ua. Refreshed every 4 hours and cached offline.",
                     "Світові курси — open.er-api.com, крипта — CoinGecko, НБУ — bank.gov.ua. Оновлюються кожні 4 години й зберігаються офлайн.",
                     "Tipos mundiales — open.er-api.com, cripto — CoinGecko, NBU — bank.gov.ua. Se actualizan cada 4 horas y se guardan sin conexión.",
                     "Taux mondiaux — open.er-api.com, crypto — CoinGecko, BNU — bank.gov.ua. Actualisés toutes les 4 heures et conservés hors ligne."),

    // History
    "searchHistory": ("Поиск по истории", "Search history", "Пошук в історії", "Buscar en el historial", "Rechercher dans l’historique"),
    "clearAll": ("Очистить всё", "Clear All", "Очистити все", "Borrar todo", "Tout effacer"),
    "insertToSheet": ("Вставить в лист", "Insert into Sheet", "Вставити в аркуш", "Insertar en la hoja", "Insérer dans la feuille"),
    "copyExprResult": ("Копировать «выражение = результат»", "Copy “expression = result”", "Копіювати «вираз = результат»", "Copiar «expresión = resultado»", "Copier « expression = résultat »"),
    "delete": ("Удалить", "Delete", "Видалити", "Eliminar", "Supprimer"),
    "historyCount": ("Записей: {0} · двойной клик — вставить в лист", "Entries: {0} · double-click to insert", "Записів: {0} · подвійний клік — вставити в аркуш", "Entradas: {0} · doble clic para insertar", "Entrées : {0} · double-clic pour insérer"),
    "historyHintTouch": ("Нажмите — вставить в лист · смахните — удалить", "Tap to insert into the sheet · swipe to delete", "Натисніть — вставити в аркуш · змахніть — видалити", "Toca para insertar en la hoja · desliza para eliminar", "Touchez pour insérer dans la feuille · balayez pour supprimer"),
    "historyEmpty": ("История пуста", "No history yet", "Історія порожня", "Aún no hay historial", "Historique vide"),
    "clearConfirm": ("Строки листа сохранятся в истории", "The sheet's lines will be saved to history", "Рядки аркуша збережуться в історії", "Las líneas de la hoja se guardarán en el historial", "Les lignes de la feuille seront enregistrées dans l’historique"),
    "clearedTouch": ("Лист очищен, строки сохранены в истории", "Sheet cleared, lines saved to history", "Аркуш очищено, рядки збережено в історії", "Hoja borrada, líneas guardadas en el historial", "Feuille effacée, lignes enregistrées dans l’historique"),
    "fromDevice": ("с {0}, {1}", "from {0}, {1}", "з {0}, {1}", "desde {0}, {1}", "depuis {0}, {1}"),
    "sheetFromCloud": ("Лист обновлён с другого устройства", "Sheet updated from another device", "Аркуш оновлено з іншого пристрою", "Hoja actualizada desde otro dispositivo", "Feuille mise à jour depuis un autre appareil"),
    "icloudSync": ("Синхронизация iCloud", "iCloud Sync", "Синхронізація iCloud", "Sincronización con iCloud", "Synchronisation iCloud"),
    "icloudSyncHint": ("Лист, история и настройки на всех устройствах с этим Apple ID. Если лист изменили на двух устройствах, остаётся более новый, строки другого попадают в историю. Курсы не синхронизируются.",
                       "Sheet, history and settings on all devices with this Apple ID. If the sheet was changed on two devices, the newer one stays and the other one's lines go to history. Rates are not synced.",
                       "Аркуш, історія та налаштування на всіх пристроях із цим Apple ID. Якщо аркуш змінили на двох пристроях, лишається новіший, рядки іншого потрапляють в історію. Курси не синхронізуються.",
                       "Hoja, historial y ajustes en todos los dispositivos con este Apple ID. Si la hoja se cambió en dos dispositivos, se queda la más reciente y las líneas de la otra van al historial. Los tipos de cambio no se sincronizan.",
                       "Feuille, historique et réglages sur tous les appareils avec cet identifiant Apple. Si la feuille a été modifiée sur deux appareils, la plus récente est conservée et les lignes de l’autre vont dans l’historique. Les taux ne sont pas synchronisés."),

    // Demo lesson
    "demoTitle": ("Демо-урок", "Demo Lesson", "Демо-урок", "Lección de demostración", "Leçon de démonstration"),
    "demoNext": ("Дальше", "Next", "Далі", "Siguiente", "Suivant"),
    "demoSkip": ("Пропустить", "Skip", "Пропустити", "Omitir", "Passer"),
    "demoStart": ("Начать", "Start", "Почати", "Empezar", "Commencer"),
    "demo1": ("Пишите выражение как в заметке — ответ сразу появляется справа.", "Type an expression like a note — the answer appears on the right.", "Пишіть вираз як у нотатці — відповідь одразу з'являється праворуч.", "Escribe una expresión como en una nota — la respuesta aparece a la derecha.", "Tapez une expression comme une note — la réponse apparaît à droite."),
    "demo2": ("Проценты пишутся как говорятся.", "Percentages are written the way you say them.", "Відсотки пишуться так, як кажуться.", "Los porcentajes se escriben como se dicen.", "Les pourcentages s’écrivent comme on les dit."),
    "demo3": ("Валюты и крипта: курсы обновляются сами.", "Currencies and crypto: rates update by themselves.", "Валюти й крипта: курси оновлюються самі.", "Divisas y cripto: los tipos se actualizan solos.", "Devises et crypto : les taux se mettent à jour tout seuls."),
    "demo4": ("Единицы измерения переводятся словом «в».", "Units convert with the word “in”.", "Одиниці вимірювання переводяться словом «у».", "Las unidades se convierten con la palabra «en».", "Les unités se convertissent avec le mot « en »."),
    "demo5": ("Время и даты: разница, сложение, дни до даты.", "Time and dates: differences, additions, days until a date.", "Час і дати: різниця, додавання, дні до дати.", "Hora y fechas: diferencias, sumas, días hasta una fecha.", "Heures et dates : écarts, additions, jours jusqu’à une date."),
    "demo6": ("Переменные: дайте числу имя и считайте с ним.", "Variables: give a number a name and calculate with it.", "Змінні: дайте числу ім'я і рахуйте з ним.", "Variables: dale un nombre a un número y calcula con él.", "Variables : donnez un nom à un nombre et calculez avec."),
    "demo7": ("Нажмите на зелёный результат — он скопируется. Удерживайте клавишу — там спрятаны ещё значки. Клавиша ( ) сама ставит нужную скобку.", "Tap a green result to copy it. Hold a key to see the extras hidden behind it. The ( ) key puts the right bracket by itself.", "Натисніть на зелений результат — він скопіюється. Утримуйте клавішу — там сховані ще значки. Клавіша ( ) сама ставить потрібну дужку.", "Toca un resultado verde para copiarlo. Mantén pulsada una tecla para ver los extras que esconde. La tecla ( ) pone sola el paréntesis correcto.", "Touchez un résultat vert pour le copier. Maintenez une touche pour voir les extras cachés. La touche ( ) place toute seule la bonne parenthèse."),
    "demo7d": ("Кликните по зелёному результату — он скопируется. ⇧-клик копирует «выражение = результат».", "Click a green result to copy it. ⇧-click copies “expression = result”.", "Клікніть по зеленому результату — він скопіюється. ⇧-клік копіює «вираз = результат».", "Haz clic en un resultado verde para copiarlo. ⇧-clic copia «expresión = resultado».", "Cliquez sur un résultat vert pour le copier. ⇧-clic copie « expression = résultat »."),
    "demoDoneD": ("Готово! Лист чистый — пишите своё. Примеры и этот урок — в справке (F1).", "Done! The sheet is clean — write your own. Examples and this lesson are in Help (F1).", "Готово! Аркуш чистий — пишіть своє. Приклади й цей урок — у довідці (F1).", "¡Listo! La hoja está limpia — escribe lo tuyo. Los ejemplos y esta lección están en la Ayuda (F1).", "Terminé ! La feuille est vide — à vous de jouer. Les exemples et cette leçon sont dans l’Aide (F1)."),
    "demoDone": ("Готово! Лист чистый — пишите своё. Примеры и этот урок — в справке «?».", "Done! The sheet is clean — write your own. Examples and this lesson are in Help “?”.", "Готово! Аркуш чистий — пишіть своє. Приклади й цей урок — у довідці «?».", "¡Listo! La hoja está limpia — escribe lo tuyo. Los ejemplos y esta lección están en la Ayuda «?».", "Terminé ! La feuille est vide — à vous de jouer. Les exemples et cette leçon sont dans l’Aide « ? »."),

    // Help
    "helpHeader": ("ExoCalc — справка", "ExoCalc — Help", "ExoCalc — довідка", "ExoCalc — ayuda", "ExoCalc — aide"),
    "helpIntro": ("Пишите выражения обычными словами. Кликните по примеру — он добавится в лист.",
                  "Type expressions in plain words. Click an example to add it to the sheet.",
                  "Пишіть вирази звичайними словами. Клікніть по прикладу — він додасться в аркуш.",
                  "Escribe expresiones con palabras normales. Haz clic en un ejemplo para añadirlo a la hoja.",
                  "Tapez des expressions avec des mots simples. Cliquez sur un exemple pour l’ajouter à la feuille."),
    "hArith": ("Арифметика", "Arithmetic", "Арифметика", "Aritmética", "Arithmétique"),
    "hNumbers": ("Числа в любом формате", "Numbers in any format", "Числа в будь-якому форматі", "Números en cualquier formato", "Nombres dans tous les formats"),
    "hPercent": ("Проценты", "Percentages", "Відсотки", "Porcentajes", "Pourcentages"),
    "hFunc": ("Функции и константы", "Functions and constants", "Функції та константи", "Funciones y constantes", "Fonctions et constantes"),
    "hCurrency": ("Валюты (мир, НБУ, крипта)", "Currencies (world, NBU, crypto)", "Валюти (світ, НБУ, крипта)", "Divisas (mundo, NBU, cripto)", "Devises (monde, BNU, crypto)"),
    "hUnits": ("Единицы измерения", "Units", "Одиниці виміру", "Unidades", "Unités"),
    "hBases": ("Системы счисления и масштаб", "Number bases and scale", "Системи числення та масштаб", "Bases numéricas y escala", "Bases et ordres de grandeur"),
    "hVars": ("Переменные", "Variables", "Змінні", "Variables", "Variables"),
    "hTotals": ("Итоги блока (до пустой строки)", "Block totals (up to an empty line)", "Підсумки блоку (до порожнього рядка)", "Totales del bloque (hasta una línea vacía)", "Totaux du bloc (jusqu’à une ligne vide)"),
    "hKeys": ("Клавиши и приёмы", "Keys and tips", "Клавіші та прийоми", "Teclas y trucos", "Touches et astuces"),
    "tHotkey": ("показать / спрятать окно из любого приложения (меняется в настройках)", "show / hide from any app (change in Settings)", "показати / сховати вікно з будь-якої програми (змінюється в налаштуваннях)", "mostrar / ocultar desde cualquier app (se cambia en Ajustes)", "afficher / masquer depuis n’importe quelle app (modifiable dans les Réglages)"),
    "tEsc": ("спрятать окно", "hide the window", "сховати вікно", "ocultar la ventana", "masquer la fenêtre"),
    "tClickKey": ("клик по результату", "click a result", "клік по результату", "clic en un resultado", "clic sur un résultat"),
    "tClick": ("скопировать результат", "copy the result", "скопіювати результат", "copiar el resultado", "copier le résultat"),
    "tShiftClick": ("скопировать «выражение = результат»", "copy “expression = result”", "скопіювати «вираз = результат»", "copiar «expresión = resultado»", "copier « expression = résultat »"),
    "tCtrlC": ("скопировать только результат текущей строки", "copy the current line's result", "скопіювати лише результат поточного рядка", "copiar el resultado de la línea actual", "copier le résultat de la ligne courante"),
    "tAltC": ("скопировать весь лист с результатами", "copy the whole sheet with results", "скопіювати весь аркуш з результатами", "copiar toda la hoja con resultados", "copier toute la feuille avec les résultats"),
    "tK": ("очистить лист (строки уходят в историю, ⌘Z — вернуть)", "clear the sheet (lines go to history, ⌘Z to undo)", "очистити аркуш (рядки йдуть в історію, ⌘Z — повернути)", "borrar la hoja (las líneas van al historial, ⌘Z para deshacer)", "effacer la feuille (les lignes vont dans l’historique, ⌘Z pour annuler)"),
    "tY": ("история вычислений", "calculation history", "історія обчислень", "historial de cálculos", "historique des calculs"),
    "tF5": ("автодополнение единиц, валют, функций, переменных", "autocomplete units, currencies, functions, variables", "автодоповнення одиниць, валют, функцій, змінних", "autocompletar unidades, divisas, funciones, variables", "compléter unités, devises, fonctions, variables"),
    "tFont": ("размер шрифта", "font size", "розмір шрифту", "tamaño de fuente", "taille de police"),
    "tR": ("обновить курсы", "refresh rates", "оновити курси", "actualizar tipos de cambio", "actualiser les taux"),
    "tComma": ("настройки: язык, разделители, знаки, шрифт, горячая клавиша", "settings: language, separators, decimals, font, hotkey", "налаштування: мова, роздільники, знаки, шрифт, гаряча клавіша", "ajustes: idioma, separadores, decimales, fuente, atajo", "réglages : langue, séparateurs, décimales, police, raccourci"),
    "tConvKey": ("in, to, в, во, у, →", "in, to, as, →", "у, в, in, to, →", "en, in, to, →", "en, in, to, →"),
    "tConv": ("перевод в другую единицу или валюту", "convert to another unit or currency", "переведення в іншу одиницю чи валюту", "convertir a otra unidad o divisa", "convertir en une autre unité ou devise"),
    "tCommentKey": ("# или //", "# or //", "# або //", "# o //", "# ou //"),
    "tComment": ("комментарий; «Текст: 100» — подпись перед числом", "comment; “Label: 100” adds a label", "коментар; «Текст: 100» — підпис перед числом", "comentario; «Texto: 100» añade una etiqueta", "commentaire ; « Texte : 100 » ajoute une étiquette"),
    "tTotalsKey": ("пред, итого, среднее", "prev, total, avg", "попер, разом, середнє", "anterior, total, promedio", "préc, total, moyenne"),
    "tTotals": ("предыдущий результат, сумма и среднее блока", "previous result, block sum and average", "попередній результат, сума та середнє блоку", "resultado anterior, suma y promedio del bloque", "résultat précédent, somme et moyenne du bloc"),
    "tArgs": ("разделитель аргументов функций", "function argument separator", "роздільник аргументів функцій", "separador de argumentos de funciones", "séparateur d’arguments des fonctions"),
    // iPhone keypad: unit group captions
    "kgMoney": ("валюта", "money", "валюта", "divisa", "devise"),
    "kgCrypto": ("крипта", "crypto", "крипта", "cripto", "crypto"),
    "kgLength": ("длина", "length", "довжина", "longitud", "longueur"),
    "kgMass": ("масса", "mass", "маса", "masa", "masse"),
    "kgVolume": ("объём", "volume", "об’єм", "volumen", "volume"),
    "kgTime": ("время", "time", "час", "tiempo", "temps"),
    "kgSpeed": ("скорость", "speed", "швидкість", "velocidad", "vitesse"),
    "kgTemp": ("темп.", "temp", "темп.", "temp.", "temp."),
    "kgArea": ("площадь", "area", "площа", "área", "surface"),
    "kgData": ("данные", "data", "дані", "datos", "données"),
    "kgOther": ("разное", "other", "інше", "otros", "autres"),
]
