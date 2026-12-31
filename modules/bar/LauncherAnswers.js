.pragma library

// Answers the app launcher gives as you type: sums, unit conversions, emoji
// and Settings pages. Pure functions, tested by test_launcher_answers.cjs.

// Settings pages the launcher can open, with words people search for. The ids
// are SettingsApp's pages; the test checks they still exist.
var PAGES = [
    {id: "user", title: "User", icon: "person", words: "account name weather location services"},
    {id: "network", title: "Network and Internet", icon: "wifi", words: "wifi wi-fi internet hotspot ethernet"},
    {id: "devices", title: "Connected Devices", icon: "devices", words: "bluetooth pair pairing headphones mouse"},
    {id: "apps", title: "Apps", icon: "apps", words: "default applications assistant"},
    {id: "notifications", title: "Notifications", icon: "notifications", words: "notification history alerts"},
    {id: "sound", title: "Sound and Vibration", icon: "volume_up", words: "volume audio speaker microphone mic touch sounds"},
    {id: "sounds", title: "System sounds", icon: "graphic_eq", words: "sound studio chime click design"},
    {id: "modes", title: "Modes", icon: "do_not_disturb_on", words: "do not disturb dnd bedtime focus"},
    {id: "display", title: "Display and touch", icon: "display_settings", words: "brightness night light dark theme font text size motion resolution scale scaling monitor screen tv 4k refresh rate rotation orientation"},
    {id: "appearance", title: "Wallpaper and Style", icon: "palette", words: "wallpaper colours colors theme style icons"},
    {id: "storage", title: "Storage", icon: "storage", words: "disk space files"},
    {id: "battery", title: "Battery and Charging", icon: "battery_charging_full", words: "power battery charging"},
    {id: "system", title: "System", icon: "settings", words: "language keyboard gestures time date lock screen"},
    {id: "about", title: "About Device", icon: "info", words: "about version hardware computer"}
];

// Numbers: up to twelve significant digits, grouped in thousands.
function format(value) {
    if (value === 0) return "0";
    var size = Math.abs(value);
    if (size >= 1e15 || size < 1e-6) return value.toExponential(6).replace(/\.?0+e/, "e");
    var text = String(Number(value.toPrecision(12)));
    var parts = text.split(".");
    parts[0] = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",");
    return parts.join(".");
}
function plain(value) { return String(Number(value.toPrecision(12))); }

var FUNCTIONS = {
    sqrt: Math.sqrt, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil,
    ln: Math.log, log: function(x) { return Math.log(x) / Math.LN10; },
    sin: function(x) { return Math.sin(x * Math.PI / 180); },
    cos: function(x) { return Math.cos(x * Math.PI / 180); },
    tan: function(x) { return Math.tan(x * Math.PI / 180); }
};
var CONSTANTS = {pi: Math.PI, "π": Math.PI, e: Math.E};

function tokenize(text) {
    var tokens = [], pattern = /\s*(\d+(?:\.\d*)?|\.\d+|[a-zπ]+|\*\*|[-+*\/^%()×÷!])/gy, match, end = 0;
    pattern.lastIndex = 0;
    while ((match = pattern.exec(text)) !== null) {
        tokens.push(match[1]);
        end = pattern.lastIndex;
        if (end === text.length) break;
    }
    return text.slice(end).trim() ? null : tokens;
}

