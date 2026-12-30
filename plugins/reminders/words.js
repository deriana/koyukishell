.pragma library

// Reads "drink water every 1h" or "rapat besok 9:00" into a reminder, and says one in
// words again. English and Indonesian.

const DAY = 86400000;
const names = [["sun", "sunday", "minggu", "ahad"], ["mon", "monday", "senin"], ["tue", "tuesday", "selasa"], ["wed", "wednesday", "rabu"], ["thu", "thursday", "kamis"], ["fri", "friday", "jumat"], ["sat", "saturday", "sabtu"]];
const shortNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
const weekday = names.map(n => n.slice().sort((a, b) => b.length - a.length).join("|")).join("|");
const unit = "(minutes?|mins?|menit|mnt|m|hours?|hrs?|hr|jam|h)";
const each = "(?:every|each|tiap|setiap)";

function minutesOf(amount, of) {
    return Math.round(parseFloat(String(amount).replace(",", ".")) * (/^(h|j)/i.test(of) ? 60 : 1));
}
function dayOf(name) {
    return names.findIndex(n => n.includes(name.toLowerCase()));
}
function two(n) {
    return String(n).padStart(2, "0");
}
function clock(minutes) {
    return `${two(Math.floor(minutes / 60))}:${two(minutes % 60)}`;
}
function span(minutes) {
    const h = Math.floor(minutes / 60), m = minutes % 60;
    return [h ? `${h} h` : "", m ? `${m} min` : ""].filter(t => t).join(" ");
}
function midnight(time) {
    const d = new Date(time);
    return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
}
// Through the calendar, so that a change to summer time does not move it.
function at(time, days, minutes) {
    const d = new Date(time);
    return new Date(d.getFullYear(), d.getMonth(), d.getDate() + days, 0, minutes).getTime();
}

function read(text, now) {
    let rest = " " + text.trim() + " ";
    const take = pattern => {
        const m = rest.match(new RegExp(pattern, "i"));
        if (m)
            rest = rest.slice(0, m.index) + " " + rest.slice(m.index + m[0].length);
        return m;
    };
    const item = { kind: "todo", at: 0, time: -1, days: [], every: 0, from: 480, to: 1260 };
    let m;

    // How often.
    if ((m = take(`\\s${each}\\s+(\\d+(?:[.,]\\d+)?)\\s*${unit}(?=\\s)`))) {
        item.kind = "every";
        item.every = Math.max(1, minutesOf(m[1], m[2]));
    } else if ((m = take(`\\s${each}\\s+(hour|jam)(?=\\s)(?!\\s+\\d)`))) {
        item.kind = "every";
        item.every = 60;
    } else if (take(`\\s(?:${each}\\s+(?:weekday|hari\\s+kerja)|weekdays)(?=\\s)`)) {
        item.kind = "daily";
        item.days = [1, 2, 3, 4, 5];
    } else if (take(`\\s(?:${each}\\s+(?:day|hari)|daily|everyday)(?=\\s)(?!\\s+(?:${weekday})\\s)`)) {
        item.kind = "daily";
    } else if ((m = take(`\\s${each}\\s+(?:hari\\s+)?((?:${weekday})(?:\\s*(?:,|and|dan|&)\\s*(?:${weekday}))*)(?=\\s)`))) {
        item.kind = "daily";
        item.days = m[1].split(/\s*(?:,|\band\b|\bdan\b|&)\s*/i).map(dayOf).filter(d => d >= 0).sort();
    }

    // Between when and when, for what comes back through the day.
    if (item.kind === "every" && (m = take("\\s(?:from|between|dari|antara)?\\s*(\\d{1,2})(?:[:.](\\d\\d))?\\s*(?:-|–|to|and|until|till|sampai|dan|s/d)\\s*(\\d{1,2})(?:[:.](\\d\\d))?(?=\\s)"))) {
        const from = Number(m[1]) * 60 + Number(m[2] || 0), to = Number(m[3]) * 60 + Number(m[4] || 0);
        if (from < 1440 && to <= 1440 && from !== to) {
            item.from = from;
            item.to = Math.min(to, 1439);
        }
    }

    // From now.
    if (item.kind === "todo") {
        m = take(`\\s(?:in|dalam)\\s+(\\d+(?:[.,]\\d+)?)\\s*${unit}(?:\\s+lagi)?(?=\\s)`) || take(`\\s(\\d+(?:[.,]\\d+)?)\\s*${unit}\\s+lagi(?=\\s)`);
        if (m)
            item.at = now + Math.max(1, minutesOf(m[1], m[2])) * 60000;
    }

    if (item.kind !== "every" && !item.at) {
        let days = -1;
        if (take("\\s(?:today|hari\\s+ini)(?=\\s)"))
            days = 0;
        else if (take("\\s(?:tomorrow|besok)(?=\\s)"))
            days = 1;
        else if (take("\\s(?:lusa|day\\s+after\\s+tomorrow)(?=\\s)"))
            days = 2;
        else if (item.kind === "todo" && (m = take(`\\s(?:on|hari)\\s+(${weekday})(?=\\s)`)))
            days = (dayOf(m[1]) - new Date(now).getDay() + 7) % 7 || 7;

        const part = "(?:\\s*(am|pm|pagi|siang|sore|malam))?";
        m = take(`\\s(?:at|jam|pukul|@)?\\s*([01]?\\d|2[0-3])[:.]([0-5]\\d)${part}(?=\\s)`) || take(`\\s(?:at|jam|pukul|@)\\s*([01]?\\d|2[0-3])()${part}(?=\\s)`) || take("\\s(1[0-2]|[1-9])()\\s*(am|pm)(?=\\s)");
        let time = -1;
        if (m) {
            let hour = Number(m[1]);
            const of = (m[3] || "").toLowerCase();
            if (hour < 12 && (of === "pm" || of === "sore" || of === "malam" && hour > 4 || of === "siang" && hour < 7))
                hour += 12;
            else if (hour === 12 && (of === "am" || of === "malam"))
                hour = 0;
            time = hour * 60 + Number(m[2] || 0);
        }
        if (item.kind === "daily")
            item.time = time < 0 ? 540 : time;
        else if (time >= 0 || days >= 0) {
            const minutes = time < 0 ? 540 : time;
            item.at = at(now, Math.max(0, days), minutes);
            if (item.at <= now)
                item.at = days < 0 ? at(now, 1, minutes) : days === 0 && time < 0 ? now + 3600000 : item.at;
        }
    }
    item.text = rest.replace(/\s+/g, " ").replace(/^[\s,;-]+|[\s,;-]+$/g, "") || (item.kind === "todo" ? "" : "Reminder");
    if (item.text === "" && item.at)
        item.text = "Reminder";
    return item;
}