// A recursive descent parser, so nothing typed is ever run as code.
function evaluate(tokens) {
    var position = 0;
    function peek() { return tokens[position]; }
    function take() { return tokens[position++]; }
    function expression() {
        var value = term();
        while (peek() === "+" || peek() === "-") value = take() === "+" ? value + term() : value - term();
        return value;
    }
    function term() {
        var value = power();
        while (["*", "/", "×", "÷"].indexOf(peek()) >= 0) {
            var operator = take(), right = power();
            value = operator === "*" || operator === "×" ? value * right : value / right;
        }
        return value;
    }
    function power() {
        var base = unary();
        if (peek() === "^" || peek() === "**") { take(); return Math.pow(base, power()); }
        return base;
    }
    function unary() {
        if (peek() === "-") { take(); return -unary(); }
        if (peek() === "+") { take(); return unary(); }
        return postfix();
    }
    function postfix() {
        var value = primary();
        while (peek() === "%" || peek() === "!") {
            if (take() === "%") value = value / 100;
            else {
                if (value < 0 || value > 170 || value !== Math.floor(value)) throw new Error("factorial");
                var product = 1;
                for (var n = 2; n <= value; n++) product *= n;
                value = product;
            }
        }
        return value;
    }
    function primary() {
        var token = take();
        if (token === undefined) throw new Error("end");
        if (/^[\d.]/.test(token)) return parseFloat(token);
        if (token === "(") {
            var inner = expression();
            if (take() !== ")") throw new Error("bracket");
            return inner;
        }
        if (FUNCTIONS.hasOwnProperty(token)) {
            if (take() !== "(") throw new Error("call");
            var argument = expression();
            if (take() !== ")") throw new Error("bracket");
            return FUNCTIONS[token](argument);
        }
        if (CONSTANTS.hasOwnProperty(token)) return CONSTANTS[token];
        throw new Error("unknown " + token);
    }
    var result = expression();
    if (position !== tokens.length) throw new Error("trailing");
    return result;
}

// A sum, when the query is one: "12*7", "2^10", "sqrt(2)", "15% of 80".
function calculate(query) {
    var text = query.trim().toLowerCase().replace(/(\d),(?=\d{3}\b)/g, "$1");
    if (text.charAt(0) === "=") text = text.slice(1);
    var percent = /^(.+?)%\s*of\s+(.+)$/.exec(text);
    if (percent) text = "(" + percent[1] + ")/100*(" + percent[2] + ")";
    var tokens = tokenize(text);
    // A lone number, or a word alone, isn't a sum.
    if (!tokens || tokens.length < 2) return null;
    try {
        var value = evaluate(tokens);
        if (typeof value !== "number" || !isFinite(value)) return null;
        return {kind: "calculation", title: format(value), detail: query.trim() + " =", copy: plain(value)};
    } catch (error) {
        return null;
    }
}

// Units by category, each a factor to the category's base unit.
var UNITS = {};
function units(category, names, factor) {
    names.split(" ").forEach(function(name) { UNITS[name] = {category: category, factor: factor, name: names.split(" ")[0]}; });
}
units("length", "m metre metres meter meters", 1);
units("length", "km kilometre kilometres kilometer kilometers", 1000);
units("length", "cm centimetre centimetres centimeter centimeters", 0.01);
units("length", "mm millimetre millimetres millimeter millimeters", 0.001);
units("length", "mi mile miles", 1609.344);
units("length", "yd yard yards", 0.9144);
units("length", "ft foot feet", 0.3048);
units("length", "in inch inches", 0.0254);
units("mass", "kg kilogram kilograms kilo kilos", 1);
units("mass", "g gram grams", 0.001);
units("mass", "mg milligram milligrams", 1e-6);
units("mass", "lb lbs pound pounds", 0.45359237);
units("mass", "oz ounce ounces", 0.028349523125);
units("mass", "st stone stones", 6.35029318);
units("volume", "l litre litres liter liters", 1);
units("volume", "ml millilitre millilitres milliliter milliliters", 0.001);
units("volume", "gal gallon gallons", 3.785411784);
units("volume", "pt pint pints", 0.56826125);
units("volume", "cup cups", 0.25);
units("volume", "tbsp tablespoon tablespoons", 0.015);
units("volume", "tsp teaspoon teaspoons", 0.005);
units("volume", "floz", 0.0295735295625);
units("speed", "km/h kph kmh", 1 / 3.6);
units("speed", "mph", 0.44704);
units("speed", "m/s", 1);
units("speed", "knot knots kn", 0.514444);
units("data", "b byte bytes", 1);
units("data", "kb kilobyte kilobytes", 1e3);
units("data", "mb megabyte megabytes", 1e6);
units("data", "gb gigabyte gigabytes", 1e9);
units("data", "tb terabyte terabytes", 1e12);
units("data", "kib", 1024);
units("data", "mib", 1048576);
units("data", "gib", 1073741824);
units("time", "s sec secs second seconds", 1);
units("time", "min mins minute minutes", 60);
units("time", "h hr hrs hour hours", 3600);
units("time", "day days", 86400);
units("time", "week weeks", 604800);
var TEMPERATURES = {c: "°C", "°c": "°C", celsius: "°C", f: "°F", "°f": "°F", fahrenheit: "°F", k: "K", kelvin: "K"};
function toKelvin(value, unit) { return unit === "°C" ? value + 273.15 : unit === "°F" ? (value - 32) * 5 / 9 + 273.15 : value; }
function fromKelvin(value, unit) { return unit === "°C" ? value - 273.15 : unit === "°F" ? (value - 273.15) * 9 / 5 + 32 : value; }