// When it is due next, or 0.
function next(item, now) {
    if (item.kind === "todo")
        return item.done ? 0 : item.at;
    if (item.kind === "daily") {
        for (let i = 0; i < 9; i++) {
            const when = at(now, i, item.time);
            if (when > now && (item.days.length === 0 || item.days.includes(new Date(when).getDay())))
                return when;
        }
        return 0;
    }
    const when = now + item.every * 60000, d = new Date(when), minute = d.getHours() * 60 + d.getMinutes();
    if (item.from < item.to ? minute >= item.from && minute <= item.to : minute >= item.from || minute <= item.to)
        return when;
    return at(when, item.from < item.to && minute > item.to ? 1 : 0, item.from);
}

function day(when, now) {
    const days = Math.round((midnight(when) - midnight(now)) / DAY);
    const d = new Date(when);
    return days === 0 ? "Today" : days === 1 ? "Tomorrow" : days === -1 ? "Yesterday" : days > 1 && days < 7 ? shortNames[d.getDay()] : `${d.getDate()}/${d.getMonth() + 1}`;
}
function moment(when, now) {
    const d = new Date(when);
    return `${day(when, now)} ${two(d.getHours())}:${two(d.getMinutes())}`;
}
function rhythm(item) {
    if (item.kind === "every")
        return `Every ${span(item.every)}, ${clock(item.from)} to ${clock(item.to)}`;
    const days = item.days.join("") === "12345" ? "On weekdays" : item.days.length ? "Every " + item.days.map(d => shortNames[d]).join(", ") : "Every day";
    return `${days} at ${clock(item.time)}`;
}
// As it could be typed, to change it.
function phrase(item, now) {
    if (item.kind === "every")
        return `${item.text} every ${item.every}m ${clock(item.from)}-${clock(item.to)}`;
    if (item.kind === "daily")
        return `${item.text} ${item.days.join("") === "12345" ? "every weekday" : item.days.length ? "every " + item.days.map(d => shortNames[d].toLowerCase()).join(", ") : "every day"} ${clock(item.time)}`;
    if (!item.at || item.at <= now)
        return item.text;
    const days = Math.round((midnight(item.at) - midnight(now)) / DAY), d = new Date(item.at);
    const when = days === 0 ? "today" : days === 1 ? "tomorrow" : days < 8 ? "on " + shortNames[d.getDay()].toLowerCase() : "";
    return when ? `${item.text} ${when} ${two(d.getHours())}:${two(d.getMinutes())}` : item.text;
}