// "5 km in miles", "100f to c", "2.5 cups in ml".
function convert(query) {
    var match = /^\s*(-?\d[\d,]*(?:\.\d+)?|-?\.\d+)\s*([a-z°\/]+)\s+(?:in|to|into|as)\s+([a-z°\/]+)\s*$/i.exec(query);
    if (!match) return null;
    var amount = parseFloat(match[1].replace(/,/g, "")), from = match[2].toLowerCase(), to = match[3].toLowerCase();
    var value, label;
    if (TEMPERATURES[from] && TEMPERATURES[to]) {
        value = fromKelvin(toKelvin(amount, TEMPERATURES[from]), TEMPERATURES[to]);
        label = TEMPERATURES[to];
        return {kind: "conversion", title: format(value) + " " + label, detail: format(amount) + " " + TEMPERATURES[from] + " =", copy: plain(value)};
    }
    var source = UNITS[from], target = UNITS[to];
    if (!source || !target || source.category !== target.category) return null;
    value = amount * source.factor / target.factor;
    return {kind: "conversion", title: format(value) + " " + target.name, detail: format(amount) + " " + source.name + " =", copy: plain(value)};
}

// Emoji whose names have a word starting with each word typed, best first.
function findEmoji(query, list, limit) {
    var words = query.trim().toLowerCase().replace(/^:/, "").split(/\s+/).filter(function(word) { return word.length > 0; });
    if (!words.length || words.join("").length < 2) return [];
    var found = [];
    for (var index = 0; index < list.length; index++) {
        var name = list[index][1], nameWords = name.split(" "), score = 0, matched = true;
        for (var w = 0; w < words.length && matched; w++) {
            var position = -1;
            for (var n = 0; n < nameWords.length; n++) if (nameWords[n].indexOf(words[w]) === 0) { position = n; break; }
            if (position < 0) matched = false;
            else score += position + (nameWords[position] === words[w] ? 0 : 0.5);
        }
        // Popular ones first, then shorter names, so "heart" finds the red
        // heart before "couple with heart".
        if (matched) found.push({emoji: list[index][0], name: name, score: (list[index][2] ? -100 : 0) + score * 10 + nameWords.length});
    }
    found.sort(function(a, b) { return a.score - b.score; });
    return found.slice(0, limit || 8);
}

// Settings pages whose title or search words start with what was typed.
function findPages(query, limit) {
    var text = query.trim().toLowerCase();
    if (text.length < 3) return [];
    return PAGES.filter(function(page) {
        return (page.title + " " + page.words).toLowerCase().split(/\s+/).some(function(word) { return word.indexOf(text) === 0; })
            || page.title.toLowerCase().indexOf(text) === 0;
    }).slice(0, limit || 3);
}

// Everything for one query: a result to copy (a sum or a conversion), emoji
// and Settings pages.
function answer(query, emojiList) {
    return {
        result: convert(query) || calculate(query),
        emoji: findEmoji(query, emojiList || [], 8),
        pages: findPages(query, 3)
    };
}
